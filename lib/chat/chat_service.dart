import 'package:cloud_firestore/cloud_firestore.dart';

class ChatService {
  final _db = FirebaseFirestore.instance;

  /// 🔹 EXISTING (UNCHANGED)
  Future<String> getOrCreateChat(
      String uid1, String uid2) async {
    final query = await _db
        .collection('chats')
        .where('users', arrayContains: uid1)
        .get();

    for (var doc in query.docs) {
      final users = List<String>.from(doc['users']);
      if (users.contains(uid2)) {
        return doc.id;
      }
    }

    final chat = await _db.collection('chats').add({
      'users': [uid1, uid2],
      'lastMessage': 'Hi',
      'updatedAt': FieldValue.serverTimestamp(),
    });

    return chat.id;
  }

  /// 🔥 NEW: PROJECT CHAT UNREAD COUNT
  Stream<int> getProjectUnreadCount({
    required String projectId,
    required String userId,
  }) {
    return _db
        .collection('projects')
        .doc(projectId)
        .collection('chats')
        .snapshots()
        .map((snapshot) {
      int count = 0;

      for (var doc in snapshot.docs) {
        final data = doc.data();
        List readBy = data['readBy'] ?? [];

        if (!readBy.contains(userId)) {
          count++;
        }
      }

      return count;
    });
  }

  /// 🔥 MARK ALL AS READ
  Future<void> markProjectChatAsRead({
    required String projectId,
    required String userId,
  }) async {
    final snapshot = await _db
        .collection('projects')
        .doc(projectId)
        .collection('chats')
        .get();

    for (var doc in snapshot.docs) {
      List readBy = doc['readBy'] ?? [];

      if (!readBy.contains(userId)) {
        await doc.reference.update({
          'readBy': FieldValue.arrayUnion([userId])
        });
      }
    }
  }

  /// 🔥 SEND PROJECT MESSAGE (UPDATED)
  Future<void> sendProjectMessage({
    required String projectId,
    required String message,
    required String senderId,
  }) async {
    await _db
        .collection('projects')
        .doc(projectId)
        .collection('chats')
        .add({
      'text': message,
      'senderId': senderId,
      'createdAt': Timestamp.now(),
      'readBy': [senderId], // 🔥 IMPORTANT
    });
  }
}