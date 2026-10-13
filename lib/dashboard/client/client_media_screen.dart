import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';

class ClientMediaScreen extends StatefulWidget {
  const ClientMediaScreen({super.key});

  @override
  State<ClientMediaScreen> createState() => _ClientMediaScreenState();
}

class _ClientMediaScreenState extends State<ClientMediaScreen> {
  late Future<String?> projectIdFuture;

  @override
  void initState() {
    super.initState();
    projectIdFuture = getProjectId();
  }

  Future<String?> getProjectId() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return null;

    final query = await FirebaseFirestore.instance
        .collection('projects')
        .where('clientId', isEqualTo: user.uid)
        .limit(1)
        .get();

    if (query.docs.isEmpty) return null;

    return query.docs.first.id;
  }

  void retryLoading() {
    setState(() {
      projectIdFuture = getProjectId();
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: projectIdFuture,
      builder: (context, projectSnapshot) {
        if (projectSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: AppColors.scaffold,
            body: SafeArea(
              child: Center(
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                ),
              ),
            ),
          );
        }

        if (projectSnapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.scaffold,
            body: SafeArea(
              child: _messageView(
                icon: Icons.cloud_off_rounded,
                message: 'Unable to load project media.',
                action: ElevatedButton.icon(
                  onPressed: retryLoading,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Try Again'),
                ),
              ),
            ),
          );
        }

        final projectId = projectSnapshot.data;

        if (projectId == null) {
          return Scaffold(
            backgroundColor: AppColors.scaffold,
            body: SafeArea(
              child: _messageView(
                icon: Icons.photo_library_outlined,
                message: 'No media available',
                subtitle: 'Media will appear when a project is assigned.',
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.scaffold,
          appBar: AppBar(
            backgroundColor: AppColors.scaffold,
            elevation: 0,
            title: const Text(
              'Project Media',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          body: SafeArea(
            top: false,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('projects')
                  .doc(projectId)
                  .collection('files')
                  .orderBy('uploadedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _messageView(
                    icon: Icons.error_outline_rounded,
                    message: 'Unable to load project files.',
                    action: ElevatedButton.icon(
                      onPressed: retryLoading,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Try Again'),
                    ),
                  );
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  );
                }

                final files = snapshot.data?.docs ?? [];

                if (files.isEmpty) {
                  return _messageView(
                    icon: Icons.image_not_supported_outlined,
                    message: 'No media uploaded yet',
                    subtitle:
                    'Project files will appear here once uploaded.',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: files.length,
                  itemBuilder: (context, index) {
                    final data =
                    files[index].data() as Map<String, dynamic>;

                    final imageUrl = data['fileUrl']?.toString() ?? '';

                    if (imageUrl.isEmpty) {
                      return _mediaErrorCard();
                    }

                    return Material(
                      color: AppColors.glass,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => FullScreenImage(
                                imageUrl: imageUrl,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: AppColors.glassBorder,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.network(
                              imageUrl,
                              fit: BoxFit.cover,
                              width: double.infinity,
                              height: double.infinity,
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                if (loadingProgress == null) {
                                  return child;
                                }

                                return const Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2,
                                  ),
                                );
                              },
                              errorBuilder: (context, error, stackTrace) {
                                return _mediaErrorCard();
                              },
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _messageView({
    required IconData icon,
    required String message,
    String? subtitle,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 56,
              color: Colors.white.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 14),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textHint,
                  fontSize: 12,
                ),
              ),
            ],
            if (action != null) ...[
              const SizedBox(height: 16),
              action,
            ],
          ],
        ),
      ),
    );
  }

  Widget _mediaErrorCard() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.glass,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.glassBorder,
        ),
      ),
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              size: 36,
              color: AppColors.textHint,
            ),
            SizedBox(height: 8),
            Text(
              'Image unavailable',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FullScreenImage extends StatelessWidget {
  final String imageUrl;

  const FullScreenImage({
    super.key,
    required this.imageUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        top: false,
        child: Center(
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 4,
            child: Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Unable to open this image.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white70),
                  ),
                );
              },
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;

                return const CircularProgressIndicator(
                  color: AppColors.primary,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}