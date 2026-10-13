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
    final user = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: AmbientGlowBackground(
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
          builder: (context, userSnap) {
            if (!userSnap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }

            final userData = userSnap.data!.data() as Map<String, dynamic>? ?? {};
            final name = userData['fullName'] ?? user.email!.split('@')[0];

            return Column(
              children: [
                AppHeader(
                  title: "Hi, $name 👋",
                  subtitle: "Client Dashboard",
                  leadingAvatar: CircleAvatar(
                    backgroundColor: Colors.black26,
                    child: Text(
                      name.isNotEmpty ? name[0].toUpperCase() : "U",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection("projects")
                        .where("clientId", isEqualTo: user.uid)
                        .limit(1)
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      if (snapshot.data!.docs.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.business_center_outlined, size: 56, color: Colors.white.withOpacity(0.2)),
                              const SizedBox(height: 12),
                              const Text("No project assigned", style: TextStyle(color: AppColors.textSecondary)),
                            ],
                          ),
                        );
                      }

                      final projectDoc = snapshot.data!.docs.first;
                      final project = projectDoc.data() as Map<String, dynamic>;

                      final projectId = projectDoc.id;
                      final name = project["name"] ?? "Project";
                      final status = project["status"] ?? "Pending";
                      final progress = project["progress"] ?? 0;

                      return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _actionCard("AI Plan", Icons.auto_awesome_rounded, AppColors.primary, () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const VastuInputScreen()));
                                }),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _actionCard("3D View", Icons.view_in_ar_rounded, AppColors.info, () {
                                  Navigator.push(context, MaterialPageRoute(builder: (_) => const Real3DScreen()));
                                }),
                              ),
                            ],
                          ),

                          const SizedBox(height: 16),

                          GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 6),
                                Text("Stage: $status", style: const TextStyle(color: AppColors.primary)),
                                const SizedBox(height: 14),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: (progress is num ? progress : 0) / 100,
                                    minHeight: 8,
                                    backgroundColor: Colors.white12,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text("$progress% Completed", style: const TextStyle(color: AppColors.textSecondary)),
                              ],
                            ),
                          ),

                          const SizedBox(height: 16),

                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection("projects").doc(projectId).collection("tasks").snapshots(),
                            builder: (context, taskSnapshot) {
                              if (!taskSnapshot.hasData) return const SizedBox();

                              final tasks = taskSnapshot.data!.docs;
                              int pending = 0;
                              int completed = 0;

                              for (var t in tasks) {
                                final d = t.data() as Map<String, dynamic>;
                                if (d["status"] == "Completed") {
                                  completed++;
                                } else {
                                  pending++;
                                }
                              }

                              return Row(
                                children: [
                                  _taskCard("Pending", pending, AppColors.primary),
                                  const SizedBox(width: 10),
                                  _taskCard("Done", completed, AppColors.success),
                                ],
                              );
                            },
                          ),

                          const SizedBox(height: 24),

                          const Text("Tasks", style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),

                          const SizedBox(height: 10),

                          StreamBuilder<QuerySnapshot>(
                            stream: FirebaseFirestore.instance.collection("projects").doc(projectId).collection("tasks").limit(5).snapshots(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                                return const Text("No tasks", style: TextStyle(color: AppColors.textSecondary));
                              }

                              return Column(
                                children: snapshot.data!.docs.map((task) {
                                  final d = task.data() as Map<String, dynamic>;
                                  final status = d['status'] ?? '';
                                  final done = status == "Completed";

                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: GlassCard(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(shape: BoxShape.circle, color: done ? AppColors.success : AppColors.primary),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(child: Text(d['title'] ?? '', style: const TextStyle(color: Colors.white))),
                                          Text(status, style: TextStyle(color: done ? AppColors.success : AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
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

  Widget _actionCard(String text, IconData icon, Color color, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [color.withOpacity(0.85), color]),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [BoxShadow(color: color.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 6))],
          ),
          child: Column(
            children: [
              Icon(icon, color: Colors.white),
              const SizedBox(height: 8),
              Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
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
            Text(count.toString(), style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(title, style: const TextStyle(color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}