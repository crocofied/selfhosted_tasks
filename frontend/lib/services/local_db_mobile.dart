import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/task_list.dart';
import '../models/task.dart';

class LocalDb {
  late Database _db;

  static Future<LocalDb> open() async {
    final instance = LocalDb._();
    await instance._init();
    return instance;
  }

  LocalDb._();

  Future<void> _init() async {
    final dbPath = await getDatabasesPath();
    _db = await openDatabase(
      join(dbPath, 'tasks_local.db'),
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE task_lists (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            position INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE tasks (
            id TEXT PRIMARY KEY,
            list_id TEXT NOT NULL,
            title TEXT NOT NULL,
            description TEXT NOT NULL DEFAULT '',
            completed INTEGER NOT NULL DEFAULT 0,
            position INTEGER NOT NULL DEFAULT 0,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<List<TaskList>> getLists() async {
    final rows = await _db.query('task_lists', orderBy: 'position ASC');
    return rows.map((r) => TaskList.fromJson(r)).toList();
  }

  Future<List<Task>> getTasksForList(String listId) async {
    final rows = await _db.query(
      'tasks',
      where: 'list_id = ?',
      whereArgs: [listId],
      orderBy: 'position ASC',
    );
    return rows.map((r) => Task.fromJson(r)).toList();
  }

  Future<void> upsertList(TaskList list) async {
    await _db.insert(
      'task_lists',
      list.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertTask(Task task) async {
    await _db.insert(
      'tasks',
      task.toJson(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> deleteList(String id) async {
    await _db.delete('tasks', where: 'list_id = ?', whereArgs: [id]);
    await _db.delete('task_lists', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteTask(String id) async {
    await _db.delete('tasks', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> reorderLists(List<String> ids) async {
    final batch = _db.batch();
    for (int i = 0; i < ids.length; i++) {
      batch.update(
        'task_lists',
        {'position': i, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [ids[i]],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> reorderTasks(String listId, List<String> ids) async {
    final batch = _db.batch();
    for (int i = 0; i < ids.length; i++) {
      batch.update(
        'tasks',
        {'position': i, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ? AND list_id = ?',
        whereArgs: [ids[i], listId],
      );
    }
    await batch.commit(noResult: true);
  }

  Future<void> importAll(List<TaskList> lists, List<Task> tasks) async {
    await _db.transaction((txn) async {
      await txn.delete('tasks');
      await txn.delete('task_lists');
      for (final list in lists) {
        await txn.insert('task_lists', list.toJson());
      }
      for (final task in tasks) {
        await txn.insert('tasks', task.toJson());
      }
    });
  }
}
