import 'package:cloud_firestore/cloud_firestore.dart';

class TaskAutomationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> handleTaskAction({
    required String projectId,
    required String userName,
    required String clientId,
    required String action, // created / updated / completed
    required String taskTitle,
  }) async {
    final now = Timestamp.now();

    String message = "$userName $action task: $taskTitle";

    // 📁 WORK LOG
    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('work_logs')
        .add({
      'message': message,
      'userName': userName,
      'createdAt': now,
    });

    // 📊 ACTIVITY
    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('activity')
        .add({
      'message': message,
      'createdAt': now,
    });

    // 🔔 NOTIFICATION (CLIENT)
    await _firestore.collection('notifications').add({
      'userId': clientId,
      'title': 'Task Update',
      'message': message,
      'createdAt': now,
      'isRead': false,
    });
  }
}