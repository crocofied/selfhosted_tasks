import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/task_list.dart';
import '../models/task.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';

const _uuid = Uuid();

String _now() => DateTime.now().toIso8601String();

class AppState extends ChangeNotifier {
  final ApiService api;
  late LocalDb _db;

  List<TaskList> lists = [];
  Map<String, List<Task>> tasksByList = {};
  bool isLoading = false;
  bool isSyncing = false;
  String? syncError;
  DateTime? lastSyncTime;

  AppState(this.api);

  Future<void> init() async {
    isLoading = true;
    notifyListeners();
    try {
      _db = await LocalDb.open();
      if (kIsWeb) {
        await _refreshFromApi();
      } else {
        await _loadFromLocalDb();
      }
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshFromApi() async {
    final data = await api.getSync();
    lists = data.lists;
    tasksByList = {};
    for (final list in lists) {
      tasksByList[list.id] = data.tasks
          .where((t) => t.listId == list.id)
          .toList()
        ..sort((a, b) => a.position.compareTo(b.position));
    }
  }

  Future<void> _loadFromLocalDb() async {
    lists = await _db.getLists();
    tasksByList = {};
    for (final list in lists) {
      tasksByList[list.id] = await _db.getTasksForList(list.id);
    }
  }

  // ---- List operations ----

  Future<void> addList(String title) async {
    if (kIsWeb) {
      final list = await api.createList(title);
      lists.add(list);
      tasksByList[list.id] = [];
    } else {
      final list = TaskList(
        id: _uuid.v4(),
        title: title,
        position: lists.length,
        createdAt: _now(),
        updatedAt: _now(),
      );
      await _db.upsertList(list);
      lists.add(list);
      tasksByList[list.id] = [];
    }
    notifyListeners();
  }

  Future<void> updateListTitle(String listId, String title) async {
    final idx = lists.indexWhere((l) => l.id == listId);
    if (idx < 0) return;
    if (kIsWeb) {
      final updated = await api.updateList(listId, title);
      lists[idx] = updated;
    } else {
      final updated = lists[idx].copyWith(title: title, updatedAt: _now());
      await _db.upsertList(updated);
      lists[idx] = updated;
    }
    notifyListeners();
  }

  Future<void> deleteList(String listId) async {
    if (kIsWeb) {
      await api.deleteList(listId);
    } else {
      await _db.deleteList(listId);
    }
    lists.removeWhere((l) => l.id == listId);
    tasksByList.remove(listId);
    notifyListeners();
  }

  Future<void> reorderLists(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final item = lists.removeAt(oldIndex);
    lists.insert(newIndex, item);
    for (int i = 0; i < lists.length; i++) {
      lists[i] = lists[i].copyWith(position: i, updatedAt: _now());
    }
    notifyListeners();
    if (kIsWeb) {
      await api.reorderLists(lists.map((l) => l.id).toList());
    } else {
      await _db.reorderLists(lists.map((l) => l.id).toList());
    }
  }

  // ---- Task operations ----

  List<Task> tasksFor(String listId) =>
      tasksByList[listId] ?? [];

  Future<void> addTask(String listId, String title) async {
    final tasks = List<Task>.from(tasksByList[listId] ?? []);
    if (kIsWeb) {
      final task = await api.createTask(listId, title);
      tasks.add(task);
    } else {
      final task = Task(
        id: _uuid.v4(),
        listId: listId,
        title: title,
        description: '',
        completed: false,
        position: tasks.length,
        createdAt: _now(),
        updatedAt: _now(),
      );
      await _db.upsertTask(task);
      tasks.add(task);
    }
    tasksByList[listId] = tasks;
    notifyListeners();
  }

  Future<void> toggleTask(Task task) async {
    if (kIsWeb) {
      final updated = await api.updateTask(
        task.listId,
        task.id,
        completed: !task.completed,
      );
      _replaceTask(updated);
    } else {
      final updated = task.copyWith(completed: !task.completed, updatedAt: _now());
      await _db.upsertTask(updated);
      _replaceTask(updated);
    }
    notifyListeners();
  }

  Future<void> updateTask(
    Task task, {
    String? title,
    String? description,
  }) async {
    if (kIsWeb) {
      final updated = await api.updateTask(
        task.listId,
        task.id,
        title: title,
        description: description,
      );
      _replaceTask(updated);
    } else {
      final updated = task.copyWith(
        title: title ?? task.title,
        description: description ?? task.description,
        updatedAt: _now(),
      );
      await _db.upsertTask(updated);
      _replaceTask(updated);
    }
    notifyListeners();
  }

  Future<void> deleteTask(Task task) async {
    if (kIsWeb) {
      await api.deleteTask(task.listId, task.id);
    } else {
      await _db.deleteTask(task.id);
    }
    tasksByList[task.listId]?.removeWhere((t) => t.id == task.id);
    notifyListeners();
  }

  Future<void> reorderTasks(String listId, int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex--;
    final tasks = List<Task>.from(tasksByList[listId] ?? []);
    final item = tasks.removeAt(oldIndex);
    tasks.insert(newIndex, item);
    for (int i = 0; i < tasks.length; i++) {
      tasks[i] = tasks[i].copyWith(position: i, updatedAt: _now());
    }
    tasksByList[listId] = tasks;
    notifyListeners();
    if (kIsWeb) {
      await api.reorderTasks(listId, tasks.map((t) => t.id).toList());
    } else {
      await _db.reorderTasks(listId, tasks.map((t) => t.id).toList());
    }
  }

  // ---- Sync (Android only) ----

  Future<void> syncWithServer() async {
    if (kIsWeb) return;
    isSyncing = true;
    syncError = null;
    notifyListeners();
    try {
      final allTasks = tasksByList.values.expand((t) => t).toList();
      final result = await api.postSync(lists, allTasks);
      await _db.importAll(result.lists, result.tasks);
      lists = result.lists;
      tasksByList = {};
      for (final list in result.lists) {
        tasksByList[list.id] = result.tasks
            .where((t) => t.listId == list.id)
            .toList()
          ..sort((a, b) => a.position.compareTo(b.position));
      }
      lastSyncTime = DateTime.now();
    } catch (e) {
      syncError = e.toString();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  void _replaceTask(Task task) {
    final tasks = tasksByList[task.listId];
    if (tasks == null) return;
    final idx = tasks.indexWhere((t) => t.id == task.id);
    if (idx >= 0) tasks[idx] = task;
  }
}
