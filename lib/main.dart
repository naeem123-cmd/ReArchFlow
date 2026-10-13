import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

import 'auth/login.dart';
import 'auth/role_selection_screen.dart';

import 'dashboard/admin/admin_dashboard.dart';
import 'dashboard/team_dashboard.dart';
import 'dashboard/client/client_navigation.dart';

import 'projects/project_chat_screen.dart';
import 'projects/project_media_screen.dart';
import 'projects/project_detail_screen.dart';

import 'notifications/notification_screen.dart';

import 'attendance/attendance_screen.dart';
import 'attendance/admin_attendance_screen.dart';
import 'attendance/monthly_report_screen.dart';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:provider/provider.dart';

import 'services/push_notification_service.dart';

import 'package:firebase_messaging/firebase_messaging.dart';


// ============================================================
// FIREBASE BACKGROUND NOTIFICATION HANDLER
// ============================================================

Future<void> _firebaseBackgroundHandler(
    RemoteMessage message,
    ) async {
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  debugPrint(
    "Background Notification: ${message.notification?.title}",
  );
}


// ============================================================
// MAIN
// ============================================================

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ----------------------------------------------------------
  // Firebase
  // ----------------------------------------------------------

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ----------------------------------------------------------
  // Firebase Messaging background handler
  // ----------------------------------------------------------

  FirebaseMessaging.onBackgroundMessage(
    _firebaseBackgroundHandler,
  );

  // ----------------------------------------------------------
  // Launch app
  // ----------------------------------------------------------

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

  // ----------------------------------------------------------
  // Push notification initialization
  // ----------------------------------------------------------

  PushNotificationService().init();
}


// ============================================================
// MY APP
// ============================================================

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeController =
    context.watch<ThemeController>();

    return MaterialApp(
      debugShowCheckedModeBanner: false,

      title: "RearchFlow",

      // --------------------------------------------------------
      // Theme
      // --------------------------------------------------------

      themeAnimationCurve: Curves.easeInOut,

      themeAnimationDuration:
      const Duration(milliseconds: 400),

      themeMode: themeController.themeMode,

      theme: AppTheme.darkTheme,

      darkTheme: AppTheme.darkTheme,

      // --------------------------------------------------------
      // START WITH CUSTOM LAUNCH SCREEN
      // --------------------------------------------------------

      home: const ReArchLaunchScreen(),

      // --------------------------------------------------------
      // ROUTES
      // --------------------------------------------------------

      routes: {
        "/login": (context) => const LoginScreen(),

        "/projectChat": (context) {
          final projectId =
          ModalRoute.of(context)!
              .settings
              .arguments as String;

          return ProjectChatScreen(
            projectId: projectId,
          );
        },

        "/projectMedia": (context) {
          final projectId =
          ModalRoute.of(context)!
              .settings
              .arguments as String;

          return ProjectMediaScreen(
            projectId: projectId,
          );
        },

        "/projectDetail": (context) {
          final args =
          ModalRoute.of(context)!
              .settings
              .arguments
          as Map<String, dynamic>;

          return ProjectDetailScreen(
            projectId: args["projectId"],
            projectName: args["projectName"],
            status: args["status"],
          );
        },

        "/notifications": (context) =>
        const NotificationScreen(),

        "/attendance": (context) =>
        const AttendanceScreen(),

        "/adminAttendance": (context) =>
        const AdminAttendanceScreen(),

        "/monthlyReport": (context) =>
        const MonthlyReportScreen(),
      },
    );
  }
}


// ============================================================
// REARCH FLOW — CUSTOM LAUNCH SCREEN
// ============================================================
//
// This is the screen that gives you the exact cinematic
// branded experience after the native splash.
//
// The image itself contains:
// - RF logo
// - REARCH FLOW
// - RESEARCH. ANALYZE. GROW.
// - SPACES THAT WORK BETTER
// - Villa / pool
// - Loading bar
// - Loading your workspace...
//
// ============================================================

class ReArchLaunchScreen extends StatefulWidget {
  const ReArchLaunchScreen({
    super.key,
  });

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

