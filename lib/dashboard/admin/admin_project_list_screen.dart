
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'create_project_screen.dart';
import 'admin_project_detail_screen.dart';
import '../../theme/app_colors.dart';

class AdminProjectListScreen extends StatefulWidget {
  const AdminProjectListScreen({super.key});

  @override
  State<AdminProjectListScreen> createState() =>
      _AdminProjectListScreenState();
}

class _AdminProjectListScreenState
    extends State<AdminProjectListScreen> {
  final TextEditingController _searchController =
  TextEditingController();

  String _selectedStatus = 'All';

  static const List<String> _filters = [
    'All',
    'In Progress',
    'On Hold',
    'Completed',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _status(dynamic value) {
    final normalized = (value ?? 'In Progress')
        .toString()
        .trim()
        .toLowerCase();

    if (normalized == 'completed') return 'Completed';
    if (normalized == 'on hold') return 'On Hold';

    return 'In Progress';
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return AppColors.success;
      case 'On Hold':
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  Future<void> _createProject() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateProjectScreen(),
      ),
    );
  }

  void _openProject(String projectId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminProjectDetailScreen(
          projectId: projectId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Project Management',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _createProject,
            tooltip: 'Create project',
            icon: const Icon(
              Icons.add_circle_outline_rounded,
              color: AppColors.primary,
              size: 27,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('projects')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _emptyState(
              Icons.cloud_off_rounded,
              'Unable to load projects',
              'Please check your connection and Firebase permissions.',
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          final projects = snapshot.data!.docs;
          final search = _searchController.text.trim().toLowerCase();

          final filtered = projects.where((doc) {
            final data = doc.data();
            final name = (data['name'] ?? '').toString().toLowerCase();
            final client =
            (data['clientName'] ?? '').toString().toLowerCase();
            final status = _status(data['status']);

            final matchesSearch = search.isEmpty ||
                name.contains(search) ||
                client.contains(search) ||
                doc.id.toLowerCase().contains(search);

            final matchesStatus = _selectedStatus == 'All' ||
                status == _selectedStatus;

            return matchesSearch && matchesStatus;
          }).toList();

          filtered.sort((a, b) {
            final aValue = a.data()['createdAt'];
            final bValue = b.data()['createdAt'];

            final aDate =
            aValue is Timestamp ? aValue.toDate() : DateTime(2000);
            final bDate =
            bValue is Timestamp ? bValue.toDate() : DateTime(2000);

            return bDate.compareTo(aDate);
          });

          final completed = projects
              .where((doc) => _status(doc.data()['status']) == 'Completed')
              .length;

          final active = projects
              .where((doc) => _status(doc.data()['status']) == 'In Progress')
              .length;

          final onHold = projects
              .where((doc) => _status(doc.data()['status']) == 'On Hold')
              .length;

          return Column(
            children: [
              _buildOverview(
                total: projects.length,
                active: active,
                onHold: onHold,
                completed: completed,
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 12),
                child: TextField(
                  controller: _searchController,
                  onChanged: (_) => setState(() {}),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Search projects or clients...',
                    hintStyle: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 12,
                    ),
                    prefixIcon: const Icon(
                      Icons.search_rounded,
                      color: AppColors.primary,
                    ),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {});
                      },
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.textHint,
                      ),
                    ),
                    filled: true,
                    fillColor: AppColors.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.glassBorder,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.glassBorder,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),

              SizedBox(
                height: 42,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  scrollDirection: Axis.horizontal,
                  itemCount: _filters.length,
                  separatorBuilder: (_, __) =>
                  const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final filter = _filters[index];
                    final selected = _selectedStatus == filter;

                    return ChoiceChip(
                      label: Text(filter),
                      selected: selected,
                      onSelected: (_) {
                        setState(() => _selectedStatus = filter);
                      },
                      showCheckmark: false,
                      backgroundColor: AppColors.card,
                      selectedColor:
                      AppColors.primary.withValues(alpha: 0.16),
                      side: BorderSide(
                        color: selected
                            ? AppColors.primary
                            : AppColors.glassBorder,
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    );
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'YOUR PROJECTS',
                        style: TextStyle(
                          color: AppColors.textHint,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        ),
                      ),
                    ),
                    Text(
                      '${filtered.length} projects',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: filtered.isEmpty
                    ? _emptyState(
                  Icons.folder_open_rounded,
                  projects.isEmpty
                      ? 'No projects yet'
                      : 'No matching projects',
                  projects.isEmpty
                      ? 'Create your first project to get started.'
                      : 'Try a different search or status filter.',
                  showCreateButton: projects.isEmpty,
                )
                    : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 0, 18, 90),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final doc = filtered[index];
                    final data = doc.data();

                    final name =
                    (data['name'] ?? 'Untitled Project').toString();
                    final client =
                    (data['clientName'] ?? '').toString();
                    final status = _status(data['status']);
                    final team =
                        data['teamIds'] as List<dynamic>? ?? [];
                    final createdAt = data['createdAt'];
                    final date = createdAt is Timestamp
                        ? createdAt.toDate()
                        : null;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _projectCard(
                        projectId: doc.id,
                        name: name,
                        client: client,
                        status: status,
                        teamCount: team.length,
                        createdAt: date,
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createProject,
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New Project',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildOverview({
    required int total,
    required int active,
    required int onHold,
    required int completed,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF30291D),
            Color(0xFF17191C),
          ],
        ),
        border: Border(
          bottom: BorderSide(color: AppColors.glassBorder),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REARCHFLOW',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'Projects at a glance.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Manage projects, clients and team assignments.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              _metric('TOTAL', total, Icons.folder_copy_outlined),
              _metric('ACTIVE', active, Icons.autorenew_rounded),
              _metric('ON HOLD', onHold, Icons.pause_circle_outline_rounded),
              _metric('DONE', completed, Icons.task_alt_rounded),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metric(String label, int value, IconData icon) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 19),
          const SizedBox(height: 9),
          Text(
            '$value',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 8,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _projectCard({
    required String projectId,
    required String name,
    required String client,
    required String status,
    required int teamCount,
    required DateTime? createdAt,
  }) {
    final color = _statusColor(status);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _openProject(projectId),
        borderRadius: BorderRadius.circular(21),
        child: Ink(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(21),
            border: Border.all(color: AppColors.glassBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 47,
                    width: 47,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.apartment_rounded,
                      color: AppColors.primary,
                      size: 25,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (client.isNotEmpty) ...[
                          const SizedBox(height: 5),
                          Text(
                            'Client: $client',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.textHint,
                    size: 14,
                  ),
                ],
              ),
              const SizedBox(height: 17),
              Row(
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: color.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Text(
                        status,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  const Icon(
                    Icons.groups_outlined,
                    size: 15,
                    color: AppColors.textHint,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$teamCount team',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              if (createdAt != null) ...[
                const SizedBox(height: 13),
                const Divider(
                  height: 1,
                  color: AppColors.divider,
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 13,
                      color: AppColors.textHint,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'Created ${createdAt.day}/${createdAt.month}/${createdAt.year}',
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState(
      IconData icon,
      String title,
      String subtitle, {
        bool showCreateButton = false,
      }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 46),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            if (showCreateButton) ...[
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _createProject,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Create Project'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.black,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
