class TaskList {
  final String id;
  final String title;
  final int position;
  final String createdAt;
  final String updatedAt;

  const TaskList({
    required this.id,
    required this.title,
    required this.position,
    required this.createdAt,
    required this.updatedAt,
  });

  factory TaskList.fromJson(Map<String, dynamic> json) => TaskList(
        id: json['id'] as String,
        title: json['title'] as String,
        position: (json['position'] as num).toInt(),
        createdAt: json['created_at'] as String,
        updatedAt: json['updated_at'] as String,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'position': position,
        'created_at': createdAt,
        'updated_at': updatedAt,
      };

  TaskList copyWith({String? title, int? position, String? updatedAt}) => TaskList(
        id: id,
        title: title ?? this.title,
        position: position ?? this.position,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
}