    // ----------------------------------------------------------
    // Full-screen cinematic launch experience
    // ----------------------------------------------------------

    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.immersiveSticky,
    );

    // ----------------------------------------------------------
    // Give the splash enough time to be seen,
    // then move to the actual application root.
    // ----------------------------------------------------------

    _timer = Timer(
      const Duration(milliseconds: 2200),
      _openApp,
    );
  }

  void _openApp() {
    if (!mounted) return;

    // ----------------------------------------------------------
    // Restore normal system UI before Login / Dashboard.
    // ----------------------------------------------------------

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
          image: AssetImage(
            'assets/images/splash.png',
          ),

          // ----------------------------------------------------
          // Fills the complete phone screen.
          // ----------------------------------------------------

          fit: BoxFit.cover,

          // ----------------------------------------------------
          // Prevent unnecessary filtering overhead.
          // ----------------------------------------------------

          filterQuality: FilterQuality.high,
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
      stream:
      FirebaseAuth.instance.authStateChanges(),

      builder: (
          context,
          authSnapshot,
          ) {

        // ------------------------------------------------------
        // AUTH INITIALIZING
        // ------------------------------------------------------

        if (authSnapshot.connectionState ==
            ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: Color(0xFF050708),
            body: Center(
              child: CircularProgressIndicator(),
            ),
          );
        }

        // ------------------------------------------------------
        // NOT LOGGED IN
        // ------------------------------------------------------

        if (!authSnapshot.hasData) {
          return const LoginScreen();
        }

        final user =
        authSnapshot.data!;

        debugPrint(
          "ROOT: Logged in user = ${user.uid}",
        );

        // ------------------------------------------------------
        // USER PROFILE
        // ------------------------------------------------------

        return StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),

          builder: (
              context,
              userSnapshot,
              ) {

            // --------------------------------------------------
            // PROFILE LOADING
            // --------------------------------------------------

            if (userSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                backgroundColor:
                Color(0xFF050708),
                body: Center(
                  child: CircularProgressIndicator(),
                ),
              );
            }

            // --------------------------------------------------
            // FIRESTORE ERROR
            // --------------------------------------------------

            if (userSnapshot.hasError) {
              debugPrint(
                "ROOT FIRESTORE ERROR: "
                    "${userSnapshot.error}",
              );

              return Scaffold(
                backgroundColor:
                const Color(0xFF050708),

                body: Center(
                  child: Padding(
                    padding:
                    const EdgeInsets.all(24),

                    child: Column(
                      mainAxisAlignment:
                      MainAxisAlignment.center,

                      children: [
                        const Text(
                          "Unable to load your profile.",
                          textAlign:
                          TextAlign.center,

                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight:
                            FontWeight.bold,
                          ),
                        ),

                        const SizedBox(
                          height: 12,
                        ),

                        Text(
                          "${userSnapshot.error}",
                          textAlign:
                          TextAlign.center,

                          style:
                          const TextStyle(
                            color:
                            Colors.white54,
                            fontSize: 12,
                          ),
                        ),

                        const SizedBox(
                          height: 20,
                        ),

                        ElevatedButton(
                          onPressed: () async {
                            await FirebaseAuth
                                .instance
                                .signOut();
                          },
                          child:
                          const Text(
                            "Log out",
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            // --------------------------------------------------
            // PROFILE DOES NOT EXIST
            // --------------------------------------------------

            if (!userSnapshot.hasData ||
                !userSnapshot.data!.exists) {
              debugPrint(
                "ROOT: User profile does not exist.",
              );

              return const RoleSelectionScreen();
            }

            // --------------------------------------------------
            // USER DATA
            // --------------------------------------------------

            final data =
                userSnapshot.data!.data() ?? {};

            final role =
            data['role'];

            debugPrint(
              "ROOT: User role = $role",
            );

            // --------------------------------------------------
            // NO ROLE
            // --------------------------------------------------

            if (role == null ||
                role.toString().trim().isEmpty) {
              debugPrint(
                "ROOT: No role selected -> RoleSelection",
              );

              return const RoleSelectionScreen();
            }

            // --------------------------------------------------
            // ADMIN
            // --------------------------------------------------

            if (role == 'admin') {
              debugPrint(
                "ROOT: Opening Admin Dashboard",
              );

              return const AdminDashboard();
            }

            // --------------------------------------------------
            // TEAM
            // --------------------------------------------------

            if (role == 'team') {
              debugPrint(
                "ROOT: Opening Team Dashboard",
              );

              return const TeamDashboard();
            }

            // --------------------------------------------------
            // CLIENT
            // --------------------------------------------------

            if (role == 'client') {
              debugPrint(
                "ROOT: Opening Client Dashboard",
              );

              return const ClientNavigation();
            }

            // --------------------------------------------------
            // UNKNOWN ROLE
            // --------------------------------------------------

            debugPrint(
              "ROOT: Unknown role '$role' "
                  "-> RoleSelection",
            );

            return const RoleSelectionScreen();
          },
        );
      },
    );
  }
}