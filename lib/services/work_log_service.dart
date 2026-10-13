import 'package:cloud_firestore/cloud_firestore.dart';

class WorkLogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> addWorkLog({
    required String projectId,
    required String userId,
    required String userName,
    required String role,
    required String message,
    required int progress,
    List<String> attachments = const [],
  }) async {
    final docRef = _firestore
        .collection('projects')
        .doc(projectId)
        .collection('work_logs')
        .doc();

    await docRef.set({
      'userId': userId,
      'userName': userName,
      'role': role,
      'message': message,
      'progress': progress,
      'attachments': attachments,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Timeline Sync
    await _firestore
        .collection('projects')
        .doc(projectId)
        .collection('activity')
        .add({
      'type': 'work_log',
      'message': message,
      'userName': userName,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getWorkLogs(String projectId) {
    return _firestore
        .collection('projects')
        .doc(projectId)
        .collection('work_logs')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
}