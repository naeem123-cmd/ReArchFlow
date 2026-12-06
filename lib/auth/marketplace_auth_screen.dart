
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../network/client_collaboration_request_screen.dart';

class MarketplaceAuthScreen extends StatefulWidget {
  final String professionalId;
  final String professionalName;

  const MarketplaceAuthScreen({
    super.key,
    required this.professionalId,
    required this.professionalName,
  });

  @override
  State<MarketplaceAuthScreen> createState() =>
      _MarketplaceAuthScreenState();
}

class _MarketplaceAuthScreenState extends State<MarketplaceAuthScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLogin = true;
  bool _loading = false;
  bool _hidePassword = true;

  static const Color _background = Color(0xFF0B0C0E);
  static const Color _surface = Color(0xFF17191C);
  static const Color _gold = Color(0xFFD9B875);
  static const Color _muted = Color(0xFF9A9DA3);

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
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

  Future<void> _continueToRequest(User user) async {
    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<bool>(
        builder: (_) => ClientCollaborationRequestScreen(
          professionalId: widget.professionalId,
          professionalName: widget.professionalName,
        ),
      ),
    );
  }

  Future<void> _login() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _loading = true);

    try {
      final credential =
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Unable to verify your account.');
      }

      await _continueToRequest(user);
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'user-not-found' =>
        'No account found with this email. Please create an account.',
        'wrong-password' ||
        'invalid-credential' =>
        'Incorrect email or password.',
        'invalid-email' => 'Please enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        'too-many-requests' =>
        'Too many attempts. Please try again later.',
        'network-request-failed' =>
        'Network error. Check your internet connection.',
        _ => 'Login failed. Please try again.',
      };

      _showMessage(message);
    } catch (e) {
      debugPrint('MARKETPLACE LOGIN ERROR: $e');
      _showMessage('Unable to login. Please try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _register() async {
    if (_loading) return;
    if (!_formKey.currentState!.validate()) return;

    FocusScope.of(context).unfocus();

    setState(() => _loading = true);

    User? createdUser;

    try {
      final credential =
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Firebase did not return a user account.');
      }

      createdUser = user;

      final fullName = _nameController.text.trim();

      await user.updateDisplayName(fullName);

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'firstName': fullName,
        'lastName': '',
        'fullName': fullName,
        'name': fullName,
        'email': _emailController.text.trim(),
        'role': 'marketplace_user',
        'accountType': 'marketplace',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await _continueToRequest(user);
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'email-already-in-use' =>
        'This email is already registered. Please login.',
        'invalid-email' => 'Please enter a valid email address.',
        'weak-password' => 'Choose a stronger password.',
        'operation-not-allowed' =>
        'Email/password registration is disabled in Firebase.',
        'network-request-failed' =>
        'Network error. Check your internet connection.',
        _ => 'Registration failed. Please try again.',
      };

      _showMessage(message);
    } on FirebaseException catch (e) {
      debugPrint(
        'MARKETPLACE REGISTRATION FIRESTORE ERROR: '
            '${e.code} ${e.message}',
      );

      // If Firestore rejects the new account document,
      // attempt to remove the just-created Auth account.
      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (deleteError) {
          debugPrint(
            'AUTH CLEANUP ERROR: $deleteError',
          );
        }
      }

      _showMessage(
        e.code == 'permission-denied'
            ? 'Account save permission denied. Firestore Rules need updating.'
            : 'Unable to save your account. Please try again.',
      );
    } catch (e) {
      debugPrint('MARKETPLACE REGISTRATION ERROR: $e');

      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (deleteError) {
          debugPrint('AUTH CLEANUP ERROR: $deleteError');
        }
      }

      _showMessage(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String? _validateEmail(String? value) {
    final email = value?.trim() ?? '';

    if (email.isEmpty) return 'Email is required';

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(email)) {
      return 'Enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (!_isLogin && value.length < 6) {
      return 'Password must be at least 6 characters';
    }

    return null;
  }

  InputDecoration _decoration({
    required String label,
    required IconData icon,
    Widget? suffix,
  }) {
    return InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: _gold),
      suffixIcon: suffix,
      labelStyle: const TextStyle(color: _muted),
      filled: true,
      fillColor: _surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.white12),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _gold),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  Future<void> _resetPassword() async {
    final email = _emailController.text.trim();

    if (email.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      _showMessage('Enter your email address first.');
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: email,
      );

      _showMessage(
        'If the account exists, a password reset email will be sent.',
      );
    } on FirebaseAuthException catch (e) {
      debugPrint('PASSWORD RESET ERROR: ${e.code}');
      _showMessage('Unable to send reset email. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('ReArch Flow Account'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: _gold.withOpacity(0.3),
                        ),
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            radius: 25,
                            backgroundColor: Color(0x22D9B875),
                            child: Icon(
                              Icons.handshake_outlined,
                              color: _gold,
                              size: 27,
                            ),
                          ),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Continue your collaboration',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  'With ${widget.professionalName}',
                                  style: const TextStyle(
                                    color: _gold,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    Text(
                      _isLogin ? 'Welcome Back' : 'Create Your Account',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _isLogin
                          ? 'Login to continue your request.'
                          : 'Join ReArch Flow to connect with architecture professionals.',
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 25),

                    if (!_isLogin) ...[
                      TextFormField(
                        controller: _nameController,
                        textCapitalization: TextCapitalization.words,
                        style: const TextStyle(color: Colors.white),
                        decoration: _decoration(
                          label: 'Full Name',
                          icon: Icons.person_outline,
                        ),
                        validator: (value) {
                          if (!_isLogin &&
                              (value == null ||
                                  value.trim().length < 2)) {
                            return 'Enter your full name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 15),
                    ],

                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      style: const TextStyle(color: Colors.white),
                      decoration: _decoration(
                        label: 'Email Address',
                        icon: Icons.email_outlined,
                      ),
                      validator: _validateEmail,
                    ),

                    const SizedBox(height: 15),

                    TextFormField(
                      controller: _passwordController,
                      obscureText: _hidePassword,
                      style: const TextStyle(color: Colors.white),
                      decoration: _decoration(
                        label: 'Password',
                        icon: Icons.lock_outline,
                        suffix: IconButton(
                          onPressed: () {
                            setState(() {
                              _hidePassword = !_hidePassword;
                            });
                          },
                          icon: Icon(
                            _hidePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: _muted,
                          ),
                        ),
                      ),
                      validator: _validatePassword,
                    ),

                    if (_isLogin)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _loading ? null : _resetPassword,
                          child: const Text(
                            'Forgot Password?',
                            style: TextStyle(color: _gold),
                          ),
                        ),
                      ),

                    const SizedBox(height: 15),

                    SizedBox(
                      height: 53,
                      child: ElevatedButton(
                        onPressed: _loading
                            ? null
                            : (_isLogin ? _login : _register),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: Colors.black,
                          disabledBackgroundColor:
                          _gold.withOpacity(0.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _loading
                            ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.black,
                            strokeWidth: 2,
                          ),
                        )
                            : Text(
                          _isLogin
                              ? 'Login & Continue'
                              : 'Create Account & Continue',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _isLogin
                              ? "Don't have an account?"
                              : 'Already have an account?',
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 12,
                          ),
                        ),
                        TextButton(
                          onPressed: _loading
                              ? null
                              : () {
                            setState(() {
                              _isLogin = !_isLogin;
                            });
                          },
                          child: Text(
                            _isLogin ? 'Create Account' : 'Login',
                            style: const TextStyle(
                              color: _gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 15),

                    const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: _gold,
                          size: 15,
                        ),
                        SizedBox(width: 7),
                        Text(
                          'Your account is protected by ReArch Flow',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 10,
                          ),
                        ),
                      ],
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
