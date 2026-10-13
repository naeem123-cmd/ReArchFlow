// REGISTER SCREEN — premium glow/glass aesthetic, matches login

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'role_selection_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';
import '../widgets/glass_card.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() =>
      _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen>
    with TickerProviderStateMixin {
  final firstName = TextEditingController();
  final lastName = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool loading = false;
  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool _pressed = false;

  late final AnimationController _entrance;
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration:
      const Duration(milliseconds: 1600),
    );

    _entrance.forward();

    _pulse = AnimationController(
      vsync: this,
      duration:
      const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entrance.dispose();
    _pulse.dispose();

    firstName.dispose();
    lastName.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();

    super.dispose();
  }

  Future<void> register() async {
    if (firstName.text.trim().isEmpty ||
        lastName.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Enter full name"),
        ),
      );
      return;
    }

    if (email.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Enter email"),
        ),
      );
      return;
    }

    if (password.text.trim() !=
        confirmPassword.text.trim()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Passwords do not match"),
        ),
      );
      return;
    }

    if (password.text.trim().length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Password must be at least 6 characters",
          ),
        ),
      );
      return;
    }

    setState(() => loading = true);

    try {
      // =====================================================
      // STEP 1 — CREATE FIREBASE AUTH USER
      // =====================================================

      final UserCredential userCred =
      await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );

      final user = userCred.user;

      if (user == null) {
        throw Exception(
          "User account could not be created.",
        );
      }

      debugPrint(
        "REGISTER: Auth user created ${user.uid}",
      );

      // =====================================================
      // STEP 2 — CREATE FIRESTORE USER PROFILE
      // =====================================================

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({
        'firstName': firstName.text.trim(),
        'lastName': lastName.text.trim(),
        'fullName':
        "${firstName.text.trim()} "
            "${lastName.text.trim()}",
        'email': email.text.trim(),
        'uid': user.uid,

        // User has not selected a role yet.
        'role': null,
      });

      debugPrint(
        "REGISTER: Firestore profile created "
            "${user.uid}",
      );

      // =====================================================
      // STEP 3 — OPEN ROLE SELECTION
      // =====================================================

      if (!mounted) return;

      setState(() => loading = false);

      Navigator.of(
        context,
        rootNavigator: true,
      ).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) =>
          const RoleSelectionScreen(),
        ),
            (route) => false,
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        "REGISTER AUTH ERROR: "
            "${e.code} - ${e.message}",
      );

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message =
          "This email is already registered. "
              "Try logging in instead.";
          break;

        case 'invalid-email':
          message =
          "That email address looks invalid.";
          break;

        case 'weak-password':
          message =
          "Password is too weak.";
          break;

        case 'operation-not-allowed':
          message =
          "Email/password login is not enabled.";
          break;

        default:
          message =
          "Registration failed: "
              "${e.message ?? e.code}";
      }

      if (mounted) {
        setState(() => loading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
          ),
        );
      }
    } on FirebaseException catch (e) {
      debugPrint(
        "REGISTER FIRESTORE ERROR: "
            "${e.code} - ${e.message}",
      );

      if (mounted) {
        setState(() => loading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Firebase error:\n"
                  "${e.code}\n"
                  "${e.message ?? ''}",
            ),
            duration:
            const Duration(seconds: 7),
          ),
        );
      }
    } catch (e) {
      debugPrint(
        "REGISTER ERROR: $e",
      );

      if (mounted) {
        setState(() => loading = false);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "Registration failed: $e",
            ),
          ),
        );
      }
    }
  }

  Widget _stagger(
      double start,
      double end,
      Widget child, {
        double dy = 26,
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
      builder: (context, _) => Opacity(
        opacity:
        curved.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(
            0,
            dy * (1 - curved.value),
          ),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientGlowBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding:
            const EdgeInsets.fromLTRB(
              24,
              12,
              24,
              24,
            ),
            child: Column(
              crossAxisAlignment:
              CrossAxisAlignment.start,
              children: [
                _stagger(
                  0.0,
                  0.3,
                  Row(
                    children: [
                      IconButton(
                        onPressed: () =>
                            Navigator.pop(context),
                        icon: const Icon(
                          Icons
                              .arrow_back_ios_new_rounded,
                          color: Colors.white70,
                          size: 18,
                        ),
                      ),
                      const Spacer(),
                      Image.asset(
                        'assets/images/logo.png',
                        width: 32,
                        height: 32,
                        fit: BoxFit.contain,
                        errorBuilder: (
                            context,
                            error,
                            stackTrace,
                            ) =>
                            Icon(
                              Icons
                                  .home_work_rounded,
                              size: 32,
                              color:
                              AppColors.primary,
                            ),
                      ),
                      const SizedBox(
                        width: 8,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 8),

                _stagger(
                  0.05,
                  0.4,
                  const Text(
                    "Create account",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight:
                      FontWeight.w800,
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                _stagger(
                  0.1,
                  0.45,
                  const Text(
                    "Set up your RearchFlow profile to get started.",
                    style: TextStyle(
                      color:
                      AppColors.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                Row(
                  children: [
                    Expanded(
                      child: _stagger(
                        0.2,
                        0.55,
                        GlassCard(
                          radius: 18,
                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: TextField(
                            controller:
                            firstName,
                            style:
                            const TextStyle(
                              color: Colors.white,
                            ),
                            decoration:
                            const InputDecoration(
                              hintText:
                              "First name",
                              hintStyle:
                              TextStyle(
                                color: AppColors
                                    .textHint,
                              ),
                              border:
                              InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(
                      width: 12,
                    ),

                    Expanded(
                      child: _stagger(
                        0.25,
                        0.6,
                        GlassCard(
                          radius: 18,
                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: TextField(
                            controller:
                            lastName,
                            style:
                            const TextStyle(
                              color: Colors.white,
                            ),
                            decoration:
                            const InputDecoration(
                              hintText:
                              "Last name",
                              hintStyle:
                              TextStyle(
                                color: AppColors
                                    .textHint,
                              ),
                              border:
                              InputBorder.none,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(
                  height: 14,
                ),

                _stagger(
                  0.3,
                  0.65,
                  GlassCard(
                    radius: 18,
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: TextField(
                      controller: email,
                      style:
                      const TextStyle(
                        color: Colors.white,
                      ),
                      decoration:
                      const InputDecoration(
                        icon: Icon(
                          Icons
                              .mail_outline_rounded,
                          color:
                          Colors.white54,
                          size: 20,
                        ),
                        hintText: "Email",
                        hintStyle:
                        TextStyle(
                          color: AppColors
                              .textHint,
                        ),
                        border:
                        InputBorder.none,
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                _stagger(
                  0.35,
                  0.7,
                  GlassCard(
                    radius: 18,
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: TextField(
                      controller: password,
                      obscureText:
                      hidePassword,
                      style:
                      const TextStyle(
                        color: Colors.white,
                      ),
                      decoration:
                      InputDecoration(
                        icon: const Icon(
                          Icons
                              .lock_outline_rounded,
                          color:
                          Colors.white54,
                          size: 20,
                        ),
                        hintText:
                        "Password",
                        hintStyle:
                        const TextStyle(
                          color: AppColors
                              .textHint,
                        ),
                        border:
                        InputBorder.none,
                        suffixIcon:
                        GestureDetector(
                          onTap: () =>
                              setState(
                                    () =>
                                hidePassword =
                                !hidePassword,
                              ),
                          child: Icon(
                            hidePassword
                                ? Icons
                                .visibility_off_outlined
                                : Icons
                                .visibility_outlined,
                            color:
                            Colors.white38,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 14,
                ),

                _stagger(
                  0.4,
                  0.75,
                  GlassCard(
                    radius: 18,
                    padding:
                    const EdgeInsets
                        .symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: TextField(
                      controller:
                      confirmPassword,
                      obscureText:
                      hideConfirmPassword,
                      style:
                      const TextStyle(
                        color: Colors.white,
                      ),
                      decoration:
                      InputDecoration(
                        icon: const Icon(
                          Icons
                              .lock_outline_rounded,
                          color:
                          Colors.white54,
                          size: 20,
                        ),
                        hintText:
                        "Confirm password",
                        hintStyle:
                        const TextStyle(
                          color: AppColors
                              .textHint,
                        ),
                        border:
                        InputBorder.none,
                        suffixIcon:
                        GestureDetector(
                          onTap: () =>
                              setState(
                                    () =>
                                hideConfirmPassword =
                                !hideConfirmPassword,
                              ),
                          child: Icon(
                            hideConfirmPassword
                                ? Icons
                                .visibility_off_outlined
                                : Icons
                                .visibility_outlined,
                            color:
                            Colors.white38,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 30,
                ),

                _stagger(
                  0.5,
                  0.9,
                  AnimatedBuilder(
                    animation: _pulse,
                    builder:
                        (context, child) {
                      final glow =
                          0.28 +
                              (_pulse.value *
                                  0.22);

                      return Container(
                        decoration:
                        BoxDecoration(
                          borderRadius:
                          BorderRadius
                              .circular(29),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors
                                  .primary
                                  .withOpacity(
                                glow,
                              ),
                              blurRadius: 24,
                              spreadRadius: 1,
                            ),
                          ],
                        ),
                        child: child,
                      );
                    },
                    child: GestureDetector(
                      onTapDown: (_) =>
                          setState(
                                () =>
                            _pressed = true,
                          ),
                      onTapUp: (_) =>
                          setState(
                                () =>
                            _pressed = false,
                          ),
                      onTapCancel: () =>
                          setState(
                                () =>
                            _pressed = false,
                          ),
                      child: AnimatedScale(
                        scale: _pressed
                            ? 0.95
                            : 1.0,
                        duration:
                        const Duration(
                          milliseconds: 120,
                        ),
                        child: SizedBox(
                          width:
                          double.infinity,
                          height: 58,
                          child:
                          ElevatedButton(
                            style:
                            ElevatedButton
                                .styleFrom(
                              backgroundColor:
                              AppColors
                                  .primary,
                              shape:
                              RoundedRectangleBorder(
                                borderRadius:
                                BorderRadius
                                    .circular(
                                    29),
                              ),
                              elevation: 0,
                            ),
                            onPressed:
                            loading
                                ? null
                                : register,
                            child: loading
                                ? const SizedBox(
                              height: 22,
                              width: 22,
                              child:
                              CircularProgressIndicator(
                                color:
                                Colors
                                    .black,
                                strokeWidth:
                                2.4,
                              ),
                            )
                                : Row(
                              mainAxisAlignment:
                              MainAxisAlignment
                                  .center,
                              children: const [
                                Text(
                                  "Create Account",
                                  style:
                                  TextStyle(
                                    color:
                                    Colors
                                        .black,
                                    fontWeight:
                                    FontWeight
                                        .w700,
                                    fontSize:
                                    16,
                                  ),
                                ),
                                SizedBox(
                                  width: 8,
                                ),
                                Icon(
                                  Icons
                                      .arrow_forward_rounded,
                                  color:
                                  Colors
                                      .black,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                _stagger(
                  0.6,
                  1.0,
                  Center(
                    child: TextButton(
                      onPressed: () =>
                          Navigator.pop(
                            context,
                          ),
                      child: const Text(
                        "Already have an account? Log in",
                        style: TextStyle(
                          color: AppColors
                              .textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}