
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

import 'auth/login.dart';
import 'auth/role_selection_screen.dart';
import 'auth/professional_auth_screen.dart';

import 'dashboard/admin/admin_dashboard.dart';
import 'dashboard/team_dashboard.dart';
import 'dashboard/client/client_navigation.dart';
import 'dashboard/professional/professional_dashboard_screen.dart';
import 'dashboard/marketplace/marketplace_dashboard_screen.dart';

import 'network/architecture_network_screen.dart';

import 'projects/project_chat_screen.dart';
import 'projects/project_media_screen.dart';
import 'projects/project_detail_screen.dart';

import 'notifications/notification_screen.dart';

import 'attendance/attendance_screen.dart';
import 'attendance/admin_attendance_screen.dart';
import 'attendance/monthly_report_screen.dart';

import 'services/push_notification_service.dart';

// ============================================================
// FIREBASE BACKGROUND NOTIFICATION HANDLER
// ============================================================

@pragma('vm:entry-point')
Future<void> _firebaseBackgroundHandler(
    RemoteMessage message,
    ) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    'Background Notification: ${message.notification?.title}',
  );
}

// ============================================================
// MAIN
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  FirebaseMessaging.onBackgroundMessage(
    _firebaseBackgroundHandler,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => ThemeController(),
        ),
      ],
      child: const MyApp(),
    ),
  );

  PushNotificationService().init();
}

// ============================================================
// MY APP
// ============================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController = context.watch<ThemeController>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'ReArchFlow',
      themeAnimationCurve: Curves.easeInOut,
      themeAnimationDuration: const Duration(milliseconds: 400),
      themeMode: themeController.themeMode,
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      home: const ReArchLaunchScreen(),

      routes: {
        '/root': (context) => const Root(),

        '/login': (context) => const LoginScreen(),

        '/professionalAuth': (context) =>
        const ProfessionalAuthScreen(),

        '/projectChat': (context) {
          final projectId =
          ModalRoute.of(context)!.settings.arguments as String;

          return ProjectChatScreen(
            projectId: projectId,
          );
        },

        '/projectMedia': (context) {
          final projectId =
          ModalRoute.of(context)!.settings.arguments as String;

          return ProjectMediaScreen(
            projectId: projectId,
          );
        },

        '/projectDetail': (context) {
          final args =
          ModalRoute.of(context)!.settings.arguments
          as Map<String, dynamic>;

          return ProjectDetailScreen(
            projectId: args['projectId'],
            projectName: args['projectName'],
            status: args['status'],
          );
        },

        '/notifications': (context) =>
        const NotificationScreen(),

        '/attendance': (context) =>
        const AttendanceScreen(),

        '/adminAttendance': (context) =>
        const AdminAttendanceScreen(),

        '/monthlyReport': (context) =>
        const MonthlyReportScreen(),
      },
    );
  }
}

// ============================================================
// REARCH FLOW — LAUNCH SCREEN
// ============================================================

class ReArchLaunchScreen extends StatefulWidget {
  const ReArchLaunchScreen({super.key});

  @override
  State<ReArchLaunchScreen> createState() =>
      _ReArchLaunchScreenState();
}

