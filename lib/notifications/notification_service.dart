import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// 🔴 UNREAD
  Stream<QuerySnapshot> getUnreadNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .where('isRead', isEqualTo: false)
        .snapshots();
  }

  /// 📄 ALL NOTIFICATIONS (🔥 FIXED)
  Stream<QuerySnapshot> getAllNotifications(String userId) {
    return _firestore
        .collection('notifications')
        .where('userId', isEqualTo: userId)
        .snapshots(); // ❌ orderBy removed (important)
  }

  /// ✅ MARK AS READ
  Future<void> markAsRead(String docId) async {
    await _firestore
        .collection('notifications')
        .doc(docId)
        .update({'isRead': true});
  }

  /// 📤 SEND NOTIFICATION
  Future<void> sendNotification({
    required String userId,
    required String title,
    required String message,
  }) async {
    await _firestore.collection('notifications').add({
      'userId': userId,
      'title': title,
      'message': message,
      'createdAt': FieldValue.serverTimestamp(), // 🔥 FIX
      'isRead': false,
    });
  }
}