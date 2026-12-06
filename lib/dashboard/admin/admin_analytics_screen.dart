
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminAnalyticsScreen extends StatelessWidget {
  const AdminAnalyticsScreen({super.key});

  static const Color _gold = Color(0xFFD5B477);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _blue = Color(0xFF8AB8FF);
  static const Color _red = Color(0xFFFF777F);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);
  static const Color _ivory = Color(0xFFF4F0E8);

  CollectionReference<Map<String, dynamic>> get _projects =>
      FirebaseFirestore.instance.collection('projects');

  Query<Map<String, dynamic>> get _tasks =>
      FirebaseFirestore.instance.collectionGroup('tasks');

  String _status(dynamic value) {
    final raw = (value ?? '').toString().trim().toLowerCase();

    switch (raw) {
      case 'completed':
      case 'complete':
        return 'Completed';
      case 'in progress':
      case 'in_progress':
      case 'inprogress':
        return 'In Progress';
      case 'on hold':
      case 'on_hold':
        return 'On Hold';
      case 'pending':
      case '':
        return 'Pending';
      default:
        return raw[0].toUpperCase() + raw.substring(1);
    }
  }

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  bool _isOverdue(Map<String, dynamic> data) {
    if (_status(data['status']) == 'Completed') return false;

    final deadline = _date(data['deadline']);
    if (deadline == null) return false;

    final now = DateTime.now();
    final endOfDay = DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
      23,
      59,
      59,
    );

    return endOfDay.isBefore(now);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ivory),
        title: const Text(
          'Project Analytics',
          style: TextStyle(
            color: _ivory,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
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
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _projects.snapshots(),
          builder: (context, projectSnapshot) {
            if (projectSnapshot.hasError) {
              return _message(
                'Projects load nahi ho paaye.\n\n'
                    '${projectSnapshot.error}',
                Icons.error_outline_rounded,
              );
            }

            if (projectSnapshot.connectionState ==
                ConnectionState.waiting &&
                !projectSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            final projects = projectSnapshot.data?.docs ?? [];

            var completedProjects = 0;
            var activeProjects = 0;
            var onHoldProjects = 0;

            for (final project in projects) {
              final status = _status(project.data()['status']);
              if (status == 'Completed') completedProjects++;
              if (status == 'In Progress') activeProjects++;
              if (status == 'On Hold') onHoldProjects++;
            }

            final projectCompletion = projects.isEmpty
                ? 0
                : (completedProjects * 100 / projects.length).round();

            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _tasks.snapshots(),
              builder: (context, taskSnapshot) {
                if (taskSnapshot.hasError) {
                  return _message(
                    'Task analytics load nahi ho paayi.\n\n'
                        '${taskSnapshot.error}',
                    Icons.warning_amber_rounded,
                  );
                }

                if (taskSnapshot.connectionState ==
                    ConnectionState.waiting &&
                    !taskSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: _gold),
                  );
                }

                final tasks = (taskSnapshot.data?.docs ?? [])
                    .where((task) {
                  final path = task.reference.path.split('/');
                  return path.length == 4 &&
                      path[0] == 'projects' &&
                      path[2] == 'tasks';
                }).toList();

                var completedTasks = 0;
                var inProgressTasks = 0;
                var pendingTasks = 0;
                var overdueTasks = 0;
                var highPriorityTasks = 0;

                for (final task in tasks) {
                  final data = task.data();
                  final status = _status(data['status']);
                  final priority =
                  (data['priority'] ?? '').toString().toLowerCase();

                  if (status == 'Completed') completedTasks++;
                  if (status == 'In Progress') inProgressTasks++;
                  if (status == 'Pending') pendingTasks++;
                  if (_isOverdue(data)) overdueTasks++;

                  if (priority == 'high' || priority == 'urgent') {
                    highPriorityTasks++;
                  }
                }

                final taskCompletion = tasks.isEmpty
                    ? 0
                    : (completedTasks * 100 / tasks.length).round();

                return RefreshIndicator(
                  color: _gold,
                  backgroundColor: _surface,
                  onRefresh: () async {
                    await Future.wait([
                      _projects.get(
                        const GetOptions(source: Source.server),
                      ),
                      _tasks.get(
                        const GetOptions(source: Source.server),
                      ),
                    ]);
                  },
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
                    children: [
                      _heroCard(
                        projects.length,
                        tasks.length,
                        projectCompletion,
                      ),
                      const SizedBox(height: 23),
                      _heading('Project performance'),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 11,
                        childAspectRatio: 1.65,
                        children: [
                          _metric('Total projects', '${projects.length}',
                              Icons.apartment_rounded, _gold),
                          _metric('In progress', '$activeProjects',
                              Icons.pending_actions_rounded, _blue),
                          _metric('Completed', '$completedProjects',
                              Icons.task_alt_rounded, _green),
                          _metric('On hold', '$onHoldProjects',
                              Icons.pause_circle_outline_rounded, _red),
                        ],
                      ),
                      const SizedBox(height: 24),
                      _heading('Task performance'),
                      const SizedBox(height: 12),
                      _progressCard(
                        title: 'Task completion',
                        value: taskCompletion,
                        subtitle:
                        '$completedTasks of ${tasks.length} tasks completed',
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 11,
                        mainAxisSpacing: 11,
                        childAspectRatio: 1.65,
                        children: [
                          _metric('Total tasks', '${tasks.length}',
                              Icons.checklist_rounded, _gold),
                          _metric('In progress', '$inProgressTasks',
                              Icons.autorenew_rounded, _blue),
                          _metric('Pending', '$pendingTasks',
                              Icons.schedule_rounded, const Color(0xFFC0A8E8)),
                          _metric('Overdue', '$overdueTasks',
                              Icons.warning_amber_rounded, _red),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _metric('High priority tasks', '$highPriorityTasks',
                          Icons.priority_high_rounded, _red),
                      const SizedBox(height: 24),
                      _heading('Project status breakdown'),
                      const SizedBox(height: 12),
                      _breakdownCard(
                        title: 'Completed projects',
                        count: completedProjects,
                        total: projects.length,
                        color: _green,
                      ),
                      const SizedBox(height: 10),
                      _breakdownCard(
                        title: 'Projects in progress',
                        count: activeProjects,
                        total: projects.length,
                        color: _blue,
                      ),
                      const SizedBox(height: 10),
                      _breakdownCard(
                        title: 'Projects on hold',
                        count: onHoldProjects,
                        total: projects.length,
                        color: _red,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: _surface,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline_rounded,
                                color: _gold, size: 19),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Analytics current Firestore project aur task records se calculate hoti hain. Overdue count ke liye task ki deadline set honi chahiye.',
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 11,
                                  height: 1.6,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _heroCard(int totalProjects, int totalTasks, int completion) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF30291E),
            Color(0xFF1B1B1C),
            Color(0xFF17191C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics_rounded, color: _gold, size: 22),
              SizedBox(width: 9),
              Text(
                'LIVE OVERVIEW',
                style: TextStyle(
                  color: _gold,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          const Text(
            'Your project portfolio',
            style: TextStyle(
              color: _ivory,
              fontSize: 23,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Monitor progress and identify tasks that need attention.',
            style: TextStyle(color: _muted, fontSize: 12, height: 1.5),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(child: _heroValue('$totalProjects', 'Projects',
                  Icons.apartment_rounded)),
              Container(
                height: 42,
                width: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              Expanded(child: _heroValue('$totalTasks', 'Tasks',
                  Icons.task_alt_rounded)),
              Container(
                height: 42,
                width: 1,
                color: Colors.white.withValues(alpha: 0.12),
              ),
              Expanded(child: _heroValue('$completion%', 'Completion',
                  Icons.trending_up_rounded)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _heroValue(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: _gold, size: 19),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            color: _ivory,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: _muted, fontSize: 10)),
      ],
    );
  }

  Widget _heading(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _ivory,
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
      ),
    );
  }

  Widget _metric(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
          Text(
            value,
            style: const TextStyle(
              color: _ivory,
              fontSize: 26,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            title,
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

  Widget _progressCard({
    required String title,
    required int value,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '$value%',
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
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: value / 100,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.07),
              valueColor: const AlwaysStoppedAnimation<Color>(_gold),
            ),
          ),
          const SizedBox(height: 10),
          Text(subtitle,
              style: const TextStyle(color: _muted, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _breakdownCard({
    required String title,
    required int count,
    required int total,
    required Color color,
  }) {
    final ratio = total == 0 ? 0.0 : count / total;
    final percentage = total == 0 ? 0 : (ratio * 100).round();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 9,
                width: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '$count ($percentage%)',
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }

  Widget _message(String message, IconData icon) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _gold, size: 42),
            const SizedBox(height: 14),
            SelectableText(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
