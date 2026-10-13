// ADMIN ANALYTICS — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';

class AdminAnalyticsScreen extends StatelessWidget {
  const AdminAnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Admin Analytics", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<QuerySnapshot>(
        future: FirebaseFirestore.instance.collection('projects').get(),
        builder: (context, projectSnap) {
          if (projectSnap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (projectSnap.hasError) {
            return Center(child: Text("Error: ${projectSnap.error}", style: const TextStyle(color: AppColors.danger)));
          }

          final projects = projectSnap.data?.docs ?? [];
          int totalProjects = projects.length;
          int activeProjects = 0;
          int completedProjects = 0;

          for (var project in projects) {
            final data = project.data() as Map<String, dynamic>?;
            final status = (data?['status'] ?? "").toString().toLowerCase();
            if (status == "completed") {
              completedProjects++;
            } else {
              activeProjects++;
            }
          }

          return FutureBuilder<QuerySnapshot>(
            future: FirebaseFirestore.instance.collectionGroup('tasks').get(),
            builder: (context, taskSnap) {
              if (taskSnap.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              final tasks = taskSnap.data?.docs ?? [];
              int totalTasks = tasks.length;

              int completedTasks = tasks.where((t) {
                final data = t.data() as Map<String, dynamic>?;
                return (data?['status'] ?? "").toString().toLowerCase() == "completed";
              }).length;

              double completionPercent = totalTasks == 0 ? 0 : (completedTasks / totalTasks) * 100;

              return Padding(
                padding: const EdgeInsets.all(16),
                child: GridView.count(
                  crossAxisCount: 2,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.3,
                  children: [
                    _card("Total Projects", totalProjects.toString(), Icons.business_center_outlined, AppColors.info),
                    _card("Active Projects", activeProjects.toString(), Icons.pending_actions_rounded, AppColors.primary),
                    _card("Completed Projects", completedProjects.toString(), Icons.verified_rounded, AppColors.success),
                    _card("Total Tasks", totalTasks.toString(), Icons.checklist_rounded, const Color(0xFFB388FF)),
                    _card("Completed Tasks", completedTasks.toString(), Icons.task_alt_rounded, AppColors.accent),
                    _card("Completion %", "${completionPercent.toStringAsFixed(1)}%", Icons.donut_large_rounded, AppColors.danger),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _card(String title, String value, IconData icon, Color color) {
    return GlassCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 26),
          const SizedBox(height: 10),
          Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 6),
          Text(title, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
        ],
      ),
    );
  }
}