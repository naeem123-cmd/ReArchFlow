class TaskModel {
  String title;
  String status;
  String priority;
  DateTime deadline;
  DateTime createdAt;

  TaskModel({
    required this.title,
    required this.status,
    required this.priority,
    required this.deadline,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'status': status,
      'priority': priority,
      'deadline': deadline.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      title: map['title'] ?? '',
      status: map['status'] ?? 'In Progress',
      priority: map['priority'] ?? 'Low',
      deadline: DateTime.parse(map['deadline']),
      createdAt: DateTime.parse(map['createdAt']),
    );
  }
}