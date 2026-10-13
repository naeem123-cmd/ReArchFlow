import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// 🔥 CREATE PROJECT (Admin)
  Future<void> createProject({
    required String name,
    required String clientId,
    required List<String> teamIds,
  }) async {

    final doc = _db.collection('projects').doc();

    await doc.set({
      'id': doc.id,
      'name': name,
      'clientId': clientId,
      'teamIds': teamIds,
      'status': 'In Progress',
      'createdAt': Timestamp.now(),
    });
  }

  /// 🔥 ADMIN - Get All Projects
  Stream<List<Map<String, dynamic>>> allProjects() {
    return _db
        .collection('projects')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return doc.data();
      }).toList();
    });
  }

  /// 🔥 CLIENT - Only Own Projects
  Stream<List<Map<String, dynamic>>> clientProjects(String uid) {
    return _db
        .collection('projects')
        .where('clientId', isEqualTo: uid) // 👈 IMPORTANT FILTER
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return doc.data();
      }).toList();
    });
  }

  /// 🔥 TEAM - Assigned Projects Only
  Stream<List<Map<String, dynamic>>> teamProjects(String uid) {
    return _db
        .collection('projects')
        .where('teamIds', arrayContains: uid) // 👈 IMPORTANT FILTER
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return doc.data();
      }).toList();
    });
  }

  /// 🔥 UPDATE PROJECT STATUS (Team)
  Future<void> updateStatus({
    required String projectId,
    required String status,
  }) async {
    await _db.collection('projects').doc(projectId).update({
      'status': status,
    });
  }

  /// 🔥 ADMIN DASHBOARD STATS
  Stream<Map<String, int>> adminStats() {
    return _db.collection('projects').snapshots().map((snapshot) {

      int total = snapshot.docs.length;
      int active = 0;
      int completed = 0;

      for (var doc in snapshot.docs) {
        if (doc['status'] == 'Completed') {
          completed++;
        } else {
          active++;
        }
      }

      return {
        'total': total,
        'active': active,
        'completed': completed,
      };
    });
  }
}
