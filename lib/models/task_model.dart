
import 'package:cloud_firestore/cloud_firestore.dart';

class TaskModel {
  final String title;
  final String status;
  final String priority;
  final DateTime? deadline;
  final DateTime? createdAt;
  final String? assignedTo;
  final String? assignedByName;

  const TaskModel({
    required this.title,
    required this.status,
    required this.priority,
    this.deadline,
    this.createdAt,
    this.assignedTo,
    this.assignedByName,
  });

  static DateTime? _parseDate(dynamic value) {
    if (value == null) return null;

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  factory TaskModel.fromMap(Map<String, dynamic> map) {
    return TaskModel(
      title: (map['title'] ?? '').toString(),
      status: (map['status'] ?? 'Pending').toString(),
      priority: (map['priority'] ?? 'Medium').toString(),
      deadline: _parseDate(map['deadline']),
      createdAt: _parseDate(map['createdAt']),
      assignedTo: map['assignedTo']?.toString(),
      assignedByName: map['assignedByName']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'status': status,
      'priority': priority,
      'deadline': deadline == null
          ? null
          : Timestamp.fromDate(deadline!),
      'createdAt': createdAt == null
          ? FieldValue.serverTimestamp()
          : Timestamp.fromDate(createdAt!),
      if (assignedTo != null) 'assignedTo': assignedTo,
      if (assignedByName != null)
        'assignedByName': assignedByName,
    };
  }

  bool get isCompleted => status.toLowerCase() == 'completed';

  bool get isOverdue {
    if (deadline == null || isCompleted) return false;

    final now = DateTime.now();
    final dueDate = DateTime(
      deadline!.year,
      deadline!.month,
      deadline!.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    return dueDate.isBefore(today);
  }
}
