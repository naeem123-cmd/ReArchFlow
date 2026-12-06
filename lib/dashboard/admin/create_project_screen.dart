
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class CreateProjectScreen extends StatefulWidget {
  const CreateProjectScreen({super.key});

  @override
  State<CreateProjectScreen> createState() => _CreateProjectScreenState();
}

class _CreateProjectScreenState extends State<CreateProjectScreen> {
  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _red = Color(0xFFFF777F);

  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  String? _selectedClientId;
  final Set<String> _selectedTeamIds = {};

  bool _loading = false;

  String _profileName(Map<String, dynamic> data) {
    for (final key in ['fullName', 'name', 'displayName']) {
      final value = data[key]?.toString().trim() ?? '';
      if (value.isNotEmpty) return value;
    }

    final firstName = data['firstName']?.toString().trim() ?? '';
    final lastName = data['lastName']?.toString().trim() ?? '';
    final combined = '$firstName $lastName'.trim();

    if (combined.isNotEmpty) return combined;

    return data['email']?.toString().trim().isNotEmpty == true
        ? data['email'].toString().trim()
        : 'Unnamed user';
  }

  String _email(Map<String, dynamic> data) {
    return data['email']?.toString().trim() ?? '';
  }

  Future<void> _createProject() async {
    if (_loading) return;

    if (!_formKey.currentState!.validate()) return;

    if (_selectedClientId == null) {
      _showMessage('Please select a client.', isError: true);
      return;
    }

    if (_selectedTeamIds.isEmpty) {
      _showMessage(
        'Please assign at least one team member.',
        isError: true,
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage(
        'Your session has expired. Please log in again.',
        isError: true,
      );
      return;
    }

    setState(() => _loading = true);

    try {
      final clientSnapshot =
      await _db.collection('users').doc(_selectedClientId).get();

      if (!clientSnapshot.exists || clientSnapshot.data() == null) {
        throw Exception('The selected client profile no longer exists.');
      }

      final clientData = clientSnapshot.data()!;

      final clientName = _profileName(clientData);
      final clientEmail = _email(clientData);

      final projectName = _nameController.text.trim();
      final now = Timestamp.now();

      await _db.collection('projects').add({
        'name': projectName,
        'projectName': projectName,
        'clientId': _selectedClientId,
        'clientName': clientName,
        'clientEmail': clientEmail,
        'teamIds': _selectedTeamIds.toList(),
        'progress': 0.0,
        'status': 'In Progress',
        'createdBy': user.uid,
        'createdAt': now,
        'lastMessage': '',
        'lastMessageTime': now,
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Project created successfully.'),
          backgroundColor: Color(0xFF245B48),
        ),
      );

      Navigator.of(context).pop();
    } catch (error, stackTrace) {
      debugPrint('Create project failed: $error');
      debugPrintStack(stackTrace: stackTrace);

      if (mounted) {
        _showMessage(
          error is FirebaseException &&
              error.code == 'permission-denied'
              ? 'Permission denied. Check your Firestore security rules.'
              : 'Project could not be created. Please try again.',
          isError: true,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _showMessage(
      String message, {
        bool isError = false,
      }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError
              ? const Color(0xFF7A3038)
              : const Color(0xFF245B48),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        foregroundColor: _ivory,
        elevation: 0,
        title: const Text(
          'Create Project',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    _introCard(),
                    const SizedBox(height: 25),

                    _sectionTitle('PROJECT DETAILS'),
                    const SizedBox(height: 12),

                    _label('Project name'),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _nameController,
                      textCapitalization: TextCapitalization.words,
                      style: const TextStyle(
                        color: _ivory,
                        fontSize: 14,
                      ),
                      decoration: _inputDecoration(
                        hint: 'Enter project name',
                        icon: Icons.apartment_rounded,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Project name is required.';
                        }

                        if (value.trim().length < 3) {
                          return 'Enter at least 3 characters.';
                        }

                        return null;
                      },
                    ),

                    const SizedBox(height: 25),
                    _sectionTitle('CLIENT ASSIGNMENT'),
                    const SizedBox(height: 12),

                    _label('Select client'),
                    const SizedBox(height: 8),
                    _clientDropdown(),

                    const SizedBox(height: 25),
                    _sectionTitle('TEAM ASSIGNMENT'),
                    const SizedBox(height: 8),

                    const Text(
                      'Select one or more team members for this project.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),

                    _teamList(),

                    const SizedBox(height: 16),
                    _selectedTeamSummary(),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
                decoration: BoxDecoration(
                  color: AppColors.scaffold,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.glassBorder.withOpacity(0.8),
                    ),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _createProject,
                    style: FilledButton.styleFrom(
                      backgroundColor: _gold,
                      foregroundColor: const Color(0xFF17130C),
                      disabledBackgroundColor: _gold.withOpacity(0.4),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    icon: _loading
                        ? const SizedBox(
                      height: 19,
                      width: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                        : const Icon(Icons.add_rounded),
                    label: Text(
                      _loading ? 'Creating project...' : 'CREATE PROJECT',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _introCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF30291D),
            Color(0xFF191B1E),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: _gold.withOpacity(0.28),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.add_business_rounded,
            color: _gold,
            size: 34,
          ),
          SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'New project workspace',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Create a project and assign its client and delivery team.',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _gold,
        fontSize: 10,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.4,
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        color: _ivory,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: AppColors.textHint,
        fontSize: 13,
      ),
      prefixIcon: Icon(
        icon,
        color: _gold,
        size: 20,
      ),
      filled: true,
      fillColor: AppColors.glass,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 16,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: AppColors.glassBorder,
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: _gold,
          width: 1.2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: _red,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(15),
        borderSide: const BorderSide(
          color: _red,
          width: 1.2,
        ),
      ),
    );
  }

  Widget _clientDropdown() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db
          .collection('users')
          .where('role', isEqualTo: 'client')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorCard(
            'Unable to load clients. Check Firestore permissions.',
          );
        }

        if (!snapshot.hasData) {
          return const LinearProgressIndicator(
            color: _gold,
            backgroundColor: AppColors.divider,
          );
        }

        final clients = snapshot.data!.docs;

        final selectedExists = clients.any(
              (doc) => doc.id == _selectedClientId,
        );

        if (!selectedExists && _selectedClientId != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _selectedClientId != null) {
              setState(() => _selectedClientId = null);
            }
          });
        }

        if (clients.isEmpty) {
          return _emptyCard(
            'No client accounts found. Register a client account first.',
            Icons.person_search_rounded,
          );
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: AppColors.glassBorder,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: selectedExists ? _selectedClientId : null,
              isExpanded: true,
              dropdownColor: AppColors.scaffoldDeep,
              hint: const Text(
                'Choose a client',
                style: TextStyle(
                  color: AppColors.textHint,
                  fontSize: 13,
                ),
              ),
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                color: _gold,
              ),
              items: clients.map((doc) {
                final data = doc.data();
                final name = _profileName(data);
                final email = _email(data);

                return DropdownMenuItem<String>(
                  value: doc.id,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ivory,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (email.isNotEmpty)
                        Text(
                          email,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                          ),
                        ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: _loading
                  ? null
                  : (value) {
                setState(() => _selectedClientId = value);
              },
            ),
          ),
        );
      },
    );
  }

  Widget _teamList() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _db
          .collection('users')
          .where('role', isEqualTo: 'team')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _errorCard(
            'Unable to load team members. Check Firestore permissions.',
          );
        }

        if (!snapshot.hasData) {
          return const Padding(
            padding: EdgeInsets.all(25),
            child: Center(
              child: CircularProgressIndicator(
                color: _gold,
              ),
            ),
          );
        }

        final members = snapshot.data!.docs;

        if (members.isEmpty) {
          return _emptyCard(
            'No team accounts found. Register team members first.',
            Icons.groups_rounded,
          );
        }

        return Column(
          children: members.map((doc) {
            final data = doc.data();
            final selected = _selectedTeamIds.contains(doc.id);
            final name = _profileName(data);
            final email = _email(data);

            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? _gold.withOpacity(0.75)
                      : AppColors.glassBorder,
                ),
              ),
              child: CheckboxListTile(
                value: selected,
                onChanged: _loading
                    ? null
                    : (checked) {
                  setState(() {
                    if (checked == true) {
                      _selectedTeamIds.add(doc.id);
                    } else {
                      _selectedTeamIds.remove(doc.id);
                    }
                  });
                },
                activeColor: _gold,
                checkColor: Colors.black,
                controlAffinity: ListTileControlAffinity.leading,
                secondary: CircleAvatar(
                  backgroundColor: _gold.withOpacity(0.12),
                  child: const Icon(
                    Icons.person_outline_rounded,
                    color: _gold,
                  ),
                ),
                title: Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: email.isEmpty
                    ? null
                    : Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                  ),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _selectedTeamSummary() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _gold.withOpacity(0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _gold.withOpacity(0.18),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.groups_rounded,
            color: _gold,
            size: 21,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              '${_selectedTeamIds.length} team member(s) selected',
              style: const TextStyle(
                color: _ivory,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(String message, IconData icon) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: AppColors.glassBorder,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: _gold, size: 25),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _red.withOpacity(0.08),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: _red.withOpacity(0.25),
        ),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: _red,
          fontSize: 12,
          height: 1.5,
        ),
      ),
    );
  }
}
