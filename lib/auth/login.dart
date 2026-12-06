import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'register.dart';
import '../utils/animated_route.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';
import '../widgets/glass_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  final email = TextEditingController();
  final password = TextEditingController();

  bool loading = false;
  bool resettingPassword = false;
  bool hidePassword = true;
  bool _pressed = false;

  late final AnimationController _entrance;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _pulse.dispose();
    email.dispose();
    password.dispose();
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

  Future<void> login() async {
    if (loading || resettingPassword) return;

    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      if (!mounted) return;

      // Return to the app entry point so Root can react to
      // Firebase authStateChanges and route by the saved role.
      // popUntil(route.isFirst) can leave LoginScreen visible when
      // LoginScreen itself is the first route.
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/root',
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'user-not-found':
          message = 'No account found with this email.';
          break;
        case 'wrong-password':
        case 'invalid-credential':
          message = 'Invalid email or password.';
          break;
        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;
        case 'user-disabled':
          message = 'This account has been disabled.';
          break;
        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;
        case 'network-request-failed':
          message = 'Network error. Check your internet connection.';
          break;
        case 'operation-not-allowed':
          message = 'Email/password login is not enabled in Firebase.';
          break;
        default:
          message = 'Login failed. Please try again.';
      }

      _showMessage(message);
    } catch (_) {
      _showMessage('Unable to log in. Please try again.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> resetPassword() async {
    if (loading || resettingPassword) return;

    FocusScope.of(context).unfocus();

    final emailAddress = email.text.trim();

    if (emailAddress.isEmpty ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
            .hasMatch(emailAddress)) {
      _showMessage('Enter your valid email address first.');
      return;
    }

    setState(() => resettingPassword = true);

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(
        email: emailAddress,
      );

      _showMessage(
        'If the account exists, a password reset email will be sent.',
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'invalid-email') {
        _showMessage('Please enter a valid email address.');
      } else {
        _showMessage(
          'Unable to send reset email. Please try again.',
        );
      }
    } catch (_) {
      _showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) setState(() => resettingPassword = false);
    }
  }

  Widget _stagger(
      double start,
      double end,
      Widget child, {
        double dy = 18,
      }) {
    final curved = CurvedAnimation(
      parent: _entrance,
      curve: Interval(
        start,
        end,
        curve: Curves.easeOutCubic,
      ),
    );

    return AnimatedBuilder(
      animation: curved,
      child: child,
      builder: (context, child) {
        final value = curved.value.clamp(0.0, 1.0);

        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, dy * (1 - value)),
            child: child,
          ),
        );
      },
    );
  }

  Widget _emailField() {
    return TextFormField(
      controller: email,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      enableSuggestions: false,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
      ),
      validator: (value) {
        final input = value?.trim() ?? '';

        if (input.isEmpty) return 'Email is required';

        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
            .hasMatch(input)) {
          return 'Enter a valid email address';
        }

        return null;
      },
      decoration: const InputDecoration(
        prefixIcon: Icon(
          Icons.mail_outline_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        hintText: 'Email address',
      ),
    );
  }

  Widget _passwordField() {
    return TextFormField(
      controller: password,
      obscureText: hidePassword,
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) => login(),
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontSize: 14,
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return 'Password is required';
        }
        return null;
      },
      decoration: InputDecoration(
        prefixIcon: const Icon(
          Icons.lock_outline_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        hintText: 'Password',
        suffixIcon: IconButton(
          tooltip: hidePassword ? 'Show password' : 'Hide password',
          onPressed: () {
            setState(() => hidePassword = !hidePassword);
          },
          icon: Icon(
            hidePassword
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
            color: AppColors.textSecondary,
            size: 20,
          ),
        ),
      ),
    );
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
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: constraints.maxHeight - 56,
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),

                        _stagger(
                          0.0,
                          0.45,
                          Center(
                            child: AnimatedBuilder(
                              animation: _pulse,
                              builder: (context, child) {
                                final glow = 0.07 + (_pulse.value * 0.05);

                                return Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppColors.primary
                                          .withOpacity(0.25),
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppColors.primary
                                            .withOpacity(glow),
                                        blurRadius: 24,
                                        spreadRadius: 1,
                                      ),
                                    ],
                                  ),
                                  child: child,
                                );
                              },
                              child: Image.asset(
                                'assets/images/logo.png',
                                width: 66,
                                height: 66,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) {
                                  return const Icon(
                                    Icons.architecture_rounded,
                                    size: 66,
                                    color: AppColors.primary,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 26),

                        _stagger(
                          0.08,
                          0.48,
                          const Text(
                            'Welcome back',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 29,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),

                        const SizedBox(height: 8),

                        _stagger(
                          0.12,
                          0.52,
                          const Text(
                            'Your projects, your team, all in one place.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 32),

                        _stagger(
                          0.18,
                          0.62,
                          const Text(
                            'EMAIL ADDRESS',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ),

                        const SizedBox(height: 9),

                        _stagger(
                          0.2,
                          0.65,
                          _emailField(),
                        ),

                        const SizedBox(height: 19),

                        _stagger(
                          0.25,
                          0.69,
                          const Text(
                            'PASSWORD',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ),

                        const SizedBox(height: 9),

                        _stagger(
                          0.28,
                          0.72,
                          _passwordField(),
                        ),

                        _stagger(
                          0.32,
                          0.76,
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton(
                              onPressed: loading || resettingPassword
                                  ? null
                                  : resetPassword,
                              child: resettingPassword
                                  ? const SizedBox(
                                height: 16,
                                width: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: AppColors.primary,
                                ),
                              )
                                  : const Text(
                                'Forgot password?',
                                style: TextStyle(
                                  color: AppColors.primary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 10),

                        _stagger(
                          0.38,
                          0.84,
                          GestureDetector(
                            onTapDown: (_) {
                              if (!loading) {
                                setState(() => _pressed = true);
                              }
                            },
                            onTapUp: (_) {
                              setState(() => _pressed = false);
                            },
                            onTapCancel: () {
                              setState(() => _pressed = false);
                            },
                            child: AnimatedScale(
                              scale: _pressed ? 0.985 : 1,
                              duration: const Duration(milliseconds: 120),
                              child: SizedBox(
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: loading ? null : login,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    disabledBackgroundColor:
                                    AppColors.primary.withOpacity(0.55),
                                    foregroundColor:
                                    const Color(0xFF17130C),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  child: loading
                                      ? const SizedBox(
                                    height: 21,
                                    width: 21,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Color(0xFF17130C),
                                    ),
                                  )
                                      : const Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        'Log In',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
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
                          ),
                        ),

                        const SizedBox(height: 26),

                        _stagger(
                          0.48,
                          0.94,
                          Row(
                            children: [
                              Expanded(
                                child: Divider(
                                  color: AppColors.glassBorder
                                      .withOpacity(0.8),
                                ),
                              ),
                              const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 12),
                                child: Text(
                                  'NEW TO REARCHFLOW?',
                                  style: TextStyle(
                                    color: AppColors.textHint,
                                    fontSize: 10,
                                    letterSpacing: 0.8,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Divider(
                                  color: AppColors.glassBorder
                                      .withOpacity(0.8),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        _stagger(
                          0.55,
                          1.0,
                          OutlinedButton(
                            onPressed: loading || resettingPassword
                                ? null
                                : () {
                              Navigator.of(context).push(
                                SlideFadeRoute(
                                  page: const RegisterScreen(),
                                ),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(
                                double.infinity,
                                50,
                              ),
                              side: const BorderSide(
                                color: AppColors.glassBorder,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Create an account',
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        const Text(
                          'REARCHFLOW  •  DESIGNED FOR BETTER WORKFLOWS',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: AppColors.textHint,
                            fontSize: 9,
                            letterSpacing: 0.6,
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

