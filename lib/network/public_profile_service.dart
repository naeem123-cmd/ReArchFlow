
import 'package:cloud_firestore/cloud_firestore.dart';

/// Public profile data service for ReArchFlow.
///
/// Public directory queries only profiles with isPublic == true.
/// The service deliberately exposes no email, phone, or private user data.
class PublicProfileService {
  PublicProfileService({
    FirebaseFirestore? firestore,
  }) : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _profiles =>
      _firestore.collection('public_profiles');

  /// Only fields approved for public professional profiles.
  static const Set<String> publicFields = {
    'uid',
    'fullName',
    'profession',
    'company',
    'city',
    'bio',
    'skills',
    'experienceYears',
    'profilePhotoUrl',
    'isPublic',
    'updatedAt',
  };

  /// Streams published profiles for the public directory.
  Stream<List<Map<String, dynamic>>> watchPublicProfiles() {
    return _profiles
        .where('isPublic', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((document) => _sanitize(document.data()))
          .where((profile) => profile['isPublic'] == true)
          .toList();
    });
  }

  /// Reads one published profile.
  ///
  /// Returns null when the profile does not exist or is not public.
  Future<Map<String, dynamic>?> getPublicProfile(String uid) async {
    if (uid.trim().isEmpty) return null;

    final snapshot = await _profiles.doc(uid).get();

    if (!snapshot.exists) return null;

    final data = snapshot.data();
    if (data == null || data['isPublic'] != true) return null;

    return _sanitize(data);
  }

  /// Searches published profiles by name, profession, city,
  /// company, bio, and skills.
  ///
  /// Search is performed locally on the published profiles returned
  /// by Firestore. It does not query the private users collection.
  Future<List<Map<String, dynamic>>> searchPublicProfiles({
    String query = '',
    String profession = '',
    String city = '',
  }) async {
    final snapshot = await _profiles
        .where('isPublic', isEqualTo: true)
        .get();

    final normalizedQuery = query.trim().toLowerCase();
    final normalizedProfession = profession.trim().toLowerCase();
    final normalizedCity = city.trim().toLowerCase();

    final results = <Map<String, dynamic>>[];

    for (final document in snapshot.docs) {
      final profile = _sanitize(document.data());

      if (profile['isPublic'] != true) continue;

      final name = _string(profile, 'fullName').toLowerCase();
      final profileProfession =
      _string(profile, 'profession').toLowerCase();
      final company = _string(profile, 'company').toLowerCase();
      final profileCity = _string(profile, 'city').toLowerCase();
      final bio = _string(profile, 'bio').toLowerCase();

      final skillsValue = profile['skills'];
      final skills = skillsValue is List
          ? skillsValue.join(' ').toLowerCase()
          : '';

      final searchableText =
          '$name $profileProfession $company $profileCity $bio $skills';

      if (normalizedQuery.isNotEmpty &&
          !searchableText.contains(normalizedQuery)) {
        continue;
      }

      if (normalizedProfession.isNotEmpty &&
          !profileProfession.contains(normalizedProfession)) {
        continue;
      }

      if (normalizedCity.isNotEmpty &&
          !profileCity.contains(normalizedCity)) {
        continue;
      }

      results.add(profile);
    }

    return results;
  }

  /// Returns a new map containing only approved public fields.
  ///
  /// Any accidental extra fields, including email or phone, are omitted.
  Map<String, dynamic> _sanitize(Map<String, dynamic> source) {
    final result = <String, dynamic>{};

    for (final field in publicFields) {
      if (source.containsKey(field)) {
        result[field] = source[field];
      }
    }

    return result;
  }

  String _string(Map<String, dynamic> data, String key) {
    return data[key]?.toString().trim() ?? '';
  }
}
