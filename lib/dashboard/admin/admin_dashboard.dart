
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'create_project_screen.dart';
import 'admin_project_detail_screen.dart';
import 'admin_performance_screen.dart';
import 'admin_analytics_screen.dart';
import 'admin_leave_requests_screen.dart';
import '../../notifications/notification_screen.dart';
import '../../company/company_projects_screen.dart';
import '../../attendance/admin_attendance_screen.dart';
import '../../attendance/monthly_report_screen.dart';
import '../../theme/app_colors.dart';
import '../../utils/animated_route.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  final TextEditingController _searchController = TextEditingController();

  String _searchQuery = '';
  String _selectedFilter = 'All';

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _blue = Color(0xFF8AB8FF);
  static const Color _red = Color(0xFFFF777F);

  final CollectionReference<Map<String, dynamic>> _projects =
  FirebaseFirestore.instance.collection('projects');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _open(Widget page) {
    Navigator.of(context).push(SlideFadeRoute(page: page));
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: const Text(
          'Log out?',
          style: TextStyle(color: AppColors.textPrimary),
        ),
        content: const Text(
          'You will be signed out of ReArchFlow.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppColors.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  String _normalizedStatus(dynamic value) {
    final raw = (value ?? '').toString().trim().toLowerCase();

    switch (raw) {
      case 'in progress':
      case 'in_progress':
      case 'inprogress':
        return 'In Progress';
      case 'on hold':
      case 'on_hold':
      case 'onhold':
        return 'On Hold';
      case 'completed':
        return 'Completed';
      case 'pending':
        return 'Pending';
      default:
        return raw.isEmpty ? 'No Status' : raw;
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return _green;
      case 'In Progress':
        return _blue;
      case 'On Hold':
        return _gold;
      case 'Pending':
        return const Color(0xFFC0A8E8);
      default:
        return _muted;
    }
  }

  bool _matches(Map<String, dynamic> data) {
    final name = (data['name'] ?? data['projectName'] ?? '')
        .toString()
        .toLowerCase();
    final client = (data['clientName'] ?? '').toString().toLowerCase();
    final status = _normalizedStatus(data['status']);

    final matchesSearch =
        name.contains(_searchQuery) || client.contains(_searchQuery);
    final matchesFilter =
        _selectedFilter == 'All' || status == _selectedFilter;

    return matchesSearch && matchesFilter;
  }

  String _firstName(String? displayName, String? email) {
    final name = (displayName ?? '').trim();

    if (name.isNotEmpty) {
      return name.split(RegExp(r'\s+')).first;
    }

    final emailValue = (email ?? '').trim();
    if (emailValue.contains('@')) {
      return emailValue.split('@').first;
    }

    return 'Admin';
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _open(const CreateProjectScreen()),
        backgroundColor: _gold,
        foregroundColor: const Color(0xFF17130C),
        elevation: 6,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'New project',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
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
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _projects.snapshots(),
            builder: (context, snapshot) {
              final documents = snapshot.data?.docs ?? [];

              var active = 0;
              var completed = 0;
              var onHold = 0;
              var pending = 0;

              for (final doc in documents) {
                final status = _normalizedStatus(doc.data()['status']);

                if (status == 'In Progress') active++;
                if (status == 'Completed') completed++;
                if (status == 'On Hold') onHold++;
                if (status == 'Pending' || status == 'No Status') pending++;
              }

              final filteredProjects =
              documents.where((doc) => _matches(doc.data())).toList();

              final completionRate = documents.isEmpty
                  ? 0
                  : (completed * 100 / documents.length).round();

              return CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeader(),
                          const SizedBox(height: 24),
                          _buildWelcome(user?.displayName, user?.email),
                          const SizedBox(height: 22),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Project overview',
                                  style: TextStyle(
                                    color: _ivory,
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (snapshot.connectionState ==
                                  ConnectionState.waiting)
                                const SizedBox(
                                  height: 16,
                                  width: 16,
                                  child: CircularProgressIndicator(
                                    color: _gold,
                                    strokeWidth: 2,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 13),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 11,
                            mainAxisSpacing: 11,
                            childAspectRatio: 1.65,
                            children: [
                              _metricCard(
                                'Total projects',
                                '${documents.length}',
                                Icons.apartment_rounded,
                                _gold,
                              ),
                              _metricCard(
                                'In progress',
                                '$active',
                                Icons.pending_actions_rounded,
                                _blue,
                              ),
                              _metricCard(
                                'Completed',
                                '$completed',
                                Icons.task_alt_rounded,
                                _green,
                              ),
                              _metricCard(
                                'Needs attention',
                                '${onHold + pending}',
                                Icons.priority_high_rounded,
                                _red,
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          _buildCompletionCard(
                            completionRate,
                            completed,
                            documents.length,
                          ),
                          const SizedBox(height: 26),
                          _sectionHeading(
                            'Workspace tools',
                            'Manage daily operations',
                          ),
                          const SizedBox(height: 12),
                          GridView.count(
                            crossAxisCount: 2,
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 2.05,
                            children: [
                              _shortcut(
                                'Performance',
                                'Team insights',
                                Icons.insights_rounded,
                                _gold,
                                    () => _open(
                                  const AdminPerformanceScreen(),
                                ),
                              ),

                              // Project Analytics shortcut
                              _shortcut(
                                'Project Analytics',
                                'Projects & task insights',
                                Icons.analytics_rounded,
                                _green,
                                    () => _open(
                                  const AdminAnalyticsScreen(),
                                ),
                              ),

                              _shortcut(
                                'Attendance',
                                'Daily presence',
                                Icons.access_time_rounded,
                                _blue,
                                    () => _open(
                                  const AdminAttendanceScreen(),
                                ),
                              ),
                              _shortcut(
                                'Monthly reports',
                                'Reports overview',
                                Icons.bar_chart_rounded,
                                _green,
                                    () => _open(
                                  const MonthlyReportScreen(),
                                ),
                              ),
                              _shortcut(
                                'Leave management',
                                'Review leave requests',
                                Icons.event_available_rounded,
                                _gold,
                                    () => _open(
                                  const AdminLeaveRequestsScreen(),
                                ),
                              ),
                              _shortcut(
                                'Project hub',
                                'Company projects',
                                Icons.business_center_rounded,
                                const Color(0xFFC0A8E8),
                                    () => _open(
                                  const CompanyProjectsScreen(),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 26),
                          _sectionHeading(
                            'Project portfolio',
                            '${filteredProjects.length} projects shown',
                          ),
                          const SizedBox(height: 13),
                          _buildSearch(),
                          const SizedBox(height: 12),
                          _buildFilters(),
                          const SizedBox(height: 15),
                          if (snapshot.hasError)
                            _errorPanel(
                              'Projects load nahi ho rahe. Internet connection aur Firestore permissions check karo.',
                            ),
                          if (!snapshot.hasError &&
                              documents.isEmpty &&
                              snapshot.connectionState ==
                                  ConnectionState.waiting)
                            const Padding(
                              padding: EdgeInsets.all(30),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: _gold,
                                ),
                              ),
                            ),
                          if (!snapshot.hasError &&
                              snapshot.connectionState !=
                                  ConnectionState.waiting &&
                              documents.isEmpty)
                            _emptyProjects(false),
                          if (documents.isNotEmpty &&
                              filteredProjects.isEmpty)
                            _emptyProjects(true),
                        ],
                      ),
                    ),
                  ),
                  if (filteredProjects.isNotEmpty)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 110),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                              (context, index) {
                            final doc = filteredProjects[index];
                            return _projectCard(
                              doc.id,
                              doc.data(),
                            );
                          },
                          childCount: filteredProjects.length,
                        ),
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

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          height: 49,
          width: 49,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFFDCC38F),
                Color(0xFFB58D4C),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: _gold.withValues(alpha: 0.16),
                blurRadius: 18,
              ),
            ],
          ),
          child: const Center(
            child: Text(
              'R',
              style: TextStyle(
                color: Color(0xFF17130C),
                fontSize: 27,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ReArchFlow',
                style: TextStyle(
                  color: _ivory,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.5,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'ADMIN COMMAND CENTER',
                style: TextStyle(
                  color: _gold,
                  fontSize: 9,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        _headerButton(
          Icons.notifications_none_rounded,
          'Notifications',
              () => _open(const NotificationScreen()),
        ),
        const SizedBox(width: 8),
        _headerButton(
          Icons.logout_rounded,
          'Log out',
          _logout,
        ),
      ],
    );
  }

  Widget _headerButton(
      IconData icon,
      String tooltip,
      VoidCallback onTap,
      ) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: Icon(
              icon,
              color: _ivory,
              size: 20,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome(String? displayName, String? email) {
    final name = _firstName(displayName, email);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF28251F),
            Color(0xFF191A1C),
            Color(0xFF151719),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _gold.withValues(alpha: 0.28),
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -5,
            top: -7,
            child: Icon(
              Icons.architecture_rounded,
              size: 94,
              color: _gold.withValues(alpha: 0.08),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: const Text(
                  'YOUR WORKSPACE',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 9,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 15),
              Text(
                'Welcome back, $name',
                style: const TextStyle(
                  color: _ivory,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.7,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Your projects, people and operations — all in one place.',
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  const Icon(
                    Icons.shield_outlined,
                    size: 15,
                    color: _gold,
                  ),
                  const SizedBox(width: 7),
                  Text(
                    'Administrator access',
                    style: TextStyle(
                      color: _ivory.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metricCard(
      String label,
      String value,
      IconData icon,
      Color color,
      ) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.07),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                height: 34,
                width: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: color, size: 19),
              ),
              const Spacer(),
              Icon(
                Icons.north_east_rounded,
                size: 15,
                color: color.withValues(alpha: 0.7),
              ),
            ],
          ),
          Text(
            value,
            style: const TextStyle(
              color: _ivory,
              fontSize: 27,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompletionCard(
      int completionRate,
      int completed,
      int total,
      ) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Portfolio completion',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$completionRate%',
                style: const TextStyle(
                  color: _gold,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : completed / total,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: const AlwaysStoppedAnimation<Color>(_gold),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: _green,
                size: 15,
              ),
              const SizedBox(width: 6),
              Text(
                '$completed of $total projects completed',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeading(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ivory,
            fontSize: 19,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _shortcut(
      String title,
      String subtitle,
      IconData icon,
      Color color,
      VoidCallback onTap,
      ) {
    return Material(
      color: _surface,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 11,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 38,
                width: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ivory,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 9,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: color,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearch() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() => _searchQuery = value.trim().toLowerCase());
      },
      style: const TextStyle(
        color: _ivory,
        fontSize: 13,
      ),
      decoration: InputDecoration(
        hintText: 'Search project or client...',
        hintStyle: const TextStyle(
          color: _muted,
          fontSize: 12,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: _gold,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
          onPressed: () {
            _searchController.clear();
            setState(() => _searchQuery = '');
          },
          icon: const Icon(
            Icons.close_rounded,
            color: _muted,
            size: 18,
          ),
        ),
        filled: true,
        fillColor: _surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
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
    const filters = [
      'All',
      'In Progress',
      'Pending',
      'On Hold',
      'Completed',
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = _selectedFilter == filter;
          final color = filter == 'All' ? _gold : _statusColor(filter);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter),
              selected: selected,
              onSelected: (_) {
                setState(() => _selectedFilter = filter);
              },
              selectedColor: _gold,
              backgroundColor: _surface,
              side: BorderSide(
                color: selected ? _gold : AppColors.glassBorder,
              ),
              labelStyle: TextStyle(
                color: selected ? const Color(0xFF17130C) : color,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(30),
              ),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _projectCard(
      String projectId,
      Map<String, dynamic> data,
      ) {
    final name =
    (data['name'] ?? data['projectName'] ?? 'Untitled project')
        .toString();
    final client = (data['clientName'] ?? '').toString().trim();
    final status = _normalizedStatus(data['status']);
    final color = _statusColor(status);

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(
            AdminProjectDetailScreen(projectId: projectId),
          ),
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.07),
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 48,
                  width: 48,
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.apartment_rounded,
                    color: _gold,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _ivory,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        client.isEmpty ? 'Client not specified' : client,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.11),
                          borderRadius: BorderRadius.circular(30),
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
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: _muted,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorPanel(String message) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _red.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _red.withValues(alpha: 0.3),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: _red,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.textSecondary,
                height: 1.5,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyProjects(bool filtered) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.folder_open_rounded,
            color: _gold,
            size: 40,
          ),
          const SizedBox(height: 13),
          Text(
            filtered ? 'No matching projects' : 'No projects yet',
            style: const TextStyle(
              color: _ivory,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            filtered
                ? 'Try another search or status filter.'
                : 'Create your first project using the button below.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (!filtered) ...[
            const SizedBox(height: 17),
            OutlinedButton.icon(
              onPressed: () => _open(const CreateProjectScreen()),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Create project'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _gold,
                side: const BorderSide(color: _gold),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
