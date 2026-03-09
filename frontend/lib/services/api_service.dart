import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task_list.dart';
import '../models/task.dart';

class SyncData {
  final List<TaskList> lists;
  final List<Task> tasks;
  SyncData({required this.lists, required this.tasks});
}

class ApiService {
  final String baseUrl;

  ApiService(this.baseUrl);

  Map<String, String> get _headers => {'Content-Type': 'application/json'};

  // ---- Lists ----

  Future<List<TaskList>> getLists() async {
    final res = await http.get(Uri.parse('$baseUrl/api/lists'));
    _check(res);
    final List data = jsonDecode(res.body);
    return data.map((j) => TaskList.fromJson(j)).toList();
  }

  Future<TaskList> createList(String title) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/lists'),
      headers: _headers,
      body: jsonEncode({'title': title}),
    );
    _check(res);
    return TaskList.fromJson(jsonDecode(res.body));
  }

  Future<TaskList> updateList(String id, String title) async {
    final res = await http.put(
      Uri.parse('$baseUrl/api/lists/$id'),
      headers: _headers,
      body: jsonEncode({'title': title}),
    );
    _check(res);
    return TaskList.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteList(String id) async {
    final res = await http.delete(Uri.parse('$baseUrl/api/lists/$id'));
    _check(res);
  }

  Future<void> reorderLists(List<String> ids) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/lists/reorder'),
      headers: _headers,
      body: jsonEncode({'ids': ids}),
    );
    _check(res);
  }

  // ---- Tasks ----

  Future<List<Task>> getTasks(String listId) async {
    final res = await http.get(Uri.parse('$baseUrl/api/lists/$listId/tasks'));
    _check(res);
    final List data = jsonDecode(res.body);
    return data.map((j) => Task.fromJson(j)).toList();
  }

  Future<Task> createTask(String listId, String title) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/lists/$listId/tasks'),
      headers: _headers,
      body: jsonEncode({'title': title}),
    );
    _check(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<Task> updateTask(
    String listId,
    String id, {
    String? title,
    String? description,
    bool? completed,
  }) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (description != null) body['description'] = description;
    if (completed != null) body['completed'] = completed;

    final res = await http.put(
      Uri.parse('$baseUrl/api/lists/$listId/tasks/$id'),
      headers: _headers,
      body: jsonEncode(body),
    );
    _check(res);
    return Task.fromJson(jsonDecode(res.body));
  }

  Future<void> deleteTask(String listId, String id) async {
    final res = await http.delete(Uri.parse('$baseUrl/api/lists/$listId/tasks/$id'));
    _check(res);
  }

  Future<void> reorderTasks(String listId, List<String> ids) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/lists/$listId/tasks/reorder'),
      headers: _headers,
      body: jsonEncode({'ids': ids}),
    );
    _check(res);
  }

  // ---- Sync ----

  Future<SyncData> getSync() async {
    final res = await http.get(Uri.parse('$baseUrl/api/sync'));
    _check(res);
    final json = jsonDecode(res.body);
    return SyncData(
      lists: (json['lists'] as List).map((j) => TaskList.fromJson(j)).toList(),
      tasks: (json['tasks'] as List).map((j) => Task.fromJson(j)).toList(),
    );
  }

  Future<SyncData> postSync(List<TaskList> lists, List<Task> tasks) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/sync'),
      headers: _headers,
      body: jsonEncode({
        'lists': lists.map((l) => l.toJson()).toList(),
        'tasks': tasks.map((t) => t.toJson()).toList(),
      }),
    );
    _check(res);
    final json = jsonDecode(res.body);
    return SyncData(
      lists: (json['lists'] as List).map((j) => TaskList.fromJson(j)).toList(),
      tasks: (json['tasks'] as List).map((j) => Task.fromJson(j)).toList(),
    );
  }

  void _check(http.Response res) {
    if (res.statusCode >= 400) {
      throw Exception('HTTP ${res.statusCode}: ${res.body}');
    }
  }
}
