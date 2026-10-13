import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ActivityService {

  static Future<void> logActivity({
    required String projectId,
    required String action,
  }) async {

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .collection('activity') // 🔥 FIXED (timeline match)
        .add({
      'action': action,
      'userId': user.uid,
      'userEmail': user.email ?? "Unknown", // 🔥 NEW
      'createdAt': Timestamp.now(),
      'type': 'general', // 🔥 future use
    });
  }
}