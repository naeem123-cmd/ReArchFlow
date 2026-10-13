import 'package:flutter/material.dart';

import '../../projects/project_chat_screen.dart';
import '../../projects/project_tasks_screen.dart';
import '../../projects/project_media_screen.dart';
import '../../projects/project_activity_screen.dart';
import '../../features/vastu_ai/vastu_input_screen.dart';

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
      backgroundColor: const Color(0xFF0F2027),

      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text(
          projectName,
          style: const TextStyle(
            color: Colors.orange,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              Text(
                "Status: $status",
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 30),

              /// AI VASTU
              _tile(
                icon: Icons.architecture,
                title: "AI Vastu Floor Plan",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const VastuInputScreen(),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              /// CHAT
              _tile(
                icon: Icons.chat,
                title: "Project Chat",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProjectChatScreen(projectId: projectId),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              /// 🔥 FIXED TASKS
              _tile(
                icon: Icons.task,
                title: "Tasks",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ProjectTasksScreen(
                        projectId: projectId,
                        role: "client", // 🔥 FIX
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              /// MEDIA
              _tile(
                icon: Icons.folder,
                title: "Files / Media",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProjectMediaScreen(projectId: projectId),
                    ),
                  );
                },
              ),

              const SizedBox(height: 16),

              /// ACTIVITY
              _tile(
                icon: Icons.timeline,
                title: "Activity Timeline",
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          ProjectActivityScreen(projectId: projectId),
                    ),
                  );
                },
              ),

            ],
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08), // 🔥 updated
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.orange),
            const SizedBox(width: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}