import 'package:cloud_firestore/cloud_firestore.dart';

class StatsService {
  final _db = FirebaseFirestore.instance;

  Stream<Map<String, int>> statsStream() {
    return _db.collection('stats').doc('global').snapshots().map((doc) {
      final data = doc.data() ?? {};
      return {
        'projects': (data['projects'] ?? 0) as int,
        'tasks': (data['tasks'] ?? 0) as int,
        'messages': (data['messages'] ?? 0) as int,
      };
    });
  }
}
