
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfessionalAuthScreen extends StatefulWidget {
  const ProfessionalAuthScreen({super.key});

  @override
  State<ProfessionalAuthScreen> createState() =>
      _ProfessionalAuthScreenState();
}

class _ProfessionalAuthScreenState
    extends State<ProfessionalAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLogin = false;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final Color _background = const Color(0xFF0B0C0E);
  final Color _surface = const Color(0xFF17191C);
  final Color _gold = const Color(0xFFD9B875);
  final Color _muted = const Color(0xFF9A9DA3);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: _surface,
        ),
      );
  }

  Future<void> _submit() async {
    if (_isLoading) return;

    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await _login();
      } else {
        await _register();
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(_authErrorMessage(e));
    } on FirebaseException catch (e) {
      debugPrint('PROFESSIONAL FIRESTORE ERROR: ${e.code} ${e.message}');

      _showMessage(
        e.code == 'permission-denied'
            ? 'Account save nahi ho paya. Firestore rules check karein.'
            : 'Unable to save your professional profile.',
      );
    } catch (e) {
      debugPrint('PROFESSIONAL AUTH ERROR: $e');
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _register() async {
    final fullName = _nameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    UserCredential? credential;

    try {
      credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Firebase user could not be created.');
      }

      await user.updateDisplayName(fullName);

      final db = FirebaseFirestore.instance;
      final batch = db.batch();

      final userRef = db.collection('users').doc(user.uid);
      final publicProfileRef =
      db.collection('public_profiles').doc(user.uid);

      batch.set(userRef, {
        'uid': user.uid,
        'firstName': fullName,
        'lastName': '',
        'fullName': fullName,
        'name': fullName,
        'email': email,
        'role': 'professional',
        'accountType': 'professional',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      batch.set(publicProfileRef, {
        'uid': user.uid,
        'fullName': fullName,
        'profession': '',
        'company': '',
        'city': '',
        'bio': '',
        'skills': <String>[],
        'experienceYears': 0,
        'profilePhotoUrl': '',
        'isPublic': false,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;

      _showMessage('Professional account created successfully.');

      // Parent authentication listener will route the user
      // to the Professional Dashboard after this screen closes.
      Navigator.of(context).pop();
    } catch (e) {
      // If Firestore profile creation fails, clean up the newly
      // created Firebase Auth account where possible.
      if (credential?.user != null) {
        try {
          await credential!.user!.delete();
        } catch (cleanupError) {
          debugPrint('AUTH CLEANUP ERROR: $cleanupError');
          await FirebaseAuth.instance.signOut();
        }
      }

      rethrow;
    }
  }

  Future<void> _login() async {
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    final credential = await FirebaseAuth.instance
        .signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Unable to login.');
    }

    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();

    final data = snapshot.data() ?? <String, dynamic>{};

    final role = (data['role'] ?? '').toString().toLowerCase();
    final accountType =
    (data['accountType'] ?? '').toString().toLowerCase();

    if (!snapshot.exists ||
        role != 'professional' ||
        accountType != 'professional') {
      await FirebaseAuth.instance.signOut();

      _showMessage(
        'This account is not registered as a Professional account.',
      );
      return;
    }

    if (!mounted) return;

    _showMessage('Welcome back!');

    // Root authentication listener will open the dashboard.
    Navigator.of(context).pop();
  }

  String _authErrorMessage(FirebaseAuthException e) {
    switch (e.code) {
      case 'email-already-in-use':
        return 'This email is already registered. Please log in.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'Please choose a stronger password.';
      case 'user-not-found':
        return 'No account found with this email.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your internet.';
      default:
        return e.message ?? 'Authentication failed. Please try again.';
    }
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    bool obscure = false,
    bool showToggle = false,
    VoidCallback? toggle,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
              color: _muted,
              fontSize: 13,
            ),
            prefixIcon: Icon(
              icon,
              color: _gold,
              size: 19,
            ),
            suffixIcon: showToggle
                ? IconButton(
              onPressed: toggle,
              icon: Icon(
                obscure
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: _muted,
                size: 19,
              ),
            )
                : null,
            filled: true,
            fillColor: _background,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide(
                color: Colors.white.withOpacity(0.08),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: BorderSide(
                color: _gold.withOpacity(0.8),
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(13),
              borderSide: const BorderSide(
                color: Colors.redAccent,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _goldButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: const Color(0xFF17130B),
          disabledBackgroundColor: _gold.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
          height: 21,
          width: 21,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: Color(0xFF17130B),
          ),
        )
            : Text(
          _isLogin ? 'Login to Account' : 'Create Professional Account',
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(23, 15, 23, 30),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.arrow_back_rounded,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: 65,
                      height: 65,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _gold.withOpacity(0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.architecture_rounded,
                        color: _gold,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 25),
                    Text(
                      _isLogin
                          ? 'Professional Login'
                          : 'Join the Professional Network',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.7,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      _isLogin
                          ? 'Access your professional dashboard and collaboration requests.'
                          : 'Create your professional account and showcase your work to potential clients.',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.6,
                      ),
                    ),
                    const SizedBox(height: 28),

                    if (!_isLogin) ...[
                      _inputField(
                        controller: _nameController,
                        label: 'Full Name',
                        hint: 'Enter your full name',
                        icon: Icons.person_outline_rounded,
                        validator: (value) {
                          if (value == null || value.trim().length < 3) {
                            return 'Please enter your full name.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                    ],

                    _inputField(
                      controller: _emailController,
                      label: 'Email Address',
                      hint: 'name@example.com',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (value) {
                        final email = value?.trim() ?? '';

                        if (email.isEmpty ||
                            !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                                .hasMatch(email)) {
                          return 'Please enter a valid email address.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 18),

                    _inputField(
                      controller: _passwordController,
                      label: 'Password',
                      hint: 'Enter password',
                      icon: Icons.lock_outline_rounded,
                      obscure: _obscurePassword,
                      showToggle: true,
                      toggle: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.length < 6) {
                          return 'Password must contain at least 6 characters.';
                        }
                        return null;
                      },
                    ),

                    if (!_isLogin) ...[
                      const SizedBox(height: 18),
                      _inputField(
                        controller: _confirmPasswordController,
                        label: 'Confirm Password',
                        hint: 'Re-enter password',
                        icon: Icons.lock_reset_rounded,
                        obscure: _obscureConfirmPassword,
                        showToggle: true,
                        toggle: () {
                          setState(() {
                            _obscureConfirmPassword =
                            !_obscureConfirmPassword;
                          });
                        },
                        validator: (value) {
                          if (value != _passwordController.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),
                    ],

                    const SizedBox(height: 25),
                    _goldButton(),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            _isLogin
                                ? "Don't have a professional account?"
                                : 'Already registered?',
                            style: TextStyle(
                              color: _muted,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _isLoading
                              ? null
                              : () {
                            setState(() {
                              _isLogin = !_isLogin;
                              _formKey.currentState?.reset();
                            });
                          },
                          child: Text(
                            _isLogin ? 'Create Account' : 'Login',
                            style: TextStyle(
                              color: _gold,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.07),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.verified_user_outlined,
                            color: _gold,
                            size: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Your professional profile will remain unpublished until you complete and publish the required profile details.',
                              style: TextStyle(
                                color: _muted,
                                fontSize: 11,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
