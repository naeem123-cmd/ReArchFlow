// TEAM PERFORMANCE — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';

class AdminPerformanceScreen extends StatelessWidget {
  const AdminPerformanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Team Performance",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance.collectionGroup('tasks').get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final tasks = snapshot.data!.docs;
          Map<String, int> performance = {};

          for (var task in tasks) {
            final data = task.data() as Map<String, dynamic>;

            if (data['status'] == "Completed") {
              final user = data['assignedTo'];
              if (user == null || user == "") continue;

              performance[user] = (performance[user] ?? 0) + 1;
            }
          }

          final sorted = performance.entries.toList()
            ..sort((a, b) => b.value.compareTo(a.value));

          if (sorted.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.leaderboard_outlined, size: 56, color: Colors.white.withOpacity(0.2)),
                  const SizedBox(height: 12),
                  const Text("No performance data",
                      style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          final medalColors = [
            const Color(0xFFFFD700), // gold
            const Color(0xFFC0C0C0), // silver
            const Color(0xFFCD7F32), // bronze
          ];

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            itemBuilder: (_, index) {
              final userId = sorted[index].key;
              final score = sorted[index].value;
              final rankColor = index < 3 ? medalColors[index] : AppColors.textHint;

              return FutureBuilder<DocumentSnapshot>(
                future: FirebaseFirestore.instance.collection('users').doc(userId).get(),
                builder: (context, userSnap) {
                  if (!userSnap.hasData) return const SizedBox();

                  final userData = userSnap.data!.data() as Map<String, dynamic>? ?? {};
                  final email = userData['email'] ?? "Unknown";

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: rankColor.withOpacity(0.9),
                                child: Text(
                                  "${index + 1}",
                                  style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(email,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)),
                            ],
                          ),
                          Text("$score tasks",
                              style: const TextStyle(color: AppColors.success, fontWeight: FontWeight.bold)),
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
}