// PREMIUM CLIENT DASHBOARD — safe layout, existing logic preserved

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../features/vastu_ai/vastu_input_screen.dart';
import '../../features/vastu_ai/real_3d_screen.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/app_header.dart';

class ClientDashboardScreen extends StatelessWidget {
  const ClientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Please log in again.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        bottom: false,
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
          builder: (context, userSnap) {
            if (userSnap.hasError) {
              return const Center(
                child: Text(
                  'Unable to load your profile.',
                  style: TextStyle(color: Colors.white70),
                ),
              );
            }

            if (!userSnap.hasData) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            final userData =
                userSnap.data!.data() as Map<String, dynamic>? ?? {};

            final String name =
            (userData['fullName'] ??
                userData['firstName'] ??
                user.email?.split('@').first ??
                'User')
                .toString();

            return Column(
              children: [
                AppHeader(
                  title: 'Hi, $name 👋',
                  subtitle: 'Client Dashboard',
                  leadingAvatar: CircleAvatar(
                    backgroundColor: Colors.black26,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 8),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('projects')
                        .where('clientId', isEqualTo: user.uid)
                        .limit(1)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Unable to load your project.',
                            style: TextStyle(color: Colors.white70),
                          ),
                        );
                      }

                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }

                      if (snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.business_center_outlined,
                                  size: 56,
                                  color: Colors.white.withOpacity(0.2),
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                  'No project assigned',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      final projectDoc = snapshot.data!.docs.first;
                      final project =
                      projectDoc.data() as Map<String, dynamic>;

                      final projectId = projectDoc.id;
                      final projectName =
                      (project['name'] ?? 'Project').toString();
                      final status =
                      (project['status'] ?? 'Pending').toString();

                      final rawProgress = project['progress'];
                      final double progress = rawProgress is num
                          ? (rawProgress.toDouble() / 100)
                          .clamp(0.0, 1.0)
                          : 0.0;

                      final int progressPercent =
                      (progress * 100).round();

                      return ListView(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          8,
                          16,
                          32,
                        ),
                        children: [
                          // ACTION CARDS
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
                                        builder: (_) =>
                                        const Real3DScreen(),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          // PROJECT CARD
                          GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  projectName,
                                  style: const TextStyle(
                                    color: Colors.white,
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
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    backgroundColor: Colors.white12,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  '$progressPercent% Completed',
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          // TASK COUNTS
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('projects')
                                .doc(projectId)
                                .collection('tasks')
                                .snapshots(),
                            builder: (context, taskSnapshot) {
                              if (taskSnapshot.hasError ||
                                  !taskSnapshot.hasData) {
                                return const SizedBox.shrink();
                              }

                              final tasks = taskSnapshot.data!.docs;
                              int pending = 0;
                              int completed = 0;

                              for (final task in tasks) {
                                final data =
                                task.data() as Map<String, dynamic>;

                                if (data['status'] == 'Completed') {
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
                                  const SizedBox(width: 12),
                                  _taskCard(
                                    'Done',
                                    completed,
                                    AppColors.success,
                                  ),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 24),

                          const Text(
                            'Tasks',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),

                          const SizedBox(height: 12),

                          // RECENT TASKS
                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance
                                .collection('projects')
                                .doc(projectId)
                                .collection('tasks')
                                .limit(5)
                                .snapshots(),
                            builder: (context, taskSnapshot) {
                              if (taskSnapshot.hasError) {
                                return const Text(
                                  'Unable to load tasks.',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                );
                              }

                              if (!taskSnapshot.hasData) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }

                              if (taskSnapshot.data!.docs.isEmpty) {
                                return const Text(
                                  'No tasks',
                                  style: TextStyle(
                                    color: AppColors.textSecondary,
                                  ),
                                );
                              }

                              return Column(
                                children:
                                taskSnapshot.data!.docs.map((task) {
                                  final data = task.data()
                                  as Map<String, dynamic>;

                                  final taskStatus =
                                  (data['status'] ?? '').toString();
                                  final bool done =
                                      taskStatus == 'Completed';

                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      bottom: 8,
                                    ),
                                    child: GlassCard(
                                      padding:
                                      const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 12,
                                      ),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: done
                                                  ? AppColors.success
                                                  : AppColors.primary,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              (data['title'] ?? '')
                                                  .toString(),
                                              style: const TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              taskStatus,
                                              textAlign: TextAlign.end,
                                              style: TextStyle(
                                                color: done
                                                    ? AppColors.success
                                                    : AppColors.primary,
                                                fontSize: 12,
                                                fontWeight:
                                                FontWeight.w600,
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
                ),
              ],
            );
          },
        ),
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
          padding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withOpacity(0.85),
                color,
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: color.withOpacity(0.25),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 26,
              ),
              const SizedBox(height: 8),
              Text(
                text,
                textAlign: TextAlign.center,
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

  Widget _taskCard(
      String title,
      int count,
      Color color,
      ) {
    return Expanded(
      child: GlassCard(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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