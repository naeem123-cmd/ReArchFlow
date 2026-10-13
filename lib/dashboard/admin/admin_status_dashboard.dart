// PROJECT STATUS OVERVIEW — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';

class AdminStatusDashboard extends StatelessWidget {
  const AdminStatusDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Project Status Overview', style: TextStyle(color: AppColors.primary)),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('projects').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (!snapshot.hasData) {
            return const Center(child: Text('No data', style: TextStyle(color: AppColors.textSecondary)));
          }

          final docs = snapshot.data!.docs;

          int total = docs.length;
          int assigned = 0;
          int inProgress = 0;
          int completed = 0;

          for (var d in docs) {
            final data = d.data() as Map<String, dynamic>;
            final status = data['status'];

            if (status == 'assigned') assigned++;
            if (status == 'in_progress') inProgress++;
            if (status == 'completed') completed++;
          }

          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _statusCard('Total Projects', total, AppColors.info),
                _statusCard('Assigned', assigned, AppColors.primary),
                _statusCard('In Progress', inProgress, const Color(0xFFB388FF)),
                _statusCard('Completed', completed, AppColors.success),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _statusCard(String title, int count, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Text(count.toString(), style: TextStyle(color: color, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 14),
            Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}