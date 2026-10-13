import 'package:cloud_firestore/cloud_firestore.dart';
import 'project_progress_service.dart';

class TaskService {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  /// GET TASKS STREAM
  Stream<QuerySnapshot> getTasks(String projectId) {

    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .orderBy('createdAt')
        .snapshots();
  }

  /// ADD TASK
  Future<void> addTask(
      String projectId,
      String title,
      String assignedTo,
      DateTime deadline,
      ) async {

    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .add({

      'title': title,
      'assignedTo': assignedTo,
      'deadline': deadline,
      'status': "Pending",
      'createdAt': Timestamp.now(),

    });

    /// UPDATE PROJECT PROGRESS
    await ProjectProgressService.updateProgress(projectId);
  }

  /// UPDATE TASK STATUS
  Future<void> updateTaskStatus(
      String projectId,
      String taskId,
      String status,
      ) async {

    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .doc(taskId)
        .update({
      'status': status,
    });

    /// UPDATE PROGRESS
    await ProjectProgressService.updateProgress(projectId);
  }

  /// DELETE TASK
  Future<void> deleteTask(
      String projectId,
      String taskId,
      ) async {

    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .doc(taskId)
        .delete();

    /// UPDATE PROGRESS
    await ProjectProgressService.updateProgress(projectId);
  }
}