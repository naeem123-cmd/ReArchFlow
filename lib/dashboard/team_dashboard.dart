import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../profile/profile_screen.dart';
import '../projects/project_chat_screen.dart';
import '../projects/project_tasks_screen.dart';
import '../projects/project_media_upload_screen.dart';
import '../ai/ai_hub_screen.dart';
import '../widgets/notification_bell.dart';
import '../attendance/attendance_screen.dart';
import '../leave/leave_application_screen.dart';
import '../leave/my_leaves_screen.dart';

import '../theme/app_colors.dart';
import '../utils/animated_route.dart';
import '../widgets/glass_card.dart';
import '../widgets/app_header.dart';
import '../widgets/ambient_glow_background.dart';

class TeamDashboard extends StatelessWidget {
  const TeamDashboard({super.key});

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      SlideFadeRoute(page: screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Text(
            'Please log in again.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    }

    final firestore = FirebaseFirestore.instance;

    debugPrint('TEAM DASHBOARD Firebase project: '
        '${firestore.app.options.projectId}');
    debugPrint('TEAM DASHBOARD logged-in UID: ${user.uid}');

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: firestore.collection('users').doc(user.uid).snapshots(),
            builder: (context, userSnap) {
              if (userSnap.hasError) {
                debugPrint('TEAM PROFILE ERROR: ${userSnap.error}');
                return _messageState(
                  icon: Icons.cloud_off_rounded,
                  title: 'Profile unavailable',
                  message: userSnap.error.toString(),
                );
              }

              if (userSnap.connectionState == ConnectionState.waiting &&
                  !userSnap.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                    strokeWidth: 2.4,
                  ),
                );
              }

              if (!userSnap.hasData || !userSnap.data!.exists) {
                return _messageState(
                  icon: Icons.person_off_rounded,
                  title: 'Profile not found',
                  message:
                  'Please log in again or contact your administrator.',
                );
              }

              final data = userSnap.data!.data() ?? {};

              final username = (
                  data['username'] ??
                      data['fullName'] ??
                      data['firstName'] ??
                      user.displayName ??
                      user.email?.split('@').first ??
                      'User'
              ).toString();

              final firstName = username.trim().isEmpty
                  ? 'User'
                  : username.trim().split(RegExp(r'\s+')).first;

              return Column(
                children: [
                  AppHeader(
                    title: 'Hello, $firstName',
                    subtitle: 'TEAM WORKSPACE',
                    leadingAvatar: CircleAvatar(
                      backgroundColor:
                      AppColors.primary.withValues(alpha: 0.14),
                      child: Text(
                        username.isNotEmpty
                            ? username[0].toUpperCase()
                            : 'U',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    actions: [
                      IconButton(
                        tooltip: 'Profile',
                        icon: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () => _open(
                          context,
                          const ProfileScreen(),
                        ),
                      ),
                      const NotificationBell(),
                    ],
                  ),

                  const SizedBox(height: 16),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassCard(
                      radius: 20,
                      padding: const EdgeInsets.all(17),
                      onTap: () => _open(
                        context,
                        const AttendanceScreen(),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color:
                              AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: AppColors.primary
                                    .withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Icon(
                              Icons.access_time_rounded,
                              color: AppColors.primary,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Attendance',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Check in or check out',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AppColors.textHint,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: _LeaveShortcut(
                            icon: Icons.post_add_rounded,
                            title: 'Apply for Leave',
                            subtitle: 'Submit a request',
                            onTap: () => _open(
                              context,
                              const LeaveApplicationScreen(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _LeaveShortcut(
                            icon: Icons.event_note_rounded,
                            title: 'My Leaves',
                            subtitle: 'Track your requests',
                            onTap: () => _open(
                              context,
                              const MyLeavesScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassCard(
                      radius: 20,
                      padding: const EdgeInsets.all(17),
                      onTap: () => _open(
                        context,
                        const AIHubScreen(),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.glowPurple.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: AppColors.glowPurple.withValues(alpha: 0.28),
                              ),
                            ),
                            child: const Icon(
                              Icons.auto_awesome_rounded,
                              color: AppColors.glowPurple,
                              size: 25,
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ReArch AI Hub',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'AI assistant, design ideas and planning tools',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.arrow_forward_ios_rounded,
                            color: AppColors.textHint,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 23),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Your Projects',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.glass,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.glassBorder,
                            ),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.circle,
                                color: AppColors.success,
                                size: 7,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'LIVE',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.7,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: StreamBuilder<
                        QuerySnapshot<Map<String, dynamic>>>(
                      stream: firestore
                          .collection('projects')
                          .where('teamIds', arrayContains: user.uid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          debugPrint(
                            '========== TEAM PROJECTS DEBUG ==========',
                          );
                          debugPrint(
                            'Firebase project: '
                                '${firestore.app.options.projectId}',
                          );
                          debugPrint(
                            'Firebase app name: ${firestore.app.name}',
                          );
                          debugPrint(
                            'Logged-in UID: '
                                '${FirebaseAuth.instance.currentUser?.uid}',
                          );
                          debugPrint('Query collection: projects');
                          debugPrint('Query field: teamIds');
                          debugPrint('Query operation: list');
                          debugPrint(
                            'Actual Firestore error: ${snapshot.error}',
                          );
                          debugPrint(
                            'Stack trace: ${snapshot.stackTrace}',
                          );
                          debugPrint(
                            '==========================================',
                          );

                          return _messageState(
                            icon: Icons.cloud_off_rounded,
                            title: 'Projects Loading Error',
                            message:
                            'Firebase project: ${firestore.app.options.projectId}\n'
                                'Logged-in account: ${user.email ?? 'Unknown'}\n'
                                'Logged-in UID: ${user.uid}\n\n'
                                'Firestore error: ${snapshot.error}\n\n'
                                'These details are shown here so you do not need '
                                'to search Logcat. Share a screenshot of this '
                                'error screen to identify the exact cause.',
                          );
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2.4,
                            ),
                          );
                        }

                        final projects = snapshot.data?.docs ?? [];

                        if (projects.isEmpty) {
                          return _messageState(
                            icon: Icons.work_outline_rounded,
                            title: 'No assigned projects',
                            message:
                            'No projects were found for your account. '
                                'Ask the administrator to verify the project '
                                'assignment and team member UID.',
                          );
                        }

                        return ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            24,
                          ),
                          itemCount: projects.length,
                          separatorBuilder: (context, index) =>
                          const SizedBox(height: 13),
                          itemBuilder: (context, index) {
                            final project = projects[index];
                            final projectData = project.data();

                            final projectName = (
                                projectData['name'] ??
                                    projectData['projectName'] ??
                                    'Untitled project'
                            ).toString();

                            final status =
                            (projectData['status'] ?? 'Active').toString();

                            return _ProjectCard(
                              projectId: project.id,
                              projectName: projectName,
                              status: status,
                              onTasks: () => _open(
                                context,
                                ProjectTasksScreen(
                                  projectId: project.id,
                                  role: 'team',
                                ),
                              ),
                              onChat: () => _open(
                                context,
                                ProjectChatScreen(
                                  projectId: project.id,
                                ),
                              ),
                              onAI: () => _open(
                                context,
                                AIHubScreen(
                                  projectId: project.id,
                                  projectName: projectName,
                                ),
                              ),
                              onUpload: () => _open(
                                context,
                                ProjectMediaUploadScreen(
                                  projectId: project.id,
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _messageState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.card,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.glassBorder,
                ),
              ),
              child: Icon(
                icon,
                color: AppColors.textHint,
                size: 33,
              ),
            ),
            const SizedBox(height: 17),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String status;
  final VoidCallback onTasks;
  final VoidCallback onChat;
  final VoidCallback onAI;
  final VoidCallback onUpload;

  const _ProjectCard({
    required this.projectId,
    required this.projectName,
    required this.status,
    required this.onTasks,
    required this.onChat,
    required this.onAI,
    required this.onUpload,
  });

  Color get _statusColor {
    final value = status.toLowerCase();

    if (value.contains('complete')) return AppColors.success;
    if (value.contains('progress') || value == 'active') {
      return AppColors.info;
    }
    if (value.contains('hold') || value.contains('delay')) {
      return AppColors.warning;
    }

    return AppColors.textSecondary;
  }

  Widget _action({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: color.withValues(alpha: 0.22),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: color,
                size: 20,
              ),
              const SizedBox(height: 7),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.23),
                  ),
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  color: AppColors.primary,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      projectName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: _statusColor.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _statusColor.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: _statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Divider(
            color: AppColors.divider,
            height: 1,
          ),
          const SizedBox(height: 14),
          const Text(
            'QUICK ACTIONS',
            style: TextStyle(
              color: AppColors.textHint,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: _action(
                  label: 'Tasks',
                  icon: Icons.task_alt_rounded,
                  color: AppColors.primary,
                  onTap: onTasks,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _action(
                  label: 'Chat',
                  icon: Icons.chat_bubble_outline_rounded,
                  color: AppColors.info,
                  onTap: onChat,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _action(
                  label: 'AI Hub',
                  icon: Icons.auto_awesome_rounded,
                  color: const Color(0xFFB8A0E8),
                  onTap: onAI,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _action(
                  label: 'Upload',
                  icon: Icons.upload_file_rounded,
                  color: AppColors.success,
                  onTap: onUpload,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LeaveShortcut extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LeaveShortcut({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      radius: 18,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}