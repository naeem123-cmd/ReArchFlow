
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class ProjectActivityScreen extends StatelessWidget {
  final String projectId;

  const ProjectActivityScreen({
    super.key,
    required this.projectId,
  });

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);

  String _formatDate(dynamic value) {
    if (value is! Timestamp) return 'Time unavailable';

    final date = value.toDate();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}  ·  $hour:$minute $period';
  }

  IconData _activityIcon(String message) {
    final text = message.toLowerCase();

    if (text.contains('complete')) return Icons.task_alt_rounded;
    if (text.contains('upload') || text.contains('file')) {
      return Icons.upload_file_rounded;
    }
    if (text.contains('task')) return Icons.checklist_rounded;
    if (text.contains('chat') || text.contains('message')) {
      return Icons.chat_bubble_outline_rounded;
    }
    if (text.contains('attendance') || text.contains('check-in')) {
      return Icons.access_time_rounded;
    }
    if (text.contains('project')) return Icons.apartment_rounded;

    return Icons.timeline_rounded;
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
              Color(0xFF111315),
              Color(0xFF0B0D0F),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('projects')
                      .doc(projectId)
                      .collection('activity')
                      .orderBy('createdAt', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return _buildState(
                        icon: Icons.cloud_off_rounded,
                        title: 'Activity unavailable',
                        message:
                        'Project activity load nahi ho rahi. Connection aur Firestore permissions check karo.',
                      );
                    }

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: _gold,
                          strokeWidth: 2.5,
                        ),
                      );
                    }

                    final activities = snapshot.data?.docs ?? [];

                    if (activities.isEmpty) {
                      return _buildState(
                        icon: Icons.history_rounded,
                        title: 'No activity yet',
                        message:
                        'Project updates aur events yahan timeline mein dikhai denge.',
                      );
                    }

                    return ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 20, 18, 28),
                      itemCount: activities.length,
                      itemBuilder: (context, index) {
                        final data = activities[index].data();

                        final message =
                        (data['message'] ?? 'Project activity')
                            .toString();

                        return _activityItem(
                          message: message,
                          date: data['createdAt'],
                          isLast: index == activities.length - 1,
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF22201B),
            Color(0xFF151719),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(
            color: _gold.withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: _surface,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.maybePop(context),
              child: Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: _ivory,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'PROJECT HISTORY',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Activity Timeline',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.timeline_rounded,
              color: _gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityItem({
    required String message,
    required dynamic date,
    required bool isLast,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 42,
            child: Column(
              children: [
                Container(
                  height: 39,
                  width: 39,
                  decoration: BoxDecoration(
                    color: _gold.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: _gold.withValues(alpha: 0.28),
                    ),
                  ),
                  child: Icon(
                    _activityIcon(message),
                    color: _gold,
                    size: 19,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 1.5,
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      color: _gold.withValues(alpha: 0.20),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(bottom: 15),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: _surface,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.07),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: const TextStyle(
                      color: _ivory,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(
                        Icons.schedule_rounded,
                        size: 13,
                        color: _gold,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _formatDate(date),
                          style: const TextStyle(
                            color: _muted,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: _gold.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: _gold.withValues(alpha: 0.20),
                ),
              ),
              child: Icon(
                icon,
                color: _gold,
                size: 34,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ivory,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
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
