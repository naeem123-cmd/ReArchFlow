
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../theme/app_colors.dart';

class ArchitectProfileEditorScreen extends StatefulWidget {
  const ArchitectProfileEditorScreen({super.key});

  @override
  State<ArchitectProfileEditorScreen> createState() =>
      _ArchitectProfileEditorScreenState();
}

class _ArchitectProfileEditorScreenState
    extends State<ArchitectProfileEditorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  final _name = TextEditingController();
  final _profession = TextEditingController();
  final _company = TextEditingController();
  final _location = TextEditingController();
  final _experience = TextEditingController();
  final _phone = TextEditingController();
  final _bio = TextEditingController();
  final _skills = TextEditingController();

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF191C20);

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  bool _loading = true;
  bool _saving = false;
  bool _uploadingPhoto = false;
  bool _addingProject = false;
  bool _isPublic = false;

  String _photoUrl = '';
  String _email = '';
  String _role = '';

  List<Map<String, dynamic>> _portfolio = [];

  User? get _user => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> get _profileRef =>
      _db.collection('users').doc(_user!.uid);

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _name.dispose();
    _profession.dispose();
    _company.dispose();
    _location.dispose();
    _experience.dispose();
    _phone.dispose();
    _bio.dispose();
    _skills.dispose();
    super.dispose();
  }

  // ==========================================================
  // MESSAGE
  // ==========================================================

  void _toast(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: _surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // ==========================================================
  // LOAD PROFILE
  // ==========================================================

  Future<void> _loadProfile() async {
    final user = _user;

    if (user == null) {
      if (mounted) {
        setState(() => _loading = false);
      }

      _toast('Please log in to edit your profile.');
      return;
    }

    try {
      final snapshot = await _profileRef.get();
      final data = snapshot.data() ?? <String, dynamic>{};

      _name.text = _read(data, ['fullName', 'name']);

      if (_name.text.isEmpty) {
        _name.text =
            '${_read(data, ['firstName'])} '
                '${_read(data, ['lastName'])}'.trim();
      }

      _profession.text =
          _read(data, ['profession', 'designation']);

      _company.text =
          _read(data, ['company', 'companyName', 'organization']);

      _location.text =
          _read(data, ['location', 'city', 'baseLocation']);

      _experience.text =
          _read(data, ['experienceYears', 'experience']);

      _phone.text =
          _read(data, ['phone', 'phoneNumber', 'mobile']);

      _bio.text = _read(data, ['bio', 'about']);

      final skillsValue = data['skills'];

      if (skillsValue is List) {
        _skills.text = skillsValue
            .map((e) => e.toString())
            .join(', ');
      } else {
        _skills.text = _read(data, ['skills', 'expertise']);
      }

      _photoUrl = _read(
        data,
        [
          'profilePhotoUrl',
          'photoURL',
          'photoUrl',
          'profileImageUrl',
        ],
      );

      _email = user.email ?? _read(data, ['email']);
      _role = _read(data, ['role']).toLowerCase();

      final publicSnapshot =
      await _db.collection('public_profiles').doc(user.uid).get();

      _isPublic = publicSnapshot.data()?['isPublic'] == true;

      await _loadPortfolio();

    } catch (e) {
      debugPrint('Profile load error: $e');
      _toast(
        'Profile load nahi hua. Firebase permissions check karo.',
      );
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  // ==========================================================
  // PROFESSIONAL PUBLISH PERMISSION
  // ==========================================================

  bool _canPublishPublicProfile() {
    final role = _role
        .trim()
        .toLowerCase()
        .replaceAll('_', ' ');

    final profession = _profession.text
        .trim()
        .toLowerCase()
        .replaceAll('_', ' ');

    if (role == 'admin' ||
        role == 'client' ||
        role == 'marketplace user') {
      return false;
    }

    const allowedRoles = <String>{
      'professional',
      'team',
      'architect',
      'architectural designer',
      'interior designer',
      'designer',
      'site engineer',
      'consultant',
      'contractor',
      '3d visualizer',
    };

    return allowedRoles.contains(role) ||
        allowedRoles.contains(profession);
  }

  // ==========================================================
  // SYNC PUBLIC PROFILE
  // ==========================================================

  Future<void> _syncPublicProfile({
    required String fullName,
    required String profession,
    required String company,
    required String city,
    required String bio,
    required List<String> skills,
    required int experienceYears,
    required String profilePhotoUrl,
  }) async {
    final user = _user;
    if (user == null) return;

    final publicRef =
    _db.collection('public_profiles').doc(user.uid);

    if (!_canPublishPublicProfile()) {
      _isPublic = false;

      await publicRef.set({
        'uid': user.uid,
        'isPublic': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return;
    }

    // Keep incomplete/private profile hidden.
    if (!_isPublic) {
      await publicRef.set({
        'uid': user.uid,
        'isPublic': false,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return;
    }

    // Validate required public details.
    if (fullName.trim().isEmpty ||
        profession.trim().isEmpty ||
        city.trim().isEmpty) {
      throw Exception(
        'Name, profession and city are required before publishing.',
      );
    }

    // Only approved public fields are stored here.
    // Email and phone are intentionally excluded.
    await publicRef.set({
      'uid': user.uid,
      'fullName': fullName.trim(),
      'profession': profession.trim(),
      'company': company.trim(),
      'city': city.trim(),
      'bio': bio.trim(),
      'skills': skills,
      'experienceYears': experienceYears,
      'profilePhotoUrl': profilePhotoUrl.trim(),
      'isPublic': true,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  // ==========================================================
  // READ HELPER
  // ==========================================================

  String _read(
      Map<String, dynamic> data,
      List<String> keys,
      ) {
    for (final key in keys) {
      final value = data[key];

      if (value != null &&
          value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return '';
  }

  List<String> _skillList() {
    return _skills.text
        .split(',')
        .map((skill) => skill.trim())
        .where((skill) => skill.isNotEmpty)
        .toList();
  }

  // ==========================================================
  // PROFILE PHOTO UPLOAD
  // ==========================================================

  Future<void> _pickProfilePhoto() async {
    final user = _user;

    if (user == null || _uploadingPhoto) return;

    try {
      final image = await _picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );

      if (image == null) return;

      setState(() => _uploadingPhoto = true);

      final reference = _storage
          .ref()
          .child('architect_profiles/${user.uid}/profile.jpg');

      await reference.putFile(
        File(image.path),
        SettableMetadata(contentType: 'image/jpeg'),
      );

      final url = await reference.getDownloadURL();

      await _profileRef.set({
        'profilePhotoUrl': url,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      final current = await _profileRef.get();
      final data = current.data() ?? <String, dynamic>{};

      final skillValue = data['skills'];

      final savedSkills = skillValue is List
          ? skillValue.map((e) => e.toString()).toList()
          : _read(data, ['skills', 'expertise'])
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();

      await _syncPublicProfile(
        fullName: _read(data, ['fullName', 'name']),
        profession: _read(data, ['profession', 'designation']),
        company: _read(
          data,
          ['company', 'companyName', 'organization'],
        ),
        city: _read(
          data,
          ['city', 'location', 'baseLocation'],
        ),
        bio: _read(data, ['bio', 'about']),
        skills: savedSkills,
        experienceYears: int.tryParse(
          _read(data, ['experienceYears', 'experience']),
        ) ??
            0,
        profilePhotoUrl: url,
      );

      if (!mounted) return;

      setState(() => _photoUrl = url);

      _toast('Profile photo updated successfully.');

    } catch (e) {
      debugPrint('Profile photo upload error: $e');
      _toast(
        'Photo upload failed. Firebase Storage rules check karo.',
      );
    } finally {
      if (mounted) {
        setState(() => _uploadingPhoto = false);
      }
    }
  }

  // ==========================================================
  // SAVE PROFILE
  // ==========================================================

  Future<void> _saveProfile() async {
    final user = _user;

    if (user == null) {
      _toast('Please log in first.');
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    if (_saving) return;

    setState(() => _saving = true);

    try {
      final fullName = _name.text.trim();

      final nameParts = fullName.split(RegExp(r'\s+'));

      final firstName = nameParts.first;

      final lastName = nameParts.length > 1
          ? nameParts.skip(1).join(' ')
          : '';

      final skillList = _skillList();

      final years = int.parse(_experience.text.trim());

      // Save private account information.
      await _profileRef.set({
        'uid': user.uid,
        'fullName': fullName,
        'name': fullName,
        'firstName': firstName,
        'lastName': lastName,
        'email': user.email ?? _email,
        'profession': _profession.text.trim(),
        'designation': _profession.text.trim(),
        'company': _company.text.trim(),
        'location': _location.text.trim(),
        'city': _location.text.trim(),
        'experienceYears': years,
        'phone': _phone.text.trim(),
        'bio': _bio.text.trim(),
        'skills': skillList,
        'profilePhotoUrl': _photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Sync approved fields to public directory.
      await _syncPublicProfile(
        fullName: fullName,
        profession: _profession.text.trim(),
        company: _company.text.trim(),
        city: _location.text.trim(),
        bio: _bio.text.trim(),
        skills: skillList,
        experienceYears: years,
        profilePhotoUrl: _photoUrl,
      );

      if (!mounted) return;

      _toast(
        _isPublic
            ? 'Profile saved and published successfully.'
            : 'Profile saved. Your profile is private.',
      );

    } catch (e) {
      debugPrint('Profile save error: $e');

      _toast(
        'Profile save nahi hua. Firestore rules check karo.',
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  // ==========================================================
  // ADD PORTFOLIO PROJECT
  // ==========================================================

  Future<void> _addPortfolioProject() async {
    final user = _user;

    if (user == null || _addingProject) return;

    final titleController = TextEditingController();
    final locationController = TextEditingController();
    final descriptionController = TextEditingController();
    final typeController = TextEditingController();

    XFile? selectedImage;
    bool completed = true;

    try {
      final result = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          bool picking = false;

          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                backgroundColor: _surface,
                title: const Text(
                  'Add portfolio project',
                  style: TextStyle(color: _ivory),
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _dialogField(
                        titleController,
                        'Project name',
                      ),
                      const SizedBox(height: 12),
                      _dialogField(
                        locationController,
                        'Location / area',
                      ),
                      const SizedBox(height: 12),
                      _dialogField(
                        typeController,
                        'Project type',
                      ),
                      const SizedBox(height: 12),
                      _dialogField(
                        descriptionController,
                        'Project description',
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: completed,
                        activeThumbColor: _gold,
                        title: const Text(
                          'Completed project',
                          style: TextStyle(
                            color: _ivory,
                            fontSize: 13,
                          ),
                        ),
                        onChanged: (value) {
                          setDialogState(
                                () => completed = value,
                          );
                        },
                      ),
                      OutlinedButton.icon(
                        onPressed: picking
                            ? null
                            : () async {
                          setDialogState(
                                () => picking = true,
                          );

                          try {
                            selectedImage =
                            await _picker.pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 85,
                              maxWidth: 1800,
                            );
                          } finally {
                            setDialogState(
                                  () => picking = false,
                            );
                          }
                        },
                        icon: const Icon(
                          Icons.image_outlined,
                        ),
                        label: Text(
                          selectedImage == null
                              ? 'Choose project photo (optional)'
                              : 'Photo selected',
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, false),
                    child: const Text('Cancel'),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (titleController.text.trim().isEmpty) {
                        return;
                      }

                      Navigator.pop(dialogContext, true);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                    ),
                    child: const Text('Save project'),
                  ),
                ],
              );
            },
          );
        },
      );

      if (result != true) return;

      if (titleController.text.trim().isEmpty) {
        _toast('Project name is required.');
        return;
      }

      setState(() => _addingProject = true);

      final projectRef =
      _db.collection('architect_projects').doc();

      String imageUrl = '';

      if (selectedImage != null) {
        final storageRef = _storage.ref().child(
          'architect_portfolios/${user.uid}/${projectRef.id}/cover.jpg',
        );

        await storageRef.putFile(
          File(selectedImage!.path),
          SettableMetadata(contentType: 'image/jpeg'),
        );

        imageUrl = await storageRef.getDownloadURL();
      }

      final title = titleController.text.trim();
      final location = locationController.text.trim();
      final description = descriptionController.text.trim();
      final type = typeController.text.trim();

      await projectRef.set({
        'architectId': user.uid,
        'ownerId': user.uid,
        'title': title,
        'projectName': title,
        'location': location,
        'city': location,
        'description': description,
        'projectType': type,
        'status': completed ? 'Completed' : 'In Progress',
        'isPublic': true,
        'coverImageUrl': imageUrl,
        'imageUrls': imageUrl.isEmpty ? <String>[] : [imageUrl],
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      await _loadPortfolio();

      _toast('Portfolio project added.');

    } catch (e) {
      debugPrint('Portfolio upload error: $e');

      _toast(
        'Project upload failed. Firebase rules/storage check karo.',
      );
    } finally {
      titleController.dispose();
      locationController.dispose();
      descriptionController.dispose();
      typeController.dispose();

      if (mounted) {
        setState(() => _addingProject = false);
      }
    }
  }

  // ==========================================================
  // LOAD PORTFOLIO
  // ==========================================================

  Future<void> _loadPortfolio() async {
    final user = _user;
    if (user == null) return;

    try {
      final snapshot = await _db
          .collection('architect_projects')
          .where('architectId', isEqualTo: user.uid)
          .get();

      final projects = snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data(),
        };
      }).toList();

      projects.sort((a, b) {
        final first = a['createdAt'];
        final second = b['createdAt'];

        final firstDate = first is Timestamp
            ? first.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);

        final secondDate = second is Timestamp
            ? second.toDate()
            : DateTime.fromMillisecondsSinceEpoch(0);

        return secondDate.compareTo(firstDate);
      });

      if (!mounted) return;

      setState(() => _portfolio = projects);

    } catch (e) {
      debugPrint('Portfolio load error: $e');
      _toast('Portfolio load failed. Check Firestore permissions.');
    }
  }

  // ==========================================================
  // DELETE PORTFOLIO PROJECT
  // ==========================================================

  Future<void> _deleteProject(
      Map<String, dynamic> project,
      ) async {
    final id = project['id']?.toString() ?? '';

    if (id.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: _surface,
        title: const Text(
          'Delete portfolio project?',
          style: TextStyle(color: _ivory),
        ),
        content: const Text(
          'This removes the portfolio record. Uploaded images may need separate Storage cleanup.',
          style: TextStyle(color: _muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db
          .collection('architect_projects')
          .doc(id)
          .delete();

      await _loadPortfolio();

      _toast('Portfolio record deleted.');

    } catch (e) {
      debugPrint('Portfolio delete error: $e');
      _toast('Delete failed. Firestore rules check karo.');
    }
  }

  // ==========================================================
  // DIALOG FIELD
  // ==========================================================

  Widget _dialogField(
      TextEditingController controller,
      String label, {
        int maxLines = 1,
      }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(
        color: _ivory,
        fontSize: 13,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(
          color: _muted,
          fontSize: 12,
        ),
        enabledBorder: const UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.glassBorder,
          ),
        ),
        focusedBorder: const UnderlineInputBorder(
          borderSide: BorderSide(color: _gold),
        ),
      ),
    );
  }

  // ==========================================================
  // FORM FIELD
  // ==========================================================

  Widget _field(
      TextEditingController controller,
      String label,
      IconData icon, {
        int maxLines = 1,
        TextInputType keyboardType = TextInputType.text,
        String? Function(String?)? validator,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        validator: validator,
        style: const TextStyle(
          color: _ivory,
          fontSize: 13,
        ),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(
            color: _muted,
            fontSize: 12,
          ),
          prefixIcon: Icon(
            icon,
            color: _gold,
            size: 19,
          ),
          filled: true,
          fillColor: _surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(
              color: AppColors.glassBorder,
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(
              color: AppColors.glassBorder,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: const BorderSide(
              color: _gold,
            ),
          ),
        ),
      ),
    );
  }

  // ==========================================================
  // SECTION TITLE
  // ==========================================================

  Widget _sectionTitle(
      String title,
      String subtitle,
      ) {
    return Padding(
      padding: const EdgeInsets.only(
        bottom: 14,
        top: 12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _ivory,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // PORTFOLIO CARD
  // ==========================================================

  Widget _portfolioCard(
      Map<String, dynamic> project,
      ) {
    final image = _read(
      project,
      ['coverImageUrl', 'imageUrl', 'photoUrl'],
    );

    final title = _read(
      project,
      ['title', 'projectName', 'name'],
    );

    final location = _read(
      project,
      ['location', 'city'],
    );

    final status = _read(project, ['status']);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.glassBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (image.isNotEmpty)
            Image.network(
              image,
              width: double.infinity,
              height: 145,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) {
                return const SizedBox(
                  height: 80,
                  child: Center(
                    child: Icon(
                      Icons.broken_image_outlined,
                      color: _muted,
                    ),
                  ),
                );
              },
            ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                    CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.isEmpty
                            ? 'Untitled project'
                            : title,
                        style: const TextStyle(
                          color: _ivory,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        [
                          location,
                          status,
                        ].where((v) => v.isNotEmpty).join(' • '),
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete portfolio project',
                  onPressed: () => _deleteProject(project),
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.redAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================================
  // BUILD
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: CircularProgressIndicator(
            color: _gold,
          ),
        ),
      );
    }

    if (_user == null) {
      return Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: AppColors.scaffold,
          title: const Text('Professional Profile'),
        ),
        body: const Center(
          child: Text(
            'Please log in to continue.',
            style: TextStyle(color: _ivory),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        iconTheme: const IconThemeData(
          color: _ivory,
        ),
        title: const Text(
          'Professional Profile',
          style: TextStyle(
            color: _ivory,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          18,
          15,
          18,
          35,
        ),
        children: [
          // PROFILE HEADER
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF30291E),
                  Color(0xFF191C20),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: _gold.withOpacity(0.35),
              ),
            ),
            child: Column(
              children: [
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    CircleAvatar(
                      radius: 48,
                      backgroundColor:
                      _gold.withOpacity(0.15),
                      backgroundImage: _photoUrl.isNotEmpty
                          ? NetworkImage(_photoUrl)
                          : null,
                      child: _photoUrl.isEmpty
                          ? const Icon(
                        Icons.person_rounded,
                        color: _gold,
                        size: 46,
                      )
                          : null,
                    ),
                    Material(
                      color: _gold,
                      shape: const CircleBorder(),
                      child: InkWell(
                        onTap: _uploadingPhoto
                            ? null
                            : _pickProfilePhoto,
                        customBorder: const CircleBorder(),
                        child: Padding(
                          padding: const EdgeInsets.all(9),
                          child: _uploadingPhoto
                              ? const SizedBox(
                            height: 17,
                            width: 17,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                              : const Icon(
                            Icons.camera_alt_rounded,
                            color: Colors.black,
                            size: 17,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  _name.text.isEmpty
                      ? 'Your professional profile'
                      : _name.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  _email,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'Account role: ${_role.isEmpty ? 'Not set' : _role}',
                  style: const TextStyle(
                    color: _gold,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Use your real details and completed work to build your professional presence.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // PROFESSIONAL INFORMATION
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _sectionTitle(
                  'Professional information',
                  'These details appear on your professional profile.',
                ),

                _field(
                  _name,
                  'Full name',
                  Icons.person_outline_rounded,
                  validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Enter your name'
                      : null,
                ),

                _field(
                  _profession,
                  'Profession',
                  Icons.architecture_rounded,
                  validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Enter your profession'
                      : null,
                ),

                _field(
                  _company,
                  'Company / studio',
                  Icons.business_outlined,
                ),

                _field(
                  _location,
                  'Base location / city',
                  Icons.location_on_outlined,
                  validator: (value) =>
                  value == null || value.trim().isEmpty
                      ? 'Enter your location'
                      : null,
                ),

                _field(
                  _experience,
                  'Years of experience',
                  Icons.workspace_premium_outlined,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    if (value == null ||
                        value.trim().isEmpty) {
                      return 'Enter experience in years (0 if fresher)';
                    }

                    final number =
                    int.tryParse(value.trim());

                    if (number == null ||
                        number < 0 ||
                        number > 80) {
                      return 'Enter a valid number';
                    }

                    return null;
                  },
                ),

                _field(
                  _phone,
                  'Contact phone',
                  Icons.phone_outlined,
                  keyboardType: TextInputType.phone,
                ),

                _field(
                  _skills,
                  'Skills / expertise (comma separated)',
                  Icons.handyman_outlined,
                  maxLines: 2,
                ),

                _field(
                  _bio,
                  'About you',
                  Icons.notes_rounded,
                  maxLines: 4,
                ),

                // PUBLIC PROFILE SWITCH
                Container(
                  margin: const EdgeInsets.only(
                    bottom: 18,
                    top: 4,
                  ),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: _surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.glassBorder,
                    ),
                  ),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    activeThumbColor: _gold,
                    value:
                    _canPublishPublicProfile() && _isPublic,
                    onChanged: !_canPublishPublicProfile()
                        ? null
                        : (value) {
                      setState(() => _isPublic = value);
                    },
                    title: const Text(
                      'Public Profile',
                      style: TextStyle(
                        color: _ivory,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      !_canPublishPublicProfile()
                          ? 'This account type cannot publish a professional profile.'
                          : _isPublic
                          ? 'Your professional details can appear in the public directory.'
                          : 'Your profile stays private until you enable this option.',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.5,
                      ),
                    ),
                  ),
                ),

                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _saving
                        ? null
                        : _saveProfile,
                    icon: _saving
                        ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                        : const Icon(Icons.save_rounded),
                    label: Text(
                      _saving
                          ? 'Saving...'
                          : 'Save profile',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        vertical: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          // PORTFOLIO SECTION
          Row(
            children: [
              Expanded(
                child: _sectionTitle(
                  'Project portfolio',
                  'Show completed projects and their real photos.',
                ),
              ),
              IconButton.filled(
                tooltip: 'Add project',
                onPressed: _addingProject
                    ? null
                    : _addPortfolioProject,
                style: IconButton.styleFrom(
                  backgroundColor: _gold,
                  foregroundColor: Colors.black,
                ),
                icon: _addingProject
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.black,
                  ),
                )
                    : const Icon(Icons.add_rounded),
              ),
            ],
          ),

          if (_portfolio.isEmpty)
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(
                  color: AppColors.glassBorder,
                ),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.photo_library_outlined,
                    color: _gold,
                    size: 34,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No portfolio projects yet',
                    style: TextStyle(
                      color: _ivory,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Tap + to add your first real project.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            )
          else
            ..._portfolio.map(_portfolioCard),
        ],
      ),
    );
  }
}
