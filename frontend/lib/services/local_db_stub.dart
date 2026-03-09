// Web stub: no local persistence, AppState uses the API directly.
import '../models/task_list.dart';
import '../models/task.dart';

class LocalDb {
  static Future<LocalDb> open() async => LocalDb._();
  LocalDb._();

  Future<List<TaskList>> getLists() async => [];
  Future<List<Task>> getTasksForList(String listId) async => [];
  Future<void> upsertList(TaskList list) async {}
  Future<void> upsertTask(Task task) async {}
  Future<void> deleteList(String id) async {}
  Future<void> deleteTask(String id) async {}
  Future<void> reorderLists(List<String> ids) async {}
  Future<void> reorderTasks(String listId, List<String> ids) async {}
  Future<void> importAll(List<TaskList> lists, List<Task> tasks) async {}
}
