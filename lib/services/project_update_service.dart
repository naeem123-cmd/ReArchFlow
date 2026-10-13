import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectUpdateService {

  static Future<void> addUpdate({
    required String projectId,
    required String message,
    required String userName,
    required String clientId,
  }) async {

    final firestore = FirebaseFirestore.instance;

    /// 🔥 WORK LOG
    await firestore
        .collection("projects")
        .doc(projectId)
        .collection("work_logs")
        .add({
      "userName": userName,
      "message": message,
      "createdAt": FieldValue.serverTimestamp(),
    });

    /// 🔥 ACTIVITY
    await firestore
        .collection("projects")
        .doc(projectId)
        .collection("activity")
        .add({
      "message": message,
      "createdAt": FieldValue.serverTimestamp(),
    });

    /// 🔥 NOTIFICATION
    await firestore
        .collection("notifications")
        .add({
      "userId": clientId,
      "message": message,
      "read": false,
      "createdAt": FieldValue.serverTimestamp(),
    });
  }
}