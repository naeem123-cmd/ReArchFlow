
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../theme/app_colors.dart';
import '../../utils/animated_route.dart';

class ClientMediaScreen extends StatefulWidget {
  const ClientMediaScreen({super.key});

  @override
  State<ClientMediaScreen> createState() => _ClientMediaScreenState();
}

class _ClientMediaScreenState extends State<ClientMediaScreen> {
  late Future<String?> projectIdFuture;

  String _searchQuery = '';
  String _selectedFilter = 'All';

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);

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

  bool _isImage(String name, String url) {
    final value = '$name $url'.toLowerCase();
    return value.contains('.jpg') ||
        value.contains('.jpeg') ||
        value.contains('.png') ||
        value.contains('.webp') ||
        value.contains('.gif') ||
        value.contains('.heic');
  }

  bool _matches(String name, String url) {
    final query = _searchQuery.trim().toLowerCase();

    final matchesSearch =
        query.isEmpty || name.toLowerCase().contains(query);

    final image = _isImage(name, url);

    final matchesFilter = switch (_selectedFilter) {
      'Images' => image,
      'Documents' => !image,
      _ => true,
    };

    return matchesSearch && matchesFilter;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0B0D0F),
              Color(0xFF101215),
              Color(0xFF0B0D0F),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: FutureBuilder<String?>(
            future: projectIdFuture,
            builder: (context, projectSnapshot) {
              if (projectSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const _MediaLoading();
              }

              if (projectSnapshot.hasError) {
                return _MediaMessage(
                  icon: Icons.cloud_off_rounded,
                  title: 'Media unavailable',
                  message: 'We could not load your project details.',
                  actionLabel: 'Try again',
                  onAction: retryLoading,
                );
              }

              final projectId = projectSnapshot.data;

              if (projectId == null) {
                return Column(
                  children: [
                    const _MediaHeader(),
                    const Expanded(
                      child: _MediaMessage(
                        icon: Icons.photo_library_outlined,
                        title: 'No project linked',
                        message:
                        'Your project drawings, photos and documents will appear here once a project is assigned to your account.',
                      ),
                    ),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MediaHeader(onRefresh: retryLoading),
                  Expanded(
                    child: StreamBuilder<
                        QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('projects')
                          .doc(projectId)
                          .collection('files')
                          .orderBy('uploadedAt', descending: true)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return _MediaMessage(
                            icon: Icons.error_outline_rounded,
                            title: 'Unable to load files',
                            message:
                            'Please check your connection and try again.',
                            actionLabel: 'Refresh project',
                            onAction: retryLoading,
                          );
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const _MediaLoading();
                        }

                        final files = snapshot.data?.docs ?? [];

                        final filteredFiles = files.where((doc) {
                          final data = doc.data();
                          final name = (data['fileName'] ??
                              data['name'] ??
                              'Project file')
                              .toString();
                          final url = (data['fileUrl'] ?? '').toString();

                          return _matches(name, url);
                        }).toList();

                        final imageCount = files.where((doc) {
                          final data = doc.data();
                          final name = (data['fileName'] ??
                              data['name'] ??
                              '')
                              .toString();
                          final url = (data['fileUrl'] ?? '').toString();

                          return _isImage(name, url);
                        }).length;

                        return CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  18,
                                  5,
                                  18,
                                  18,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    _overviewCard(
                                      total: files.length,
                                      images: imageCount,
                                    ),
                                    const SizedBox(height: 24),
                                    const Text(
                                      'Project gallery',
                                      style: TextStyle(
                                        color: _ivory,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    const Text(
                                      'Browse your project files and images',
                                      style: TextStyle(
                                        color: _muted,
                                        fontSize: 11,
                                      ),
                                    ),
                                    const SizedBox(height: 15),
                                    _buildSearch(),
                                    const SizedBox(height: 12),
                                    _buildFilters(),
                                    const SizedBox(height: 15),
                                    Row(
                                      children: [
                                        const Expanded(
                                          child: Text(
                                            'All project files',
                                            style: TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                        Text(
                                          '${filteredFiles.length} items',
                                          style: const TextStyle(
                                            color: _gold,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (files.isEmpty)
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: _MediaMessage(
                                  icon: Icons.collections_outlined,
                                  title: 'Your gallery is empty',
                                  message:
                                  'Drawings, photos and project files will appear here when uploaded.',
                                ),
                              )
                            else if (filteredFiles.isEmpty)
                              const SliverFillRemaining(
                                hasScrollBody: false,
                                child: _MediaMessage(
                                  icon: Icons.search_off_rounded,
                                  title: 'No matching files',
                                  message:
                                  'Try another search or select a different filter.',
                                ),
                              )
                            else
                              SliverPadding(
                                padding:
                                const EdgeInsets.fromLTRB(16, 0, 16, 28),
                                sliver: SliverGrid(
                                  gridDelegate:
                                  const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 13,
                                    mainAxisSpacing: 13,
                                    childAspectRatio: 0.78,
                                  ),
                                  delegate: SliverChildBuilderDelegate(
                                        (context, index) {
                                      final data =
                                      filteredFiles[index].data();

                                      final imageUrl =
                                      (data['fileUrl'] ?? '').toString();

                                      final fileName = (data['fileName'] ??
                                          data['name'] ??
                                          'Project file')
                                          .toString();

                                      final isImage =
                                      _isImage(fileName, imageUrl);

                                      return _MediaTile(
                                        imageUrl: imageUrl,
                                        fileName: fileName,
                                        isImage: isImage,
                                        onTap: imageUrl.isEmpty
                                            ? null
                                            : () {
                                          Navigator.push(
                                            context,
                                            SlideFadeRoute(
                                              page: FullScreenImage(
                                                imageUrl: imageUrl,
                                                title: fileName,
                                              ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                    childCount: filteredFiles.length,
                                  ),
                                ),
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
      ),
    );
  }

  Widget _overviewCard({
    required int total,
    required int images,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF302A20),
            Color(0xFF1C1D1F),
            Color(0xFF17191C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: _gold.withValues(alpha: 0.24),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.folder_special_rounded,
                color: _gold,
                size: 22,
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text(
                  'Your project library',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Your project documents and visual updates, together.',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 19),
          Row(
            children: [
              Expanded(
                child: _overviewMetric(
                  icon: Icons.folder_outlined,
                  label: 'Total files',
                  value: '$total',
                ),
              ),
              Container(
                height: 39,
                width: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              Expanded(
                child: _overviewMetric(
                  icon: Icons.image_outlined,
                  label: 'Images',
                  value: '$images',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Row(
        children: [
          Icon(icon, color: _gold, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      onChanged: (value) {
        setState(() => _searchQuery = value);
      },
      style: const TextStyle(
        color: _ivory,
        fontSize: 13,
      ),
      decoration: InputDecoration(
        hintText: 'Search drawings, photos, documents...',
        hintStyle: const TextStyle(
          color: _muted,
          fontSize: 11,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: _gold,
        ),
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 14),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: AppColors.glassBorder,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(
            color: _gold,
            width: 1.2,
          ),
        ),
      ),
    );
  }

  Widget _buildFilters() {
    const filters = ['All', 'Images', 'Documents'];

    return Row(
      children: filters.map((filter) {
        final selected = _selectedFilter == filter;

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Center(child: Text(filter)),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedFilter = filter);
              },
              selectedColor: _gold,
              backgroundColor: _surface,
              side: BorderSide(
                color: selected ? _gold : AppColors.glassBorder,
              ),
              showCheckmark: false,
              labelStyle: TextStyle(
                color: selected
                    ? const Color(0xFF17130C)
                    : AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _MediaHeader extends StatelessWidget {
  final VoidCallback? onRefresh;

  const _MediaHeader({this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFFDCC38F),
                  Color(0xFFB58D4C),
                ],
              ),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.photo_library_rounded,
              color: Color(0xFF17130C),
              size: 24,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Project Media',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 21,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'DRAWINGS • PHOTOS • DOCUMENTS',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 9,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
          if (onRefresh != null)
            IconButton(
              tooltip: 'Refresh',
              onPressed: onRefresh,
              icon: const Icon(
                Icons.refresh_rounded,
                color: AppColors.primary,
              ),
            ),
        ],
      ),
    );
  }
}

class _MediaTile extends StatelessWidget {
  final String imageUrl;
  final String fileName;
  final bool isImage;
  final VoidCallback? onTap;

  const _MediaTile({
    required this.imageUrl,
    required this.fileName,
    required this.isImage,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF181A1E),
      borderRadius: BorderRadius.circular(19),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isImage && imageUrl.isNotEmpty)
                      Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        loadingBuilder: (context, child, progress) {
                          if (progress == null) return child;
                          return const Center(
                            child: CircularProgressIndicator(
                              color: AppColors.primary,
                              strokeWidth: 2,
                            ),
                          );
                        },
                        errorBuilder: (_, __, ___) =>
                        const _BrokenMedia(),
                      )
                    else
                      _DocumentPreview(fileName: fileName),
                    Positioned(
                      top: 9,
                      right: 9,
                      child: Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.65),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isImage
                              ? Icons.open_in_full_rounded
                              : Icons.insert_drive_file_outlined,
                          size: 15,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 10, 11, 12),
                child: Row(
                  children: [
                    Icon(
                      isImage
                          ? Icons.image_outlined
                          : Icons.insert_drive_file_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        fileName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DocumentPreview extends StatelessWidget {
  final String fileName;

  const _DocumentPreview({required this.fileName});

  @override
  Widget build(BuildContext context) {
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toUpperCase()
        : 'FILE';

    final icon = switch (extension.toLowerCase()) {
      'pdf' => Icons.picture_as_pdf_rounded,
      'dwg' || 'dxf' => Icons.architecture_rounded,
      'doc' || 'docx' => Icons.description_rounded,
      'xls' || 'xlsx' => Icons.table_chart_rounded,
      'zip' || 'rar' => Icons.folder_zip_rounded,
      _ => Icons.insert_drive_file_rounded,
    };

    return Container(
      color: AppColors.glass,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: AppColors.primary,
              size: 44,
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                extension,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrokenMedia extends StatelessWidget {
  const _BrokenMedia();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.glass,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.broken_image_outlined,
              color: AppColors.textHint,
              size: 34,
            ),
            SizedBox(height: 8),
            Text(
              'Preview unavailable',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaLoading extends StatelessWidget {
  const _MediaLoading();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: CircularProgressIndicator(
        color: AppColors.primary,
        strokeWidth: 2.5,
      ),
    );
  }
}

class _MediaMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _MediaMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.20),
                ),
              ),
              child: Icon(
                icon,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 9),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13,
                height: 1.6,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(actionLabel!),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.scaffoldDeep,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class FullScreenImage extends StatelessWidget {
  final String imageUrl;
  final String title;

  const FullScreenImage({
    super.key,
    required this.imageUrl,
    this.title = 'Project image',
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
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
              errorBuilder: (_, __, ___) {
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
