import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../features/vastu_ai/vastu_input_screen.dart';
import '../../features/vastu_ai/real_3d_screen.dart';
import '../../theme/app_colors.dart';
import '../../utils/animated_route.dart';

/// ReArchFlow - Client Dashboard
/// Complete replacement for client_dashboard_screen.dart.
class ClientDashboardScreen extends StatelessWidget {
  const ClientDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const _DashboardMessage(
        icon: Icons.lock_outline_rounded,
        title: 'Session expired',
        message: 'Please log in again to view your dashboard.',
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user.uid)
                  .snapshots(),
              builder: (context, snapshot) {
                final data = snapshot.data?.data() ?? {};

                final name = (data['fullName'] ??
                    data['name'] ??
                    data['firstName'] ??
                    user.displayName ??
                    user.email?.split('@').first ??
                    'there')
                    .toString()
                    .trim();

                final firstName =
                name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;

                final photoUrl = (data['photoUrl'] ??
                    data['profileImage'] ??
                    data['photoURL'] ??
                    user.photoURL ??
                    '')
                    .toString();

                return _ClientHeader(
                  firstName: firstName,
                  email: user.email ?? '',
                  photoUrl: photoUrl,
                );
              },
            ),

            // Dashboard content is independent of project loading.
            // This prevents the entire centre area looking blank.
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('projects')
                    .where('clientId', isEqualTo: user.uid)
                    .limit(1)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return _DashboardContent(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Eyebrow('YOUR WORKSPACE'),
                          const SizedBox(height: 10),
                          const Text(
                            'Everything in one place.',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 18),
                          _StatusCard(
                            icon: Icons.cloud_off_rounded,
                            title: 'Project details unavailable',
                            message:
                            'We could not load your project. Please check your connection or contact your project team.',
                          ),
                          const SizedBox(height: 22),
                          _FeatureSection(),
                        ],
                      ),
                    );
                  }

                  // Show useful dashboard content while Firebase loads.
                  if (snapshot.connectionState == ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return _DashboardContent(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Eyebrow('YOUR WORKSPACE'),
                          const SizedBox(height: 10),
                          const Text(
                            'Everything in one place.',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Your design journey, all in one place.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const _StatusCard(
                            icon: Icons.sync_rounded,
                            title: 'Loading project details',
                            message:
                            'Your dashboard is ready. Project information will appear when available.',
                            showProgress: true,
                          ),
                          const SizedBox(height: 22),
                          _FeatureSection(),
                        ],
                      ),
                    );
                  }

                  final projects = snapshot.data?.docs ?? [];

                  if (projects.isEmpty) {
                    return _DashboardContent(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _Eyebrow('YOUR WORKSPACE'),
                          const SizedBox(height: 10),
                          const Text(
                            'Everything in one place.',
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 25,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Your design journey, all in one place.',
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 22),
                          const _StatusCard(
                            icon: Icons.apartment_rounded,
                            title: 'Your workspace is getting ready',
                            message:
                            'No project is linked to this account yet. Please contact your project administrator.',
                          ),
                          const SizedBox(height: 24),
                          _FeatureSection(),
                        ],
                      ),
                    );
                  }

                  final projectDoc = projects.first;
                  final project = projectDoc.data();
                  final projectId = projectDoc.id;

                  final projectName = (project['name'] ??
                      project['projectName'] ??
                      project['title'] ??
                      'My Project')
                      .toString();

                  final status =
                  (project['status'] ?? 'Pending').toString();

                  final rawProgress = project['progress'];
                  final progress = rawProgress is num
                      ? (rawProgress.toDouble() / 100)
                      .clamp(0.0, 1.0)
                      .toDouble()
                      : 0.0;

                  return _DashboardContent(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _Eyebrow('YOUR WORKSPACE'),
                        const SizedBox(height: 9),
                        const Text(
                          'Everything in one place.',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 25,
                            height: 1.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Track progress, explore ideas and stay connected with your project.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 22),

                        _ProjectCard(
                          name: projectName,
                          status: status,
                          progress: progress,
                        ),

                        const SizedBox(height: 26),

                        _FeatureSection(),

                        const SizedBox(height: 28),

                        const Text(
                          'Task snapshot',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        const Text(
                          'A quick view of your project activities.',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 14),

                        StreamBuilder<
                            QuerySnapshot<Map<String, dynamic>>>(
                          stream: FirebaseFirestore.instance
                              .collection('projects')
                              .doc(projectId)
                              .collection('tasks')
                              .snapshots(),
                          builder: (context, taskSnapshot) {
                            if (taskSnapshot.hasError) {
                              return const _StatusCard(
                                icon: Icons.info_outline_rounded,
                                title: 'Tasks unavailable',
                                message:
                                'Task details could not be loaded right now.',
                              );
                            }

                            if (!taskSnapshot.hasData) {
                              return const Padding(
                                padding: EdgeInsets.symmetric(vertical: 18),
                                child: Center(
                                  child: CircularProgressIndicator(
                                    color: AppColors.primary,
                                    strokeWidth: 2,
                                  ),
                                ),
                              );
                            }

                            final tasks = taskSnapshot.data!.docs;

                            final completed = tasks.where((task) {
                              return (task.data()['status'] ?? '')
                                  .toString()
                                  .toLowerCase() ==
                                  'completed';
                            }).length;

                            final overdue = tasks.where((task) {
                              final data = task.data();
                              final taskStatus = (data['status'] ?? '')
                                  .toString()
                                  .toLowerCase();
                              final deadline = _readDate(data['deadline']);

                              return deadline != null &&
                                  deadline.isBefore(DateTime.now()) &&
                                  taskStatus != 'completed';
                            }).length;

                            final pending = tasks.length - completed;

                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: _MetricCard(
                                        title: 'Pending',
                                        count: pending,
                                        icon: Icons.pending_actions_rounded,
                                        color: AppColors.warning,
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: _MetricCard(
                                        title: 'Completed',
                                        count: completed,
                                        icon: Icons.task_alt_rounded,
                                        color: AppColors.success,
                                      ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: _MetricCard(
                                        title: 'Overdue',
                                        count: overdue,
                                        icon: Icons.event_busy_rounded,
                                        color: AppColors.danger,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 22),
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'Project tasks',
                                        style: TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 17,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      '${tasks.length} TOTAL',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (tasks.isEmpty)
                                  const _StatusCard(
                                    icon: Icons.checklist_rounded,
                                    title: 'No tasks yet',
                                    message:
                                    'New project activities will appear here.',
                                  )
                                else
                                  ...tasks.take(5).map((task) {
                                    final data = task.data();

                                    return Padding(
                                      padding:
                                      const EdgeInsets.only(bottom: 10),
                                      child: _TaskCard(
                                        title:
                                        (data['title'] ?? 'Untitled task')
                                            .toString(),
                                        status:
                                        (data['status'] ?? 'Pending')
                                            .toString(),
                                        priority:
                                        (data['priority'] ?? '')
                                            .toString(),
                                        deadline:
                                        _readDate(data['deadline']),
                                      ),
                                    );
                                  }),
                              ],
                            );
                          },
                        ),

                        const SizedBox(height: 24),

                        const Center(
                          child: Text(
                            'REARCHFLOW  •  YOUR SPACE, YOUR VISION',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textHint,
                              fontSize: 9,
                              letterSpacing: 1.1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  static DateTime? _readDate(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }
    return null;
  }
}

class _DashboardContent extends StatelessWidget {
  final Widget child;

  const _DashboardContent({required this.child});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
      children: [child],
    );
  }
}

