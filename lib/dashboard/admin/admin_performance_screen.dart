import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';

class AdminPerformanceScreen extends StatelessWidget {
  const AdminPerformanceScreen({super.key});

  String _status(dynamic value) {
    return (value ?? '').toString().trim().toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Text(
          'Team Performance',
          style: TextStyle(
            color: AppColors.primary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
        future: FirebaseFirestore.instance
            .collectionGroup('tasks')
            .get(),
        builder: (context, snapshot) {
          // IMPORTANT: Error ko spinner mein chhupane ke bajaye show karo.
          if (snapshot.hasError) {
            return _message(
              icon: Icons.cloud_off_rounded,
              title: 'Team performance load nahi hui',
              detail: snapshot.error.toString(),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          if (!snapshot.hasData) {
            return _message(
              icon: Icons.info_outline_rounded,
              title: 'Task data available nahi hai',
              detail: 'Firestore se task records receive nahi hue.',
            );
          }

          final tasks = snapshot.data!.docs;
          final Map<String, int> performance = {};

          for (final task in tasks) {
            // Sirf projects/{projectId}/tasks/{taskId} count karo.
            final path = task.reference.path.split('/');

            if (path.length != 4 ||
                path[0] != 'projects' ||
                path[2] != 'tasks') {
              continue;
            }

            final data = task.data();
            final status = _status(data['status']);

            if (status != 'completed') continue;

            final assignedTo = data['assignedTo'];

            if (assignedTo is! String ||
                assignedTo.trim().isEmpty) {
              continue;
            }

            final userId = assignedTo.trim();
            performance[userId] =
                (performance[userId] ?? 0) + 1;
          }

          final sorted = performance.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          if (sorted.isEmpty) {
            return _message(
              icon: Icons.leaderboard_outlined,
              title: 'No performance data',
              detail:
              'Abhi completed tasks mein assignedTo user ID nahi mili.',
            );
          }

          const medalColors = [
            Color(0xFFFFD700),
            Color(0xFFC0C0C0),
            Color(0xFFCD7F32),
          ];

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            itemBuilder: (context, index) {
              final userId = sorted[index].key;
              final score = sorted[index].value;
              final rankColor = index < medalColors.length
                  ? medalColors[index]
                  : AppColors.textHint;

              return FutureBuilder<
                  DocumentSnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(userId)
                    .get(),
                builder: (context, userSnapshot) {
                  if (userSnapshot.hasError) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        child: Text(
                          'User profile load nahi hui: $userId',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }

                  if (userSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.only(bottom: 12),
                      child: LinearProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  final userData = userSnapshot.data?.data();
                  final name = (userData?['fullName'] ??
                      userData?['name'] ??
                      userData?['email'] ??
                      userId)
                      .toString();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: rankColor.withOpacity(0.9),
                            child: Text(
                              '${index + 1}',
                              style: const TextStyle(
                                color: Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '$score tasks',
                            style: const TextStyle(
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  Widget _message({
    required IconData icon,
    required String title,
    required String detail,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 44,
              color: AppColors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SelectableText(
              detail,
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