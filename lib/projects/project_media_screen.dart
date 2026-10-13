// PROJECT MEDIA — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'media_viewer_screen.dart';

import '../theme/app_colors.dart';

class ProjectMediaScreen extends StatelessWidget {
  final String projectId;

  const ProjectMediaScreen({super.key, required this.projectId});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: AppColors.scaffold,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          title: const Text("Project Media",
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: Colors.white,
            unselectedLabelColor: AppColors.textHint,
            tabs: const [
              Tab(text: "Images"),
              Tab(text: "Files"),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            /// ================= IMAGES =================
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('projects')
                  .doc(projectId)
                  .collection('messages')
                  .where('type', isEqualTo: 'image')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }

                final images = snapshot.data!.docs;

                if (images.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.image_not_supported_outlined,
                            size: 56, color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 12),
                        const Text("No images yet", style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                  ),
                  itemCount: images.length,
                  itemBuilder: (_, index) {
                    final data = images[index].data() as Map<String, dynamic>;

                    return GestureDetector(
                      onTap: () {
                        final allImages = snapshot.data!.docs
                            .map((doc) => (doc.data() as Map<String, dynamic>)['fileUrl'] as String)
                            .toList();

                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MediaViewerScreen(images: allImages, initialIndex: index),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.glassBorder),
                          ),
                          child: Image.network(
                            data['fileUrl'],
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, progress) {
                              if (progress == null) return child;
                              return const Center(
                                  child: CircularProgressIndicator(color: AppColors.primary, strokeWidth: 2));
                            },
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),

            /// ================= FILES =================
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('projects')
                  .doc(projectId)
                  .collection('messages')
                  .where('type', isEqualTo: 'file')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }

                final files = snapshot.data!.docs;

                if (files.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.insert_drive_file_outlined,
                            size: 56, color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 12),
                        const Text("No files yet", style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: files.length,
                  itemBuilder: (_, index) {
                    final data = files[index].data() as Map<String, dynamic>;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.glass,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.glassBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.picture_as_pdf_rounded, color: AppColors.danger),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              data['fileName'] ?? "File",
                              style: const TextStyle(color: Colors.white),
                            ),
                          )
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}