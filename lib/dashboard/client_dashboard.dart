
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/vastu_ai/vastu_input_screen.dart';
import '../../features/vastu_ai/real_3d_screen.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/app_header.dart';
import '../../widgets/ambient_glow_background.dart';

class ClientDashboardScreen extends StatelessWidget {
  const ClientDashboardScreen({super.key});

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

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: AmbientGlowBackground(
        child: SafeArea(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: firestore.collection('users').doc(user.uid).snapshots(),
            builder: (context, userSnap) {
              if (userSnap.hasError) {
                return _statusMessage(
                  'Profile Loading Error',
                  userSnap.error.toString(),
                  Icons.cloud_off_rounded,
                );
              }

              if (userSnap.connectionState == ConnectionState.waiting &&
                  !userSnap.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                );
              }

              final userData = userSnap.data?.data() ?? {};
              final name = (
                  userData['fullName'] ??
                      userData['username'] ??
                      user.displayName ??
                      user.email?.split('@').first ??
                      'Client'
              ).toString();

              return Column(
                children: [
                  AppHeader(
                    title: 'Hello, $name',
                    subtitle: 'CLIENT DASHBOARD',
                    leadingAvatar: CircleAvatar(
                      backgroundColor:
                      AppColors.primary.withValues(alpha: 0.15),
                      child: Text(
                        name.isNotEmpty ? name[0].toUpperCase() : 'C',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        const Text(
                          'Welcome to your workspace',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 21,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Access your design tools and project updates.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),

                        const SizedBox(height: 20),

                        Row(
                          children: [
                            Expanded(
                              child: _actionCard(
                                'AI Plan',
                                Icons.auto_awesome_rounded,
                                AppColors.primary,
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) =>
                                      const VastuInputScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _actionCard(
                                '3D View',
                                Icons.view_in_ar_rounded,
                                AppColors.info,
                                    () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const Real3DScreen(),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 26),

                        const Text(
                          'My Project',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 12),

                        StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>>(
                          stream: firestore
                              .collection('projects')
                              .where('clientId', isEqualTo: user.uid)
                              .limit(1)
                              .snapshots(),
                          builder: (context, projectSnap) {
                            if (projectSnap.hasError) {
                              debugPrint(
                                'CLIENT PROJECT ERROR: '
                                    '${projectSnap.error}',
                              );

                              return _statusMessage(
                                'Project Loading Error',
                                'Your dashboard is available, but Firestore '
                                    'could not load your project.\n\n'
                                    '${projectSnap.error}',
                                Icons.cloud_off_rounded,
                              );
                            }

                            if (projectSnap.connectionState ==
                                ConnectionState.waiting &&
                                !projectSnap.hasData) {
                              return const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                  ),
                                ),
                              );
                            }

                            final projects = projectSnap.data?.docs ?? [];

                            if (projects.isEmpty) {
                              return _statusMessage(
                                'No project assigned',
                                'Your account is active, but no project '
                                    'was found with your UID in the clientId '
                                    'field. Ask your administrator to verify '
                                    'the project assignment.',
                                Icons.business_center_outlined,
                              );
                            }

                            final projectDoc = projects.first;
                            final project = projectDoc.data();
                            final projectId = projectDoc.id;

                            final projectName =
                            (project['name'] ?? 'Project').toString();
                            final status =
                            (project['status'] ?? 'Pending').toString();

                            final rawProgress = project['progress'];
                            final progress = rawProgress is num
                                ? rawProgress.toDouble().clamp(0.0, 100.0)
                                : 0.0;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                GlassCard(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        projectName,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        'Stage: $status',
                                        style: const TextStyle(
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      ClipRRect(
                                        borderRadius:
                                        BorderRadius.circular(10),
                                        child: LinearProgressIndicator(
                                          value: progress / 100,
                                          minHeight: 8,
                                          backgroundColor: Colors.white12,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Text(
                                        '${progress.toStringAsFixed(0)}% Completed',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(height: 18),

                                const Text(
                                  'Task Summary',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                StreamBuilder<
                                    QuerySnapshot<Map<String, dynamic>>>(
                                  stream: firestore
                                      .collection('projects')
                                      .doc(projectId)
                                      .collection('tasks')
                                      .snapshots(),
                                  builder: (context, taskSnap) {
                                    if (taskSnap.hasError) {
                                      return _statusMessage(
                                        'Tasks unavailable',
                                        taskSnap.error.toString(),
                                        Icons.error_outline_rounded,
                                      );
                                    }

                                    if (!taskSnap.hasData) {
                                      return const Padding(
                                        padding: EdgeInsets.all(12),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: AppColors.primary,
                                          ),
                                        ),
                                      );
                                    }

                                    var pending = 0;
                                    var completed = 0;

                                    for (final task in taskSnap.data!.docs) {
                                      if ((task.data()['status'] ?? '')
                                          .toString()
                                          .toLowerCase() ==
                                          'completed') {
                                        completed++;
                                      } else {
                                        pending++;
                                      }
                                    }

                                    return Row(
                                      children: [
                                        _taskCard(
                                          'Pending',
                                          pending,
                                          AppColors.primary,
                                        ),
                                        const SizedBox(width: 10),
                                        _taskCard(
                                          'Completed',
                                          completed,
                                          AppColors.success,
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 22),

                                const Text(
                                  'Recent Tasks',
                                  style: TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                StreamBuilder<
                                    QuerySnapshot<Map<String, dynamic>>>(
                                  stream: firestore
                                      .collection('projects')
                                      .doc(projectId)
                                      .collection('tasks')
                                      .limit(5)
                                      .snapshots(),
                                  builder: (context, taskSnap) {
                                    if (taskSnap.hasError) {
                                      return _statusMessage(
                                        'Tasks unavailable',
                                        taskSnap.error.toString(),
                                        Icons.error_outline_rounded,
                                      );
                                    }

                                    if (!taskSnap.hasData) {
                                      return const Center(
                                        child: CircularProgressIndicator(
                                          color: AppColors.primary,
                                        ),
                                      );
                                    }

                                    final tasks = taskSnap.data!.docs;

                                    if (tasks.isEmpty) {
                                      return const GlassCard(
                                        child: Text(
                                          'No tasks have been added yet.',
                                          style: TextStyle(
                                            color: AppColors.textSecondary,
                                          ),
                                        ),
                                      );
                                    }

                                    return Column(
                                      children: tasks.map((task) {
                                        final data = task.data();
                                        final taskStatus =
                                        (data['status'] ?? 'Pending')
                                            .toString();
                                        final isDone =
                                            taskStatus.toLowerCase() ==
                                                'completed';

                                        return Padding(
                                          padding: const EdgeInsets.only(
                                            bottom: 9,
                                          ),
                                          child: GlassCard(
                                            padding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 13,
                                            ),
                                            child: Row(
                                              children: [
                                                Icon(
                                                  isDone
                                                      ? Icons.check_circle
                                                      : Icons
                                                      .radio_button_unchecked,
                                                  color: isDone
                                                      ? AppColors.success
                                                      : AppColors.primary,
                                                  size: 20,
                                                ),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    (data['title'] ??
                                                        'Untitled task')
                                                        .toString(),
                                                    style: const TextStyle(
                                                      color: AppColors
                                                          .textPrimary,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 8),
                                                Flexible(
                                                  child: Text(
                                                    taskStatus,
                                                    textAlign: TextAlign.end,
                                                    style: TextStyle(
                                                      color: isDone
                                                          ? AppColors.success
                                                          : AppColors.primary,
                                                      fontSize: 11,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    );
                                  },
                                ),
                              ],
                            );
                          },
                        ),
                      ],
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

  Widget _statusMessage(
      String title,
      String message,
      IconData icon,
      ) {
    return GlassCard(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.primary, size: 34),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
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
    );
  }

  Widget _actionCard(
      String text,
      IconData icon,
      Color color,
      VoidCallback onTap,
      ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [color.withValues(alpha: 0.85), color],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white, size: 26),
              const SizedBox(height: 9),
              Text(
                text,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _taskCard(String title, int count, Color color) {
    return Expanded(
      child: GlassCard(
        child: Column(
          children: [
            Text(
              count.toString(),
              style: TextStyle(
                color: color,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
