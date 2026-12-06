import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';

/// ReArch AI chat history stored in the signed-in user's private Firestore path.
/// Existing device-local JSON history is migrated on first access when possible.
class AIChatHistoryStore {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final Set<String> _migrationAttempted = <String>{};

  static CollectionReference<Map<String, dynamic>> _collection(String uid) {
    return _firestore.collection('users').doc(uid).collection('ai_conversations');
  }

  static Future<File> _legacyFileFor(String uid) async {
    final directory = await getApplicationDocumentsDirectory();
    final safeUid = uid.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return File('${directory.path}/rearch_ai_chats_$safeUid.json');
  }

  static Future<void> _migrateLegacyIfNeeded(String uid) async {
    if (_migrationAttempted.contains(uid)) return;
    _migrationAttempted.add(uid);
    try {
      final file = await _legacyFileFor(uid);
      if (!await file.exists()) return;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List) return;
      for (final raw in decoded.whereType<Map>()) {
        final chat = Map<String, dynamic>.from(raw);
        final id = (chat['id'] ?? '').toString().trim();
        if (id.isEmpty || id.contains('/')) continue;
        final ref = _collection(uid).doc(id);
        final existing = await ref.get();
        if (existing.exists) continue;
        final messages = _normaliseMessages(chat['messages']);
        await ref.set({
          'ownerUid': uid,
          'title': _safeTitle(chat['title']),
          'projectId': (chat['projectId'] ?? '').toString(),
          'messages': messages,
          'createdAt': _parseDate(chat['createdAt']) ?? FieldValue.serverTimestamp(),
          'updatedAt': _parseDate(chat['updatedAt']) ?? FieldValue.serverTimestamp(),
        });
      }
      await file.delete();
    } catch (_) {
      // Keep the local file if migration fails; the app can retry next launch.
      _migrationAttempted.remove(uid);
    }
  }

  static List<Map<String, String>> _normaliseMessages(dynamic value) {
    if (value is! List) return <Map<String, String>>[];
    final result = <Map<String, String>>[];
    var totalCharacters = 0;
    for (final raw in value.whereType<Map>().take(120)) {
      final map = <String, String>{};
      for (final key in ['user', 'ai']) {
        final value = raw[key];
        if (value is! String || value.isEmpty || totalCharacters >= 400000) continue;
        final remaining = 400000 - totalCharacters;
        final perMessageLimit = remaining < 12000 ? remaining : 12000;
        final safeText = value.length > perMessageLimit
            ? value.substring(0, perMessageLimit)
            : value;
        map[key] = safeText;
        totalCharacters += safeText.length;
      }
      if (map.isNotEmpty) result.add(map);
      if (totalCharacters >= 400000) break;
    }
    return result;
  }

  static DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  static String _safeTitle(dynamic value) {
    final title = (value ?? '').toString().trim();
    if (title.isEmpty) return 'New conversation';
    return title.length > 80 ? title.substring(0, 80) : title;
  }

  static Map<String, dynamic> _toChatMap(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    final updatedAt = _parseDate(data['updatedAt']);
    final createdAt = _parseDate(data['createdAt']);
    return <String, dynamic>{
      'id': doc.id,
      'title': _safeTitle(data['title']),
      'projectId': (data['projectId'] ?? '').toString(),
      'messages': _normaliseMessages(data['messages']),
      'updatedAt': (updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0)).toIso8601String(),
      'createdAt': (createdAt ?? updatedAt ?? DateTime.fromMillisecondsSinceEpoch(0)).toIso8601String(),
    };
  }

  static Future<List<Map<String, dynamic>>> list(String uid) async {
    await _migrateLegacyIfNeeded(uid);
    final snapshot = await _collection(uid).orderBy('updatedAt', descending: true).get();
    return snapshot.docs.map(_toChatMap).toList();
  }

  /// Live history updates from Firestore.
  static Stream<List<Map<String, dynamic>>> watch(String uid) async* {
    await _migrateLegacyIfNeeded(uid);
    yield* _collection(uid)
        .orderBy('updatedAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(_toChatMap).toList());
  }

  static Future<Map<String, dynamic>?> load(String uid, String id) async {
    await _migrateLegacyIfNeeded(uid);
    final snapshot = await _collection(uid).doc(id).get();
    if (!snapshot.exists) return null;
    final data = snapshot.data() ?? <String, dynamic>{};
    final updatedAt = _parseDate(data['updatedAt']);
    final createdAt = _parseDate(data['createdAt']);
    return <String, dynamic>{
      'id': snapshot.id,
      'title': _safeTitle(data['title']),
      'projectId': (data['projectId'] ?? '').toString(),
      'messages': _normaliseMessages(data['messages']),
      'updatedAt': (updatedAt ?? DateTime.now()).toIso8601String(),
      'createdAt': (createdAt ?? updatedAt ?? DateTime.now()).toIso8601String(),
    };
  }

  static Future<void> save(String uid, Map<String, dynamic> chat) async {
    await _migrateLegacyIfNeeded(uid);
    final id = (chat['id'] ?? '').toString().trim();
    if (id.isEmpty || id.contains('/')) throw ArgumentError('Invalid conversation ID.');
    final ref = _collection(uid).doc(id);
    final existing = await ref.get();
    final messages = _normaliseMessages(chat['messages']);
    await ref.set({
      'ownerUid': uid,
      'title': _safeTitle(chat['title']),
      'projectId': (chat['projectId'] ?? '').toString(),
      'messages': messages,
      'createdAt': existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Future<void> delete(String uid, String id) async {
    await _migrateLegacyIfNeeded(uid);
    await _collection(uid).doc(id).delete();
  }

  static Future<void> rename(String uid, String id, String title) async {
    await _migrateLegacyIfNeeded(uid);
    final ref = _collection(uid).doc(id);
    final snapshot = await ref.get();
    if (!snapshot.exists) return;
    await ref.update({
      'title': _safeTitle(title),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
