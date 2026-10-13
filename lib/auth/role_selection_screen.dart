// ROLE SELECTION — SECURE ADMIN INVITE CODE
// Admin code is verified by Firestore Security Rules.
// The admin code is NOT readable from the client.

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../dashboard/admin/admin_dashboard.dart';
import '../dashboard/team_dashboard.dart';
import '../dashboard/client/client_navigation.dart';
import '../theme/app_colors.dart';
import '../widgets/ambient_glow_background.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen>
    with SingleTickerProviderStateMixin {
  bool loading = false;

  late final AnimationController _entrance;

  @override
  void initState() {
    super.initState();

    _entrance = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _entrance.forward();
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // STAGGERED ENTRANCE ANIMATION
  // ------------------------------------------------------------

  Widget _stagger(
      double start,
      double end,
      Widget child,
      ) {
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
      builder: (context, _) {
        return Opacity(
          opacity: curved.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(
              0,
              20 * (1 - curved.value),
            ),
            child: child,
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------
  // ADMIN ROLE
  // ------------------------------------------------------------
  //
  // IMPORTANT:
  // We DO NOT read config/access from Firestore.
  //
  // Instead:
  //
  // entered adminCode
  //        ↓
  // users/{uid} create request
  //        ↓
  // Firestore Security Rules verify the code
  //        ↓
  // role = admin
  //
  // This prevents normal users from reading the admin code.
  // ------------------------------------------------------------

  Future<void> _handleAdminTap() async {
    final codeController = TextEditingController();

    try {
      final entered = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (context) {
          return AlertDialog(
            backgroundColor: AppColors.scaffoldDeep,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text(
              "Admin Invite Code",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            content: TextField(
              controller: codeController,
              obscureText: true,
              autofocus: true,
              textInputAction: TextInputAction.done,
              style: const TextStyle(
                color: Colors.white,
              ),
              decoration: InputDecoration(
                hintText: "Enter admin code",
                hintStyle: const TextStyle(
                  color: AppColors.textHint,
                ),
                filled: true,
                fillColor: AppColors.glass,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: Colors.white54,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(
                    context,
                    codeController.text.trim(),
                  );
                },
                child: const Text("Continue"),
              ),
            ],
          );
        },
      );

      if (!mounted) return;

      if (entered == null || entered.isEmpty) {
        return;
      }

      await _createAdminUser(entered);
    } finally {
      codeController.dispose();
    }
  }

  // ------------------------------------------------------------
  // CREATE ADMIN USER
  // ------------------------------------------------------------

  Future<void> _createAdminUser(String adminCode) async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "User session not found. Please login again.",
          ),
        ),
      );

      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final userRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid);

      // --------------------------------------------------------
      // IMPORTANT
      //
      // The adminCode is sent only as part of this write request.
      //
      // Firestore Security Rules compare:
      //
      // request.resource.data.adminCode
      //
      // with:
      //
      // config/access.adminCode
      //
      // The config document itself is NOT readable by the app.
      // --------------------------------------------------------

      await userRef.set(
        {
          'email': user.email,
          'role': 'admin',
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),

          // Temporary verification field.
          // It will be removed immediately after successful creation.
          'adminCode': adminCode,
        },
        SetOptions(
          merge: true,
        ),
      );

      debugPrint(
        "ROLE SAVED: admin for ${user.uid}",
      );

      // --------------------------------------------------------
      // REMOVE TEMPORARY ADMIN CODE
      // --------------------------------------------------------

      // Once the document has successfully become an admin
      // document, the admin can update their own profile.
      //
      // Removing this field means the secret does not remain
      // stored inside users/{uid}.
      // --------------------------------------------------------

      await userRef.update(
        {
          'adminCode': FieldValue.delete(),
        },
      );

      if (!mounted) return;

      // --------------------------------------------------------
      // OPEN ADMIN DASHBOARD
      // --------------------------------------------------------

      final rootNav = Navigator.of(
        context,
        rootNavigator: true,
      );

      rootNav.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => const AdminDashboard(),
        ),
            (route) => false,
      );
    } on FirebaseException catch (e) {
      debugPrint(
        "ADMIN FIREBASE ERROR: ${e.code} - ${e.message}",
      );

      if (!mounted) return;

      String message;

      switch (e.code) {
        case 'permission-denied':
          message = "Invalid admin code.";
          break;

        case 'unauthenticated':
          message = "Your session has expired. Please login again.";
          break;

        case 'unavailable':
          message = "Network unavailable. Please try again.";
          break;

        default:
          message = e.message ?? "Unable to create admin account.";
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      debugPrint(
        "ADMIN ROLE ERROR: $e",
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "Something went wrong. Please try again.",
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // TEAM / CLIENT ROLE
  // ------------------------------------------------------------

  Future<void> setUserRole(String role) async {
    if (loading) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "User session not found. Please login again.",
          ),
        ),
      );

      return;
    }

    setState(() {
      loading = true;
    });

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set(
        {
          'email': user.email,
          'role': role,
          'uid': user.uid,
          'createdAt': FieldValue.serverTimestamp(),
        },
        SetOptions(
          merge: true,
        ),
      );

      debugPrint(
        "ROLE SAVED: $role for ${user.uid}",
      );

      if (!mounted) return;

      final rootNav = Navigator.of(
        context,
        rootNavigator: true,
      );

      // --------------------------------------------------------
      // TEAM
      // --------------------------------------------------------

      if (role == 'team') {
        rootNav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const TeamDashboard(),
          ),
              (route) => false,
        );

        return;
      }

      // --------------------------------------------------------
      // CLIENT
      // --------------------------------------------------------

      if (role == 'client') {
        rootNav.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (context) => const ClientNavigation(),
          ),
              (route) => false,
        );

        return;
      }
    } on FirebaseException catch (e) {
      debugPrint(
        "FIREBASE ERROR: ${e.code} - ${e.message}",
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Firebase error:\n${e.code}\n${e.message ?? ''}",
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } catch (e) {
      debugPrint(
        "ROLE ERROR: $e",
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Error: $e",
          ),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // UI
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AmbientGlowBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // ------------------------------------------------
                  // LOGO
                  // ------------------------------------------------

                  _stagger(
                    0.0,
                    0.4,
                    Image.asset(
                      'assets/images/logo.png',
                      width: 60,
                      height: 60,
                      fit: BoxFit.contain,
                      errorBuilder: (
                          context,
                          error,
                          stackTrace,
                          ) {
                        return Icon(
                          Icons.home_work_rounded,
                          size: 60,
                          color: AppColors.primary,
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ------------------------------------------------
                  // TITLE
                  // ------------------------------------------------

                  _stagger(
                    0.1,
                    0.5,
                    const Text(
                      "Choose your role",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  // ------------------------------------------------
                  // SUBTITLE
                  // ------------------------------------------------

                  _stagger(
                    0.15,
                    0.55,
                    const Text(
                      "This determines what you'll see in the app",
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // ------------------------------------------------
                  // ADMIN
                  // ------------------------------------------------

                  _stagger(
                    0.2,
                    0.6,
                    _roleCard(
                      title: "Admin",
                      subtitle: "Requires invite code",
                      icon: Icons.admin_panel_settings_rounded,
                      color: AppColors.primary,
                      onTap: _handleAdminTap,
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ------------------------------------------------
                  // TEAM
                  // ------------------------------------------------

                  _stagger(
                    0.3,
                    0.7,
                    _roleCard(
                      title: "Team",
                      subtitle: "Work on assigned tasks",
                      icon: Icons.groups_rounded,
                      color: AppColors.info,
                      onTap: () => setUserRole('team'),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // ------------------------------------------------
                  // CLIENT
                  // ------------------------------------------------

                  _stagger(
                    0.4,
                    0.8,
                    _roleCard(
                      title: "Client",
                      subtitle: "Track project progress",
                      icon: Icons.person_rounded,
                      color: AppColors.success,
                      onTap: () => setUserRole('client'),
                    ),
                  ),

                  const SizedBox(height: 30),

                  // ------------------------------------------------
                  // LOADING
                  // ------------------------------------------------

                  if (loading)
                    const Column(
                      children: [
                        SizedBox(height: 10),
                        CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                        SizedBox(height: 12),
                        Text(
                          "Setting up your account...",
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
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
    );
  }

  // ------------------------------------------------------------
  // ROLE CARD
  // ------------------------------------------------------------

  Widget _roleCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: loading ? null : onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.glass,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.glassBorder,
            ),
          ),
          child: Row(
            children: [
              // --------------------------------------------------
              // ICON
              // --------------------------------------------------

              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 26,
                ),
              ),

              const SizedBox(width: 16),

              // --------------------------------------------------
              // TEXT
              // --------------------------------------------------

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              // --------------------------------------------------
              // ARROW
              // --------------------------------------------------

              const Icon(
                Icons.arrow_forward_ios,
                color: Colors.white54,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}