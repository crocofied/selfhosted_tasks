class Task {
  final String id;
  final String listId;
  final String title;
  final String description;
  final bool completed;
  final int position;
  final String createdAt;
  final String updatedAt;

  const Task({
    required this.id,
    required this.listId,
    required this.title,
    required this.description,
    required this.completed,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'] as String,
        listId: json['list_id'] as String,
        title: json['title'] as String,
        description: json['description'] as String? ?? '',
        completed: (json['completed'] as num?) == 1 || json['completed'] == true,
        position: (json['position'] as num).toInt(),
        createdAt: json['created_at'] as String,
        updatedAt: json['updated_at'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'list_id': listId,
        'title': title,
        'description': description,
        'completed': completed ? 1 : 0,
        'position': position,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  Task copyWith({
    String? title,
    String? description,
    bool? completed,
    int? position,
    String? updatedAt,
  }) =>
      Task(
        id: id,
        listId: listId,
        title: title ?? this.title,
        description: description ?? this.description,
        completed: completed ?? this.completed,
        position: position ?? this.position,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
