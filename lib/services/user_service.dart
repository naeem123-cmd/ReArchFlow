import 'package:cloud_firestore/cloud_firestore.dart';

class UserService {
  final _db = FirebaseFirestore.instance;

  /// ================= ROLE =================

  /// Get user role
  Future<String?> getUserRole(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) {
      return null;
    }

    return doc.data()?['role'];
  }

  /// Save user role + name (UPDATED 🔥)
  Future<void> setUserRole({
    required String uid,
    required String email,
    required String role,
    String? fullName, // 🔥 NEW
  }) async {
    await _db.collection('users').doc(uid).set({
      'email': email,
      'role': role,
      'fullName': fullName ?? "User", // 🔥 NEW
      'createdAt': Timestamp.now(),
    }, SetOptions(merge: true)); // 🔥 IMPORTANT (overwrite na ho)
  }

  /// ================= NAME SYSTEM 🔥 =================

  /// Get user name
  Future<String> getUserName(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();

    if (!doc.exists) return "User";

    return doc.data()?['fullName'] ?? "User";
  }

  /// Update user name
  Future<void> updateUserName({
    required String uid,
    required String fullName,
  }) async {
    await _db.collection('users').doc(uid).update({
      'fullName': fullName,
    });
  }
}