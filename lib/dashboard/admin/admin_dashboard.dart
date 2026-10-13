import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'create_project_screen.dart';
import 'package:rearchflow/dashboard/admin/admin_project_detail_screen.dart';
import 'admin_performance_screen.dart';
import '../../notifications/notification_screen.dart';
import 'package:rearchflow/company/company_projects_screen.dart';
import '../../attendance/admin_attendance_screen.dart';
import '../../attendance/monthly_report_screen.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/app_header.dart';
import '../../widgets/action_tile.dart';
import '../../widgets/status_chip.dart';
import '../../widgets/ambient_glow_background.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  String searchQuery = '';

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return AppColors.success;
      case 'In Progress':
        return AppColors.info;
      default:
        return AppColors.textSecondary;
    }
  }

  void _openScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      resizeToAvoidBottomInset: true,

      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.black,
        tooltip: 'Create project',
        onPressed: () => _openScreen(
          const CreateProjectScreen(),
        ),
        child: const Icon(Icons.add),
      ),

      body: AmbientGlowBackground(
        child: SafeArea(
          child: Column(
            children: [
              AppHeader(
                title: user?.email ?? 'Admin',
                subtitle: 'Dashboard',
                leadingAvatar: const CircleAvatar(
                  backgroundColor: Colors.black26,
                  child: Icon(
                    Icons.person,
                    color: Colors.white,
                  ),
                ),
                actions: [
                  IconButton(
                    tooltip: 'Notifications',
                    icon: const Icon(
                      Icons.notifications_outlined,
                      color: Colors.white,
                    ),
                    onPressed: () => _openScreen(
                      const NotificationScreen(),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Logout',
                    icon: const Icon(
                      Icons.logout,
                      color: Colors.white,
                    ),
                    onPressed: logout,
                  ),
                ],
                bottom: _stats(),
              ),

              const SizedBox(height: 16),

              // Scrollable dashboard controls and project list.
              Expanded(
                child: CustomScrollView(
                  keyboardDismissBehavior:
                  ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: ActionTile(
                                    label: 'Performance',
                                    icon: Icons.emoji_events_outlined,
                                    color: AppColors.primary,
                                    onTap: () => _openScreen(
                                      const AdminPerformanceScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ActionTile(
                                    label: 'Attendance',
                                    icon: Icons.access_time_rounded,
                                    color: AppColors.info,
                                    onTap: () => _openScreen(
                                      const AdminAttendanceScreen(),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 10),

                            Row(
                              children: [
                                Expanded(
                                  child: ActionTile(
                                    label: 'Reports',
                                    icon: Icons.bar_chart_rounded,
                                    color: AppColors.success,
                                    onTap: () => _openScreen(
                                      const MonthlyReportScreen(),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: ActionTile(
                                    label: 'Projects',
                                    icon: Icons.business_center_outlined,
                                    color: const Color(0xFFB388FF),
                                    onTap: () => _openScreen(
                                      const CompanyProjectsScreen(),
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 16),

                            TextField(
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                              textInputAction: TextInputAction.search,
                              decoration: InputDecoration(
                                hintText: 'Search project...',
                                hintStyle: const TextStyle(
                                  color: AppColors.textHint,
                                ),
                                prefixIcon: const Icon(
                                  Icons.search,
                                  color: AppColors.textSecondary,
                                ),
                                suffixIcon: searchQuery.isNotEmpty
                                    ? IconButton(
                                  tooltip: 'Clear search',
                                  icon: const Icon(
                                    Icons.close,
                                    color: Colors.white70,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      searchQuery = '';
                                    });
                                  },
                                )
                                    : null,
                                filled: true,
                                fillColor: AppColors.glass,
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  borderSide: BorderSide.none,
                                ),
                              ),
                              onChanged: (value) {
                                setState(() {
                                  searchQuery = value.trim().toLowerCase();
                                });
                              },
                            ),

                            const SizedBox(height: 16),

                            const Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Projects',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),

                            const SizedBox(height: 10),
                          ],
                        ),
                      ),
                    ),

                    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection('projects')
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Unable to load projects.\n${snapshot.error}',
                                style: const TextStyle(
                                  color: Colors.white70,
                                ),
                              ),
                            ),
                          );
                        }

                        if (snapshot.connectionState ==
                            ConnectionState.waiting &&
                            !snapshot.hasData) {
                          return const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          );
                        }

                        final projects =
                            snapshot.data?.docs.where((project) {
                              final data = project.data();
                              final name =
                              (data['name'] ?? '').toString();

                              return name
                                  .toLowerCase()
                                  .contains(searchQuery);
                            }).toList() ??
                                [];

                        if (projects.isEmpty) {
                          return SliverFillRemaining(
                            hasScrollBody: false,
                            child: _emptyState(),
                          );
                        }

                        return SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            0,
                            16,
                            100,
                          ),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                                  (context, index) {
                                final project = projects[index];
                                final data = project.data();

                                final name =
                                (data['name'] ?? 'No Name')
                                    .toString();

                                final status =
                                (data['status'] ?? 'No Status')
                                    .toString();

                                return Padding(
                                  padding: const EdgeInsets.only(
                                    bottom: 12,
                                  ),
                                  child: GlassCard(
                                    onTap: () => _openScreen(
                                      AdminProjectDetailScreen(
                                        projectId: project.id,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        CircleAvatar(
                                          backgroundColor:
                                          AppColors.primary
                                              .withOpacity(0.2),
                                          child: const Icon(
                                            Icons.folder_rounded,
                                            color: AppColors.primary,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                name,
                                                maxLines: 2,
                                                overflow:
                                                TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontWeight:
                                                  FontWeight.w600,
                                                  fontSize: 15,
                                                ),
                                              ),
                                              const SizedBox(height: 6),
                                              StatusChip(
                                                label: status,
                                                color: _statusColor(status),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        const Icon(
                                          Icons.arrow_forward_ios,
                                          size: 14,
                                          color: Colors.white38,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              childCount: projects.length,
                            ),
                          ),
                        );
                      },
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

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.folder_off_outlined,
              size: 56,
              color: Colors.white.withOpacity(0.2),
            ),
            const SizedBox(height: 12),
            Text(
              searchQuery.isNotEmpty
                  ? 'No matching projects found'
                  : 'No projects found',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stats() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError || !snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final projects = snapshot.data!.docs;

        final total = projects.length;

        final progress = projects.where((project) {
          return project.data()['status'] == 'In Progress';
        }).length;

        final done = projects.where((project) {
          return project.data()['status'] == 'Completed';
        }).length;

        return Row(
          children: [
            _statBox('Total', total),
            const SizedBox(width: 10),
            _statBox('Progress', progress),
            const SizedBox(width: 10),
            _statBox('Done', done),
          ],
        );
      },
    );
  }

  Widget _statBox(String label, int value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.18),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              '$value',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}