
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ClientCollaborationRequestScreen extends StatefulWidget {
  final String professionalId;
  final String professionalName;

  const ClientCollaborationRequestScreen({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  @override
  State<ClientCollaborationRequestScreen> createState() =>
      _ClientCollaborationRequestScreenState();
}

class _ClientCollaborationRequestScreenState
    extends State<ClientCollaborationRequestScreen> {
  final _formKey = GlobalKey<FormState>();

  final _cityController = TextEditingController();
  final _areaController = TextEditingController();
  final _budgetController = TextEditingController();
  final _briefController = TextEditingController();

  String _projectType = 'Residential';
  String _timeline = 'Within 1 month';

  bool _sending = false;

  static const Color _background = Color(0xFF0B0C0E);
  static const Color _surface = Color(0xFF17191C);
  static const Color _gold = Color(0xFFD9B875);
  static const Color _muted = Color(0xFF9A9DA3);

  String get _uid =>
      FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void dispose() {
    _cityController.dispose();
    _areaController.dispose();
    _budgetController.dispose();
    _briefController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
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

  Future<void> _sendRequest() async {
    if (_sending) return;

    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please login to send a collaboration request.');
      return;
    }

    if (user.uid == widget.professionalId) {
      _showMessage('You cannot send a request to your own profile.');
      return;
    }

    setState(() => _sending = true);

    try {
      final db = FirebaseFirestore.instance;

      // 1. Verify authenticated user's account.
      final userSnapshot =
      await db.collection('users').doc(user.uid).get();

      if (!userSnapshot.exists) {
        throw Exception('Your account profile was not found.');
      }

      final userData = userSnapshot.data() ?? {};

      final role = (userData['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      final accountType = (userData['accountType'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      // Support both new marketplace accounts and existing clients.
      final isMarketplaceUser =
          role == 'marketplace_user' &&
              accountType == 'marketplace';

      final isExistingClient = role == 'client';

      if (!isMarketplaceUser && !isExistingClient) {
        throw Exception(
          'This account cannot send marketplace enquiries.',
        );
      }

      final clientName = (userData['fullName'] ??
          userData['name'] ??
          '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}')
          .toString()
          .trim();

      if (clientName.isEmpty) {
        throw Exception(
          'Please update your name in your account profile.',
        );
      }

      // 2. Verify professional's public profile.
      final professionalSnapshot = await db
          .collection('public_profiles')
          .doc(widget.professionalId)
          .get();

      if (!professionalSnapshot.exists) {
        throw Exception('Professional profile is not available.');
      }

      final professionalData =
          professionalSnapshot.data() ?? {};

      if (professionalData['isPublic'] != true) {
        throw Exception('This professional profile is not public.');
      }

      final professionalName =
      (professionalData['fullName'] ??
          widget.professionalName)
          .toString();

      // 3. Create request with a fixed platform source.
      final requestRef =
      db.collection('collaboration_requests').doc();

      await requestRef.set({
        'requestId': requestRef.id,
        'clientId': user.uid,
        'clientName': clientName,
        'professionalId': widget.professionalId,
        'professionalName': professionalName,
        'projectType': _projectType,
        'projectCity': _cityController.text.trim(),
        'projectArea': _areaController.text.trim(),
        'budgetRange': _budgetController.text.trim(),
        'projectBrief': _briefController.text.trim(),
        'timeline': _timeline,
        'source': 'ReArch Flow',
        'status': 'pending',
        'meetingStatus': 'not_scheduled',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showMessage('Collaboration request sent successfully.');

      Navigator.of(context).pop(true);
    } on FirebaseException catch (e) {
      debugPrint(
        'COLLABORATION REQUEST ERROR: ${e.code} ${e.message}',
      );

      _showMessage(
        e.code == 'permission-denied'
            ? 'Permission denied. Firestore Rules need updating.'
            : 'Unable to send request. Please try again.',
      );
    } catch (e) {
      debugPrint('COLLABORATION REQUEST ERROR: $e');

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    String? hint,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon, color: _gold),
        labelStyle: const TextStyle(color: _muted),
        hintStyle: const TextStyle(
          color: _muted,
          fontSize: 12,
        ),
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 17,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _gold),
        ),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label is required';
        }
        return null;
      },
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      dropdownColor: _surface,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: _muted),
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: Colors.white12),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: const BorderSide(color: _gold),
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem<String>(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: _sending ? null : onChanged,
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildProfessionalCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _gold.withOpacity(0.35),
        ),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 25,
            backgroundColor: Color(0x22D9B875),
            child: Icon(
              Icons.person_outline,
              color: _gold,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Sending enquiry to',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  widget.professionalName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.verified_outlined,
            color: _gold,
            size: 21,
          ),
        ],
      ),
    );
  }

  Widget _buildInformationNote() {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _gold.withOpacity(0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _gold.withOpacity(0.25),
        ),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.verified_user_outlined,
            color: _gold,
          ),
          SizedBox(width: 11),
          Expanded(
            child: Text(
              'Your enquiry will be recorded through ReArch Flow. '
                  'The professional can review and accept or reject your request.',
              style: TextStyle(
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

  @override
  Widget build(BuildContext context) {
    if (_uid.isEmpty) {
      return const Scaffold(
        backgroundColor: _background,
        body: Center(
          child: Text(
            'Please login to continue.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Collaboration Request',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _buildProfessionalCard(),

              const SizedBox(height: 27),

              _buildSectionTitle(
                'Project Details',
                'Tell the professional about your project.',
              ),

              const SizedBox(height: 17),

              _buildDropdown(
                label: 'Project Category',
                value: _projectType,
                items: const [
                  'Residential',
                  'Commercial',
                  'Office',
                  'Retail / Store',
                  'Hospitality',
                  'Other',
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _projectType = value);
                  }
                },
              ),

              const SizedBox(height: 15),

              _buildTextField(
                label: 'Project City',
                controller: _cityController,
                icon: Icons.location_city_outlined,
                hint: 'e.g. Gurgaon',
              ),

              const SizedBox(height: 15),

              _buildTextField(
                label: 'Project Area / Location',
                controller: _areaController,
                icon: Icons.location_on_outlined,
                hint: 'e.g. Golf Course Road',
              ),

              const SizedBox(height: 15),

              _buildTextField(
                label: 'Approximate Budget',
                controller: _budgetController,
                icon: Icons.currency_rupee,
                hint: 'e.g. ₹10–15 lakh',
              ),

              const SizedBox(height: 15),

              _buildDropdown(
                label: 'Expected Timeline',
                value: _timeline,
                items: const [
                  'Immediately',
                  'Within 1 month',
                  'Within 3 months',
                  'Within 6 months',
                  'Not decided yet',
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _timeline = value);
                  }
                },
              ),

              const SizedBox(height: 15),

              _buildTextField(
                label: 'Project Brief',
                controller: _briefController,
                icon: Icons.description_outlined,
                hint: 'Describe your project requirements...',
                maxLines: 5,
              ),

              const SizedBox(height: 25),

              _buildInformationNote(),

              const SizedBox(height: 23),

              SizedBox(
                height: 53,
                child: ElevatedButton(
                  onPressed: _sending ? null : _sendRequest,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                    _gold.withOpacity(0.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _sending
                      ? const SizedBox(
                    height: 21,
                    width: 21,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                      : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.handshake_outlined),
                      SizedBox(width: 9),
                      Text(
                        'Send Collaboration Request',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