class _ClientHeader extends StatelessWidget {
  final String firstName;
  final String email;
  final String photoUrl;

  const _ClientHeader({
    required this.firstName,
    required this.email,
    required this.photoUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 17, 20, 22),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF25231F), Color(0xFF111315)],
        ),
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(26),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.primary.withOpacity(0.8),
              ),
            ),
            child: CircleAvatar(
              radius: 23,
              backgroundColor: AppColors.primary.withOpacity(0.12),
              backgroundImage: photoUrl.startsWith('http')
                  ? NetworkImage(photoUrl)
                  : null,
              child: photoUrl.startsWith('http')
                  ? null
                  : Text(
                firstName.isNotEmpty
                    ? firstName[0].toUpperCase()
                    : 'U',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WELCOME BACK',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontSize: 9,
                    letterSpacing: 1.7,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hello, $firstName',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 11,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.glassBorder),
            ),
            child: const Icon(
              Icons.architecture_rounded,
              color: AppColors.primary,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  final String text;

  const _Eyebrow(this.text);

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 2,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            color: AppColors.primary,
            fontSize: 9,
            letterSpacing: 1.7,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}

class _ProjectCard extends StatelessWidget {
  final String name;
  final String status;
  final double progress;

  const _ProjectCard({
    required this.name,
    required this.status,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final percent = (progress * 100).round();
    final normalized = status.toLowerCase();

    final statusColor = normalized.contains('complete')
        ? AppColors.success
        : normalized.contains('progress') ||
        normalized.contains('active')
        ? AppColors.info
        : normalized.contains('hold') ||
        normalized.contains('delay')
        ? AppColors.danger
        : AppColors.warning;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF302B21),
            Color(0xFF1B1C1D),
            Color(0xFF151719),
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.3),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withOpacity(0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.apartment_rounded,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const Spacer(),
              Container(
                constraints: const BoxConstraints(maxWidth: 130),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: statusColor.withOpacity(0.3),
                  ),
                ),
                child: Text(
                  status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text(
            'CURRENT PROJECT',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 9,
              letterSpacing: 1.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 21,
              height: 1.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Overall progress',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withOpacity(0.08),
              valueColor:
              const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            percent == 100
                ? 'Your project is marked complete.'
                : 'Progress updates as your project moves forward.',
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureSection extends StatelessWidget {
  const _FeatureSection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Explore your space',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          'Tools to help shape your vision.',
          style: TextStyle(
            color: AppColors.textSecondary,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _FeatureCard(
                title: 'AI Plan',
                subtitle: 'Design ideas and planning',
                tag: 'DESIGN',
                icon: Icons.auto_awesome_rounded,
                accent: AppColors.primary,
                onTap: () {
                  Navigator.push(
                    context,
                    SlideFadeRoute(
                      page: const VastuInputScreen(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _FeatureCard(
                title: '3D Preview',
                subtitle: 'Visualise your space',
                tag: 'VISUALISE',
                icon: Icons.view_in_ar_rounded,
                accent: AppColors.glowBlue,
                onTap: () {
                  Navigator.push(
                    context,
                    SlideFadeRoute(
                      page: const Real3DScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String tag;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _FeatureCard({
    required this.title,
    required this.subtitle,
    required this.tag,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          constraints: const BoxConstraints(minHeight: 168),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: accent.withOpacity(0.25),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: accent, size: 23),
              ),
              const SizedBox(height: 15),
              Text(
                tag,
                style: TextStyle(
                  color: accent,
                  fontSize: 8,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 13, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 21),
          const SizedBox(height: 10),
          Text(
            '$count',
            style: TextStyle(
              color: color,
              fontSize: 23,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  final String title;
  final String status;
  final String priority;
  final DateTime? deadline;

  const _TaskCard({
    required this.title,
    required this.status,
    required this.priority,
    required this.deadline,
  });

  @override
  Widget build(BuildContext context) {
    final normalized = status.toLowerCase();
    final isCompleted = normalized == 'completed';

    final color = isCompleted
        ? AppColors.success
        : normalized.contains('progress')
        ? AppColors.info
        : AppColors.warning;

    final isOverdue = deadline != null &&
        deadline!.isBefore(DateTime.now()) &&
        !isCompleted;

    final dateLabel = deadline == null
        ? ''
        : '${deadline!.day.toString().padLeft(2, '0')}/'
        '${deadline!.month.toString().padLeft(2, '0')}/'
        '${deadline!.year}';

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isCompleted
                  ? Icons.check_circle_rounded
                  : Icons.pending_actions_rounded,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (dateLabel.isNotEmpty || priority.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: [
                      if (dateLabel.isNotEmpty)
                        Text(
                          isOverdue
                              ? 'Overdue • $dateLabel'
                              : 'Due $dateLabel',
                          style: TextStyle(
                            color: isOverdue
                                ? AppColors.danger
                                : AppColors.textHint,
                            fontSize: 10,
                          ),
                        ),
                      if (priority.isNotEmpty)
                        Text(
                          priority,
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
          const SizedBox(width: 8),
          Container(
            constraints: const BoxConstraints(maxWidth: 82),
            padding: const EdgeInsets.symmetric(
              horizontal: 7,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              status,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool showProgress;

  const _StatusCard({
    required this.icon,
    required this.title,
    required this.message,
    this.showProgress = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 27),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            message,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          if (showProgress) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(
              minHeight: 3,
              color: AppColors.primary,
              backgroundColor: AppColors.divider,
            ),
          ],
        ],
      ),
    );
  }
}

class _DashboardMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const _DashboardMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: _StatusCard(
              icon: icon,
              title: title,
              message: message,
            ),
          ),
        ),
      ),
    );
  }
}