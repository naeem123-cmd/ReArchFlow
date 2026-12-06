
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';
import '../widgets/glass_card.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();

  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool loading = false;
  bool hidePassword = true;
  bool hideConfirmPassword = true;

  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    firstName.dispose();
    lastName.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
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
          backgroundColor: AppColors.card,
        ),
      );
  }

  Widget _stagger(double start, double end, Widget child) {
    final animation = CurvedAnimation(
      parent: _entrance,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final value = animation.value.clamp(0.0, 1.0);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 16 * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    bool obscureText = false,
    Widget? suffixIcon,
    bool autocorrect = true,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      obscureText: obscureText,
      autocorrect: autocorrect,
      enableSuggestions: !obscureText,
      validator: validator,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
      ),
      decoration: InputDecoration(
        prefixIcon: Icon(
          icon,
          color: AppColors.primary,
          size: 20,
        ),
        hintText: label,
        suffixIcon: suffixIcon,
      ),
    );
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }

    if (value.trim().length < 2) {
      return 'Enter at least 2 characters';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final input = value?.trim() ?? '';

    if (input.isEmpty) {
      return 'Email is required';
    }

    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
        .hasMatch(input)) {
      return 'Enter a valid email address';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required';
    }

    if (value.length < 6) {
      return 'Use at least 6 characters';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please confirm your password';
    }

    if (value != password.text) {
      return 'Passwords do not match';
    }

    return null;
  }

  Future<void> register() async {
    if (loading) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    User? createdUser;

    try {
      final first = firstName.text.trim();
      final last = lastName.text.trim();
      final fullName = '$first $last'.trim();
      final emailAddress = email.text.trim();

      final credential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: emailAddress,
        password: password.text,
      );

      final user = credential.user;

      if (user == null) {
        throw Exception('Firebase did not return a user account.');
      }

      createdUser = user;

      await user.updateDisplayName(fullName);

      final userData = <String, dynamic>{
        'uid': user.uid,
        'firstName': first,
        'lastName': last,
        'fullName': fullName,
        'name': fullName,
        'email': emailAddress,

        // Workspace account starts without a role.
        // Admin / Team / Client selection happens next.
        'role': null,
        'accountType': 'workspace',

        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(userData);

      if (!mounted) return;

      _showMessage('Workspace account created successfully.');

      // Root listens to Firebase Auth and routes the new user
      // to RoleSelectionScreen because role is null.
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/root',
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      final message = switch (e.code) {
        'email-already-in-use' =>
        'This email is already registered. Please log in.',
        'invalid-email' =>
        'Please enter a valid email address.',
        'weak-password' =>
        'Choose a stronger password.',
        'operation-not-allowed' =>
        'Email/password registration is disabled in Firebase.',
        'network-request-failed' =>
        'Network error. Check your internet connection.',
        'too-many-requests' =>
        'Too many attempts. Please try again later.',
        _ => 'Registration failed. Please try again.',
      };

      _showMessage(message);
    } on FirebaseException catch (e) {
      debugPrint(
        'REGISTRATION FIRESTORE ERROR: ${e.code} ${e.message}',
      );

      if (createdUser != null) {
        try {
          await createdUser.delete();
        } catch (deleteError) {
          debugPrint('AUTH CLEANUP ERROR: $deleteError');
        }
      }

      _showMessage(
        e.code == 'permission-denied'
            ? 'Permission denied while saving your account. Check Firestore Rules.'
            : 'Could not save your account. Please try again.',
      );
    } catch (e) {
      debugPrint('REGISTRATION ERROR: $e');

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
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                keyboardDismissBehavior:
                ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(
                  22,
                  12,
                  22,
                  28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 40,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.stretch,
                      children: [
                        _stagger(
                          0,
                          0.45,
                          Row(
                            children: [
                              IconButton(
                                tooltip: 'Back to login',
                                onPressed: loading
                                    ? null
                                    : () =>
                                    Navigator.of(context).maybePop(),
                                icon: const Icon(
                                  Icons.arrow_back_rounded,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Image.asset(
                                'assets/images/logo.png',
                                width: 36,
                                height: 36,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) =>
                                const Icon(
                                  Icons.architecture_rounded,
                                  size: 32,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Text(
                                'ReArchFlow',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 26),

                        _stagger(
                          0.08,
                          0.5,
                          const Text(
                            'Create your account',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 27,
                              height: 1.2,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 9),

                        _stagger(
                          0.12,
                          0.54,
                          const Text(
                            'Create your ReArchFlow workspace account.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        _stagger(
                          0.18,
                          0.68,
                          GlassCard(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.stretch,
                              children: [
                                const Text(
                                  'PERSONAL DETAILS',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontSize: 10,
                                    letterSpacing: 1.4,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                                const SizedBox(height: 17),

                                Row(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: _field(
                                        controller: firstName,
                                        label: 'First name',
                                        icon: Icons.person_outline_rounded,
                                        validator: _validateName,
                                        textInputAction:
                                        TextInputAction.next,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: _field(
                                        controller: lastName,
                                        label: 'Last name',
                                        icon: Icons.person_outline_rounded,
                                        validator: _validateName,
                                        textInputAction:
                                        TextInputAction.next,
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 15),

                                _field(
                                  controller: email,
                                  label: 'Email address',
                                  icon: Icons.mail_outline_rounded,
                                  validator: _validateEmail,
                                  keyboardType:
                                  TextInputType.emailAddress,
                                  textInputAction:
                                  TextInputAction.next,
                                  autocorrect: false,
                                ),

                                const SizedBox(height: 15),

                                _field(
                                  controller: password,
                                  label: 'Create password',
                                  icon: Icons.lock_outline_rounded,
                                  validator: _validatePassword,
                                  textInputAction:
                                  TextInputAction.next,
                                  obscureText: hidePassword,
                                  autocorrect: false,
                                  suffixIcon: IconButton(
                                    tooltip: hidePassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: loading
                                        ? null
                                        : () {
                                      setState(() {
                                        hidePassword =
                                        !hidePassword;
                                      });
                                    },
                                    icon: Icon(
                                      hidePassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color:
                                      AppColors.textSecondary,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 15),

                                _field(
                                  controller: confirmPassword,
                                  label: 'Confirm password',
                                  icon: Icons.verified_user_outlined,
                                  validator:
                                  _validateConfirmPassword,
                                  textInputAction:
                                  TextInputAction.done,
                                  obscureText: hideConfirmPassword,
                                  autocorrect: false,
                                  suffixIcon: IconButton(
                                    tooltip: hideConfirmPassword
                                        ? 'Show password'
                                        : 'Hide password',
                                    onPressed: loading
                                        ? null
                                        : () {
                                      setState(() {
                                        hideConfirmPassword =
                                        !hideConfirmPassword;
                                      });
                                    },
                                    icon: Icon(
                                      hideConfirmPassword
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      color:
                                      AppColors.textSecondary,
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 12),

                                const Text(
                                  'Use at least 6 characters for your password.',
                                  style: TextStyle(
                                    color: AppColors.textHint,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        _stagger(
                          0.25,
                          0.78,
                          Container(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: AppColors.card,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: AppColors.glassBorder,
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.info_outline_rounded,
                                  color: AppColors.primary,
                                  size: 20,
                                ),
                                SizedBox(width: 11),
                                Expanded(
                                  child: Text(
                                    'This registration is for Workspace accounts. '
                                        'Architects and interior designers should use '
                                        'the separate Professional Account option.',
                                    style: TextStyle(
                                      color:
                                      AppColors.textSecondary,
                                      fontSize: 12,
                                      height: 1.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 22),

                        _stagger(
                          0.35,
                          0.85,
                          SizedBox(
                            height: 52,
                            child: ElevatedButton(
                              onPressed: loading ? null : register,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor:
                                const Color(0xFF17130C),
                                disabledBackgroundColor:
                                AppColors.primary.withOpacity(0.5),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius:
                                  BorderRadius.circular(14),
                                ),
                              ),
                              child: loading
                                  ? const SizedBox(
                                width: 21,
                                height: 21,
                                child:
                                CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Color(0xFF17130C),
                                ),
                              )
                                  : const Row(
                                mainAxisAlignment:
                                MainAxisAlignment.center,
                                children: [
                                  Text(
                                    'Create Workspace Account',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight:
                                      FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 9),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 19,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        _stagger(
                          0.45,
                          0.95,
                          Row(
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              const Text(
                                'Already have an account? ',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                              TextButton(
                                onPressed: loading
                                    ? null
                                    : () =>
                                    Navigator.of(context).maybePop(),
                                child: const Text(
                                  'Log in',
                                  style: TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 12,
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
              );
            },
          ),
        ),
      ),
    );
  }
}
