
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminActivityScreen extends StatelessWidget {
  const AdminActivityScreen({super.key});

  String _text(dynamic value) => (value ?? '').toString().trim();

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _date(value);
    if (date == null) return 'Date unavailable';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day/$month/${date.year}  $hour:$minute';
  }

  IconData _activityIcon(String message) {
    final value = message.toLowerCase();

    if (value.contains('task')) return Icons.task_alt_rounded;
    if (value.contains('upload') || value.contains('file')) {
      return Icons.attach_file_rounded;
    }
    if (value.contains('chat') || value.contains('message')) {
      return Icons.chat_bubble_outline_rounded;
    }
    if (value.contains('attendance') ||
        value.contains('check-in') ||
        value.contains('check-in')) {
      return Icons.access_time_rounded;
    }
    if (value.contains('project')) return Icons.apartment_rounded;
    if (value.contains('delete')) return Icons.delete_outline_rounded;

    return Icons.bolt_rounded;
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
          'Activity Log',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('projects')
            .snapshots(),
        builder: (context, projectSnapshot) {
          if (projectSnapshot.hasError) {
            return _state(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load projects',
              subtitle: 'Check your Firebase connection and permissions.',
            );
          }

          if (!projectSnapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          final projects = projectSnapshot.data!.docs;

          if (projects.isEmpty) {
            return _state(
              icon: Icons.history_rounded,
              title: 'No activity yet',
              subtitle: 'Create a project to start viewing its activity.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            children: [
              _heroCard(projectCount: projects.length),
              const SizedBox(height: 25),
              const Text(
                'PROJECT TIMELINES',
                style: TextStyle(
                  color: AppColors.textHint,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 14),
              ...projects.map((project) {
                final projectData = project.data();
                final projectName = _text(projectData['name']).isNotEmpty
                    ? _text(projectData['name'])
                    : 'Untitled Project';

                return Padding(
                  padding: const EdgeInsets.only(bottom: 13),
                  child: _ProjectActivityCard(
                    projectId: project.id,
                    projectName: projectName,
                    activityIcon: _activityIcon,
                    formatDate: _formatDate,
                    text: _text,
                    date: _date,
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }

  Widget _heroCard({required int projectCount}) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF30291D),
            Color(0xFF191B1E),
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.timeline_rounded,
                color: AppColors.primary,
                size: 25,
              ),
              SizedBox(width: 10),
              Text(
                'REARCHFLOW INSIGHTS',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          const Text(
            'Every update matters.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Review recorded project activities from one place.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.folder_copy_outlined,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                '$projectCount projects tracked',
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _state({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: AppColors.primary, size: 42),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectActivityCard extends StatelessWidget {
  const _ProjectActivityCard({
    required this.projectId,
    required this.projectName,
    required this.activityIcon,
    required this.formatDate,
    required this.text,
    required this.date,
  });

  final String projectId;
  final String projectName;
  final IconData Function(String) activityIcon;
  final String Function(dynamic) formatDate;
  final String Function(dynamic) text;
  final DateTime? Function(dynamic) date;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textHint,
          tilePadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 5,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: AppColors.primary,
              size: 21,
            ),
          ),
          title: Text(
            projectName,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Text(
              'Tap to view recorded activity',
              style: TextStyle(
                color: AppColors.textHint,
                fontSize: 10,
              ),
            ),
          ),
          children: [
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('projects')
                  .doc(projectId)
                  .collection('activity')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'Activity could not be loaded. Check permissions.',
                      style: TextStyle(
                        color: AppColors.danger,
                        fontSize: 11,
                      ),
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Padding(
                    padding: EdgeInsets.all(15),
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  );
                }

                final activities = [...snapshot.data!.docs];

                activities.sort((a, b) {
                  final dateA = date(a.data()['createdAt']);
                  final dateB = date(b.data()['createdAt']);

                  if (dateA == null && dateB == null) return 0;
                  if (dateA == null) return 1;
                  if (dateB == null) return -1;
                  return dateB.compareTo(dateA);
                });

                if (activities.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Text(
                      'No activity has been recorded for this project.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  );
                }

                return Column(
                  children: activities.map((activity) {
                    final data = activity.data();

                    final message = text(data['message']).isNotEmpty
                        ? text(data['message'])
                        : text(data['title']).isNotEmpty
                        ? text(data['title'])
                        : 'Activity recorded';

                    final createdAt = data['createdAt'];

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 13),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: AppColors.glass,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.glassBorder,
                              ),
                            ),
                            child: Icon(
                              activityIcon(message),
                              color: AppColors.primary,
                              size: 17,
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  message,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  formatDate(createdAt),
                                  style: const TextStyle(
                                    color: AppColors.textHint,
                                    fontSize: 10,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
