
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CollaborationRequestScreen extends StatefulWidget {
  final String professionalId;
  final String professionalName;

  const CollaborationRequestScreen({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  @override
  State<CollaborationRequestScreen> createState() =>
      _CollaborationRequestScreenState();
}

class _CollaborationRequestScreenState
    extends State<CollaborationRequestScreen> {
  static const Color gold = Color(0xFFD5B878);
  static const Color background = Color(0xFF0B0D0F);
  static const Color surface = Color(0xFF181A1E);
  static const Color muted = Color(0xFFA4A6AD);

  final _formKey = GlobalKey<FormState>();

  final _cityController = TextEditingController();
  final _budgetController = TextEditingController();
  final _areaController = TextEditingController();
  final _detailsController = TextEditingController();

  String _projectType = 'Residential';
  String _timeline = 'Within 1 month';

  bool _submitting = false;

  final List<String> _projectTypes = const [
    'Residential',
    'Commercial',
    'Office',
    'Retail / Store',
    'Hospitality',
    'Industrial',
    'Other',
  ];

  final List<String> _timelines = const [
    'Immediately',
    'Within 1 month',
    'Within 3 months',
    'Within 6 months',
    'Just exploring',
  ];

  @override
  void dispose() {
    _cityController.dispose();
    _budgetController.dispose();
    _areaController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: surface,
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  Future<void> _submitRequest() async {
    if (_submitting) return;

    if (!_formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please login with your Client account.');
      return;
    }

    if (user.uid == widget.professionalId) {
      _showMessage('You cannot send a request to your own profile.');
      return;
    }

    setState(() => _submitting = true);

    try {
      final db = FirebaseFirestore.instance;

      // 1. Verify the logged-in account.
      final clientSnapshot = await db
          .collection('users')
          .doc(user.uid)
          .get();

      if (!clientSnapshot.exists) {
        throw Exception('Your account profile was not found.');
      }

      final clientData = clientSnapshot.data() ?? {};

      final role = (clientData['role'] ?? '')
          .toString()
          .trim()
          .toLowerCase();

      if (role != 'client') {
        throw Exception(
          'Only Client accounts can send collaboration requests.',
        );
      }

      // 2. Verify that the professional has a published profile.
      final professionalSnapshot = await db
          .collection('public_profiles')
          .doc(widget.professionalId)
          .get();

      if (!professionalSnapshot.exists) {
        throw Exception('Professional profile not found.');
      }

      final professionalData =
          professionalSnapshot.data() ?? {};

      if (professionalData['isPublic'] != true) {
        throw Exception(
          'This professional profile is not currently available.',
        );
      }

      // 3. Prepare client information.
      final clientName = (
          clientData['fullName'] ??
              clientData['name'] ??
              user.displayName ??
              'ReArchFlow Client'
      ).toString().trim();

      // 4. Generate a unique collaboration request.
      final requestRef =
      db.collection('collaboration_requests').doc();

      // 5. Save the request.
      await requestRef.set({
        'requestId': requestRef.id,

        'clientId': user.uid,
        'clientName': clientName,

        'professionalId': widget.professionalId,
        'professionalName': widget.professionalName,

        'projectType': _projectType,
        'projectCity': _cityController.text.trim(),
        'projectArea': _areaController.text.trim(),
        'budgetRange': _budgetController.text.trim(),

        'projectBrief': _detailsController.text.trim(),

        'timeline': _timeline,

        // Platform attribution: fixed value.
        'source': 'ReArch Flow',

        'status': 'pending',
        'meetingStatus': 'not_scheduled',

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      _showMessage(
        'Your collaboration request has been sent successfully.',
      );

      Navigator.of(context).pop(true);
    } on FirebaseException catch (e) {
      debugPrint(
        'COLLABORATION FIREBASE ERROR: ${e.code} ${e.message}',
      );

      if (e.code == 'permission-denied') {
        _showMessage(
          'Firestore permission denied. Security rules need to be configured.',
        );
      } else {
        _showMessage(
          'Unable to submit your request. Please try again.',
        );
      }
    } catch (e) {
      debugPrint('COLLABORATION REQUEST ERROR: $e');

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  InputDecoration _decoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(
        color: muted,
        fontSize: 12,
      ),
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.all(15),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: BorderSide(
          color: Colors.white.withOpacity(0.08),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(13),
        borderSide: const BorderSide(color: gold),
      ),
      errorStyle: const TextStyle(fontSize: 11),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'This field is required.';
            }
            return null;
          },
          decoration: _decoration(hint),
        ),
      ],
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          dropdownColor: surface,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          iconEnabledColor: gold,
          decoration: _decoration('Select an option'),
          items: items.map((item) {
            return DropdownMenuItem<String>(
              value: item,
              child: Text(item),
            );
          }).toList(),
          onChanged: _submitting ? null : onChanged,
        ),
      ],
    );
  }

  Widget _loginRequired() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.lock_outline_rounded,
              color: gold,
              size: 48,
            ),
            const SizedBox(height: 15),
            const Text(
              'Client login required',
              style: TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Login with your Client account to connect '
                  'with this professional.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () {
                Navigator.of(context).pushNamed('/login');
              },
              style: FilledButton.styleFrom(
                backgroundColor: gold,
                foregroundColor: Colors.black,
              ),
              child: const Text('Go to Login'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Collaboration Request',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: user == null
          ? _loginRequired()
          : SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              20, 12, 20, 30,
            ),
            children: [
              // Professional header.
              Container(
                padding: const EdgeInsets.all(19),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF30291E),
                      Color(0xFF181A1E),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: gold.withOpacity(0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(
                          Icons.handshake_outlined,
                          color: gold,
                          size: 18,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'REARCH FLOW COLLABORATION',
                          style: TextStyle(
                            color: gold,
                            fontSize: 10,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      widget.professionalName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Tell us about your project. '
                          'Your selected professional will receive '
                          'your collaboration request.',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              _sectionTitle(
                'Project information',
                'Share the basic details of your project.',
              ),

              _dropdown(
                label: 'Project category',
                value: _projectType,
                items: _projectTypes,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _projectType = value);
                  }
                },
              ),

              const SizedBox(height: 18),

              _field(
                label: 'Project city',
                hint: 'Example: Gurgaon',
                controller: _cityController,
              ),

              const SizedBox(height: 18),

              _field(
                label: 'Area / Sector',
                hint: 'Example: Sector 67, Gurgaon',
                controller: _areaController,
              ),

              const SizedBox(height: 18),

              _field(
                label: 'Estimated budget',
                hint: 'Example: ₹10 lakh - ₹20 lakh',
                controller: _budgetController,
              ),

              const SizedBox(height: 18),

              _dropdown(
                label: 'Expected project timeline',
                value: _timeline,
                items: _timelines,
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _timeline = value);
                  }
                },
              ),

              const SizedBox(height: 28),

              _sectionTitle(
                'Project brief',
                'Explain what you want to design or build.',
              ),

              _field(
                label: 'Project requirements',
                hint:
                'Example: I need a 3BHK residential interior '
                    'design with a modern luxury theme. '
                    'Please include space planning, furniture, '
                    'false ceiling and complete execution details.',
                controller: _detailsController,
                maxLines: 6,
              ),

              const SizedBox(height: 22),

              // Platform attribution information.
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: gold.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: gold.withOpacity(0.22),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: gold,
                      size: 20,
                    ),
                    SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        'This enquiry will be recorded through '
                            'ReArch Flow. Your collaboration request '
                            'can be tracked inside the platform.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              SizedBox(
                height: 55,
                child: FilledButton.icon(
                  onPressed:
                  _submitting ? null : _submitRequest,
                  icon: _submitting
                      ? const SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.black,
                    ),
                  )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    _submitting
                        ? 'Sending request...'
                        : 'Send Collaboration Request',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: gold,
                    foregroundColor: Colors.black,
                    disabledBackgroundColor:
                    gold.withOpacity(0.5),
                    textStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              const Text(
                'By submitting, you agree that your project '
                    'requirements may be shared with the selected '
                    'professional for this enquiry.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: muted,
                  fontSize: 10,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
