// COMPANY FILES — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class CompanyFilesScreen extends StatelessWidget {
  final String projectId;

  const CompanyFilesScreen({super.key, required this.projectId});

  Future<void> openFile(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.primary),
        title: const Text("Project Files",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance.collection("company_projects").doc(projectId).get(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text("Project not found", style: TextStyle(color: AppColors.textSecondary)),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final projectName = data['name'] ?? "Project";
          final link = data['folderLink'] ?? "";

          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(projectName,
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                GlassCard(
                  onTap: () => openFile(link),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.folder_open_rounded, color: AppColors.primary),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Text("Open Project Folder",
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                      const Icon(Icons.open_in_new_rounded, color: Colors.white38, size: 18),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.white.withOpacity(0.4)),
                    const SizedBox(width: 6),
                    const Expanded(
                      child: Text(
                        "All files are stored in OneDrive. Tap above to open the project folder.",
                        style: TextStyle(color: AppColors.textHint, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}