class _ReArchLaunchScreenState
    extends State<ReArchLaunchScreen> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    _timer = Timer(
      const Duration(milliseconds: 2200),
      _openApp,
    );
  }

  void _openApp() {
    if (!mounted) return;

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.edgeToEdge,
    );

    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (
            context,
            animation,
            secondaryAnimation,
            ) =>
        const Root(),

        transitionDuration:
        const Duration(milliseconds: 450),

        reverseTransitionDuration:
        const Duration(milliseconds: 250),

        transitionsBuilder: (
            context,
            animation,
            secondaryAnimation,
            child,
            ) {
          return FadeTransition(
            opacity: CurvedAnimation(
              parent: animation,
              curve: Curves.easeOut,
            ),
            child: child,
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF050708),
      body: SizedBox.expand(
        child: Image(
          image: AssetImage('assets/images/splash.png'),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

// ============================================================
// PUBLIC ENTRY SCREEN
// Guest visitors can explore professionals.
// ============================================================

class PublicEntryScreen extends StatelessWidget {
  const PublicEntryScreen({super.key});

  static const Color gold = Color(0xFFD5B878);
  static const Color background = Color(0xFF090B0D);

  void _openProfessionalAuth(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ProfessionalAuthScreen(),
      ),
    );
  }

  void _openWorkspaceLogin(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LoginScreen(),
      ),
    );
  }

  void _openExplore(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ArchitectureNetworkScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        final user = authSnapshot.data;

        if (user != null) {
          return StreamBuilder<
              DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .snapshots(),
            builder: (context, userSnapshot) {
              if (userSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const _LoadingScreen();
              }

              if (userSnapshot.hasError) {
                return _AccountErrorScreen(
                  message: 'Unable to verify your account.',
                  onLogout: () async {
                    await FirebaseAuth.instance.signOut();
                  },
                );
              }

              if (userSnapshot.hasData &&
                  userSnapshot.data!.exists) {
                final data =
                    userSnapshot.data!.data() ?? {};

                final role = data['role'];
                final accountType = data['accountType'];

                if (role == 'professional' &&
                    accountType == 'professional') {
                  return const ProfessionalDashboardScreen();
                }

                if (role == 'marketplace_user' &&
                    accountType == 'marketplace') {
                  return const MarketplaceDashboardScreen();
                }

                if (role == 'admin') {
                  return const AdminDashboard();
                }

                if (role == 'team') {
                  return const TeamDashboard();
                }

                if (role == 'client') {
                  return const ClientNavigation();
                }

                return const RoleSelectionScreen();
              }

              return const RoleSelectionScreen();
            },
          );
        }

        return _buildPublicHome(context);
      },
    );
  }

  Widget _buildPublicHome(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            22,
            28,
            22,
            28,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 650,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),

                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: gold.withValues(alpha: 0.7),
                        ),
                        color: Colors.white.withValues(
                          alpha: 0.04,
                        ),
                      ),
                      child: const Text(
                        'R',
                        style: TextStyle(
                          color: gold,
                          fontSize: 42,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Text(
                    'REARCH FLOW',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 27,
                      letterSpacing: 3.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),

                  const SizedBox(height: 9),

                  const Text(
                    'Find the right professional for your space.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                    ),
                  ),

                  const SizedBox(height: 30),

                  ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.network(
                      'https://images.unsplash.com/photo-1600210492486-724fe5c67fb0?auto=format&fit=crop&w=1200&q=85',
                      height: 240,
                      fit: BoxFit.cover,
                      errorBuilder: (
                          context,
                          error,
                          stackTrace,
                          ) {
                        return Container(
                          height: 240,
                          color: const Color(0xFF202326),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.architecture,
                            color: gold,
                            size: 64,
                          ),
                        );
                      },
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Design. Build. Discover.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: gold,
                      fontSize: 23,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 9),

                  const Text(
                    'Explore architects and interior designers by '
                        'project location, experience and portfolio — '
                        'no account required.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white60,
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),

                  const SizedBox(height: 28),

                  SizedBox(
                    height: 54,
                    child: ElevatedButton.icon(
                      onPressed: () => _openExplore(context),
                      icon: const Icon(Icons.search),
                      label: const Text(
                        'Explore Professionals',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: const Color(0xFF171717),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  SizedBox(
                    height: 54,
                    child: OutlinedButton.icon(
                      onPressed: () =>
                          _openProfessionalAuth(context),
                      icon: const Icon(
                        Icons.person_outline_rounded,
                      ),
                      label: const Text(
                        'Professional Login / Create Account',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: gold,
                        side: BorderSide(
                          color: gold.withValues(alpha: 0.8),
                        ),
                        textStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 13),

                  SizedBox(
                    height: 50,
                    child: TextButton.icon(
                      onPressed: () =>
                          _openWorkspaceLogin(context),
                      icon: const Icon(
                        Icons.business_outlined,
                        size: 19,
                      ),
                      label: const Text(
                        'Workspace Login — Admin / Team / Client',
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white70,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: gold,
                        size: 16,
                      ),
                      SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Public profiles only · Private information stays protected',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          ),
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
}

// ============================================================
// ROOT — AUTH + ROLE ROUTING
// ============================================================

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const _LoadingScreen();
        }

        // Guests enter the public marketplace.
        if (!authSnapshot.hasData) {
          return const PublicEntryScreen();
        }

        final user = authSnapshot.data!;

        debugPrint(
          'ROOT: Logged in user = ${user.uid}',
        );

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, userSnapshot) {
            if (userSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const _LoadingScreen();
            }

            if (userSnapshot.hasError) {
              debugPrint(
                'ROOT FIRESTORE ERROR: ${userSnapshot.error}',
              );

              return _AccountErrorScreen(
                message:
                'Unable to load your profile. Please check your connection and permissions.',
                onLogout: () async {
                  await FirebaseAuth.instance.signOut();
                },
              );
            }

            if (!userSnapshot.hasData ||
                !userSnapshot.data!.exists) {
              debugPrint(
                'ROOT: User profile does not exist.',
              );

              return const RoleSelectionScreen();
            }

            final data =
                userSnapshot.data!.data() ?? {};

            final role = data['role'];
            final accountType = data['accountType'];

            debugPrint('ROOT: User role = $role');

            if (role == 'admin') {
              return const AdminDashboard();
            }

            if (role == 'team') {
              return const TeamDashboard();
            }

            if (role == 'client') {
              return const ClientNavigation();
            }

            if (role == 'professional' &&
                accountType == 'professional') {
              return const ProfessionalDashboardScreen();
            }

            if (role == 'marketplace_user' &&
                accountType == 'marketplace') {
              return const MarketplaceDashboardScreen();
            }

            if (role == null ||
                role.toString().trim().isEmpty) {
              return const RoleSelectionScreen();
            }

            debugPrint(
              "ROOT: Unknown role '$role'",
            );

            return const RoleSelectionScreen();
          },
        );
      },
    );
  }
}

// ============================================================
// COMMON LOADING SCREEN
// ============================================================

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF050708),
      body: Center(
        child: CircularProgressIndicator(
          color: Color(0xFFD5B878),
        ),
      ),
    );
  }
}

// ============================================================
// ACCOUNT ERROR SCREEN
// ============================================================

class _AccountErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback onLogout;

  const _AccountErrorScreen({
    required this.message,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF050708),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: Color(0xFFD5B878),
                size: 48,
              ),

              const SizedBox(height: 18),

              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 22),

              ElevatedButton(
                onPressed: onLogout,
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
