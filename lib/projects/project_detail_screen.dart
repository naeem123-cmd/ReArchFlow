// PROJECT DETAIL — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'project_chat_screen.dart';
import 'project_tasks_screen.dart';
import 'project_media_screen.dart';
import 'project_activity_screen.dart';
import 'project_media_upload_screen.dart';
import 'notes_screen.dart';

import '../ai/ai_assistant_screen.dart';
import '../company/bulk_upload_screen.dart';
import '../company/company_files_screen.dart';

import '../widgets/work_log_widget.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class ProjectDetailScreen extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String status;

  const ProjectDetailScreen({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(projectName,
            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Status: $status", style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),

              const SizedBox(height: 20),

              StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('projects')
                    .doc(projectId)
                    .collection('tasks')
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return const SizedBox();

                  final tasks = snapshot.data!.docs;
                  int total = tasks.length;
                  int completed = tasks.where((t) => t.data()['status'] == "Completed").length;
                  double progress = total == 0 ? 0 : completed / total;

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Progress: ${(progress * 100).toInt()}%",
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: Colors.white12,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  );
                },
              ),

              const SizedBox(height: 24),

              _tile(context, Icons.chat_bubble_outline_rounded, "Project Chat", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ProjectChatScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.task_alt_rounded, "Tasks", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => ProjectTasksScreen(projectId: projectId, role: "team")),
                );
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.note_alt_outlined, "Notes / Discussion", () {
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => NotesScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.work_history_outlined, "Daily Work Log", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      backgroundColor: AppColors.scaffold,
                      appBar: AppBar(
                        backgroundColor: Colors.transparent,
                        title: const Text("Daily Work Log", style: TextStyle(color: AppColors.primary)),
                      ),
                      body: WorkLogWidget(
                        projectId: projectId,
                        userId: "tempUserId",
                        userName: "User",
                        role: "team",
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.folder_outlined, "Files / Media", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ProjectMediaScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.upload_rounded, "Upload Media", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ProjectMediaUploadScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.cloud_upload_outlined, "Bulk Upload Files", () {
                Navigator.push(
                    context, MaterialPageRoute(builder: (_) => const BulkUploadScreen()));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.folder_open_outlined, "View Project Files", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => CompanyFilesScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.timeline_rounded, "Activity Timeline", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ProjectActivityScreen(projectId: projectId)));
              }),

              const SizedBox(height: 12),

              _tile(context, Icons.smart_toy_outlined, "AI Assistant", () {
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => AIAssistantScreen(projectId: projectId)));
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return GlassCard(
      onTap: onTap,
      radius: 16,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: AppColors.primary, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
          ),
          const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.white38),
        ],
      ),
    );
  }
}