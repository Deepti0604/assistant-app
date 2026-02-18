class TaskModel {
  final String id;
  final String title;
  final String? notes;
  final String status; // ASSIGNED | IN_PROGRESS | COMPLETED
  final DateTime? dueAt;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  TaskModel({
    required this.id,
    required this.title,
    required this.status,
    this.notes,
    this.dueAt,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'notes': notes,
      'status': status,
      'due_at': dueAt, // service converts to Timestamp
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}