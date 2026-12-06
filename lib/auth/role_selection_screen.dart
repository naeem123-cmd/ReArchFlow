
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../dashboard/admin/admin_dashboard.dart';
import '../dashboard/team_dashboard.dart';
import '../dashboard/client/client_navigation.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';
import '../utils/animated_route.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with SingleTickerProviderStateMixin {
  bool loading = false;
  String? _selectedRole;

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
    super.dispose();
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
      builder: (context, _) => Opacity(
        opacity: animation.value.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(
            0,
            16 * (1 - animation.value),
          ),
          child: child,
        ),
      ),
    );
  }

  void _message(String message) {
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

  // Admin access: verify the account type before showing invite dialog.
  Future<void> _handleAdminTap() async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('Session not found. Please log in again.');
      return;
    }

    try {
      final userSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!mounted) return;

      if (!userSnapshot.exists) {
        _message('User profile not found. Please register again.');
        return;
      }

      final userData =
          userSnapshot.data() ?? <String, dynamic>{};

      final accountType = (userData['accountType'] ?? 'workspace')
          .toString()
          .trim()
          .toLowerCase();

      if (accountType != 'workspace') {
        _message(
          'This account cannot access the workspace role selection.',
        );
        return;
      }
    } on FirebaseException catch (e) {
      debugPrint(
        'ACCOUNT TYPE CHECK ERROR: ${e.code} ${e.message}',
      );

      _message(
        e.code == 'permission-denied'
            ? 'Account verify nahi ho paya. Firestore rules check karein.'
            : 'Account verify nahi ho paya. Dobara try karein.',
      );
      return;
    } catch (e) {
      debugPrint('ACCOUNT TYPE ERROR: $e');
      _message('Something went wrong. Please try again.');
      return;
    }

    final codeController = TextEditingController();

    try {
      final entered = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(
              color: AppColors.glassBorder,
            ),
          ),
          title: const Text(
            'Admin access',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Enter your authorised admin invite code.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: codeController,
                autofocus: true,
                obscureText: true,
                textInputAction: TextInputAction.done,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                ),
                decoration: const InputDecoration(
                  hintText: 'Admin invite code',
                  prefixIcon: Icon(
                    Icons.lock_outline_rounded,
                  ),
                ),
                onSubmitted: (value) {
                  Navigator.of(dialogContext).pop(
                    value.trim(),
                  );
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(
                  codeController.text.trim(),
                );
              },
              child: const Text('Continue'),
            ),
          ],
        ),
      );

      if (!mounted || entered == null || entered.isEmpty) {
        return;
      }

      await _createAdminUser(entered);
    } finally {
      codeController.dispose();
    }
  }

  // Existing Admin invite-code security flow preserved.
  Future<void> _createAdminUser(String adminCode) async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('Session not found. Please log in again.');
      return;
    }

    setState(() {
      loading = true;
      _selectedRole = 'admin';
    });

    try {
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      await userRef.set({
        'email': user.email,
        'role': 'admin',
        'uid': user.uid,
        'createdAt': FieldValue.serverTimestamp(),
        'adminCode': adminCode,
      }, SetOptions(merge: true));

      await userRef.update({
        'adminCode': FieldValue.delete(),
      });

      if (!mounted) return;

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        SlideFadeRoute(
          page: const AdminDashboard(),
        ),
            (route) => false,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'ADMIN FIREBASE ERROR: ${e.code} ${e.message}',
      );

      _message(
        switch (e.code) {
          'permission-denied' =>
          'Invalid admin code or access denied.',
          'unauthenticated' =>
          'Please log in again.',
          'unavailable' =>
          'Network unavailable. Please try again.',
          _ => e.message ?? 'Unable to create admin account.',
        },
      );
    } catch (e) {
      debugPrint('ADMIN ROLE ERROR: $e');
      _message('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          _selectedRole = null;
        });
      }
    }
  }

  // Workspace accounts can select only Team or Client.
  Future<void> setUserRole(String role) async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _message('Session not found. Please log in again.');
      return;
    }

    setState(() {
      loading = true;
      _selectedRole = role;
    });

    try {
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      final existingSnapshot = await userRef.get();

      final existingData =
          existingSnapshot.data() ?? <String, dynamic>{};

      final accountType = (existingData['accountType'] ?? 'workspace')
          .toString()
          .trim()
          .toLowerCase();

      // Only Workspace accounts can use this screen.
      // Professional and Marketplace accounts use separate flows.
      if (accountType != 'workspace') {
        _message(
          'This account is not a Workspace account. Please use the correct login option.',
        );
        return;
      }

      if (role != 'team' && role != 'client') {
        _message('Please select a valid workspace role.');
        return;
      }

      await userRef.set({
        'email': user.email,
        'role': role,
        'uid': user.uid,
        if (!existingSnapshot.exists)
          'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (!mounted) return;

      final Widget destination;

      if (role == 'team') {
        destination = const TeamDashboard();
      } else if (role == 'client') {
        destination = const ClientNavigation();
      } else {
        throw StateError('Unsupported role: $role');
      }

      Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
        SlideFadeRoute(page: destination),
            (route) => false,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'ROLE FIREBASE ERROR: ${e.code} ${e.message}',
      );

      _message(
        e.code == 'permission-denied'
            ? 'Permission denied. Please check your account access.'
            : e.message ?? 'Unable to save your role.',
      );
    } catch (e) {
      debugPrint('ROLE ERROR: $e');
      _message('Unable to open the selected workspace.');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
          _selectedRole = null;
        });
      }
    }
  }

  Widget _roleCard({
    required String title,
    required String eyebrow,
    required String description,
    required IconData icon,
    required VoidCallback onTap,
    bool highlighted = false,
  }) {
    final accent = highlighted
        ? AppColors.primary
        : AppColors.textSecondary;

    return AnimatedScale(
      scale: _selectedRole == title.toLowerCase() ? 0.985 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: highlighted
              ? const Color(0xFF1D1B17)
              : AppColors.card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlighted
                ? AppColors.primary.withOpacity(0.42)
                : AppColors.glassBorder,
            width: highlighted ? 1.0 : 0.7,
          ),
          boxShadow: highlighted
              ? [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.045),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          ]
              : [],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: loading ? null : onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: highlighted
                          ? AppColors.primary.withOpacity(0.12)
                          : AppColors.scaffoldDeep,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: highlighted
                            ? AppColors.primary.withOpacity(0.35)
                            : AppColors.glassBorder,
                      ),
                    ),
                    child: Icon(
                      icon,
                      color: accent,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          eyebrow.toUpperCase(),
                          style: TextStyle(
                            color: highlighted
                                ? AppColors.primary
                                : AppColors.textSecondary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.75,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 15,
                    color: highlighted
                        ? AppColors.primary
                        : AppColors.textHint,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 520,
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(
                      22,
                      24,
                      22,
                      24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _stagger(
                          0.00,
                          0.42,
                          Center(
                            child: Container(
                              width: 70,
                              height: 70,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.card,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: AppColors.glassBorder,
                                ),
                              ),
                              child: Image.asset(
                                'assets/images/logo.png',
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) =>
                                const Icon(
                                  Icons.architecture_rounded,
                                  color: AppColors.primary,
                                  size: 40,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 23),
                        _stagger(
                          0.08,
                          0.5,
                          const Column(
                            children: [
                              Text(
                                'Choose your workspace',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 25,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.8,
                                  height: 1.2,
                                ),
                              ),
                              SizedBox(height: 9),
                              Text(
                                'Select the role assigned to your account.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 27),

                        // Admin
                        _stagger(
                          0.16,
                          0.62,
                          _roleCard(
                            title: 'Admin',
                            eyebrow: 'Manage the business',
                            description:
                            'Projects, team operations and overall progress.',
                            icon: Icons.admin_panel_settings_rounded,
                            highlighted: true,
                            onTap: _handleAdminTap,
                          ),
                        ),

                        const SizedBox(height: 13),

                        // Team
                        _stagger(
                          0.25,
                          0.72,
                          _roleCard(
                            title: 'Team',
                            eyebrow: 'Get work done',
                            description:
                            'Assigned tasks, updates and project activities.',
                            icon: Icons.groups_2_rounded,
                            onTap: () => setUserRole('team'),
                          ),
                        ),

                        const SizedBox(height: 13),

                        // Client
                        _stagger(
                          0.34,
                          0.82,
                          _roleCard(
                            title: 'Client',
                            eyebrow: 'Follow your project',
                            description:
                            'Progress, shared updates and communication.',
                            icon: Icons.person_outline_rounded,
                            onTap: () => setUserRole('client'),
                          ),
                        ),

                        const SizedBox(height: 24),

                        AnimatedSwitcher(
                          duration: const Duration(
                            milliseconds: 220,
                          ),
                          child: loading
                              ? Column(
                            key: const ValueKey('loading'),
                            children: [
                              const SizedBox(
                                width: 23,
                                height: 23,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 11),
                              Text(
                                _selectedRole == 'admin'
                                    ? 'Verifying admin access...'
                                    : 'Setting up your workspace...',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                              : const Row(
                            key: ValueKey('security'),
                            mainAxisAlignment:
                            MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.verified_user_outlined,
                                size: 16,
                                color: AppColors.textHint,
                              ),
                              SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  'Your workspace access depends on your assigned role.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textHint,
                                    fontSize: 10,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
