
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class MyTasksScreen extends StatelessWidget {
  const MyTasksScreen({super.key});

  DateTime? _parseDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _parseDate(value);
    if (date == null) return 'No deadline';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  bool _isOverdue(Map<String, dynamic> task) {
    final deadline = _parseDate(task['deadline']);
    if (deadline == null) return false;

    final status =
    (task['status'] ?? 'Pending').toString().toLowerCase();

    if (status == 'completed') return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
    );

    return dueDay.isBefore(today);
  }

  Color _priorityColor(String priority) {
    switch (priority.toLowerCase()) {
      case 'high':
        return AppColors.danger;
      case 'low':
        return AppColors.success;
      default:
        return AppColors.warning;
    }
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return AppColors.success;
      case 'in progress':
        return AppColors.info;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Text(
            'Please log in again.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    }

    final projectsStream = FirebaseFirestore.instance
        .collection('projects')
        .where('teamIds', arrayContains: currentUser.uid)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'My Tasks',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'All your assigned project tasks',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: projectsStream,
        builder: (context, projectSnapshot) {
          if (projectSnapshot.hasError) {
            return _message(
              Icons.cloud_off_rounded,
              'Unable to load projects',
              'Check your connection and Firestore permissions.',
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
            return _message(
              Icons.folder_open_rounded,
              'No assigned projects',
              'Projects assigned to you will appear here.',
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              _overviewCard(projects.length),
              const SizedBox(height: 18),
              for (final project in projects)
                _projectTasks(
                  project.id,
                  (project.data()['name'] ??
                      project.data()['projectName'] ??
                      project.data()['title'] ??
                      'Project')
                      .toString(),
                  currentUser.uid,
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _overviewCard(int projectCount) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF28251E),
            Color(0xFF17191C),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.28),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.14),
              borderRadius: BorderRadius.circular(15),
            ),
            child: const Icon(
              Icons.task_alt_rounded,
              color: AppColors.primary,
              size: 27,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Your Work Overview',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  '$projectCount assigned project(s)',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _projectTasks(
      String projectId,
      String projectName,
      String userId,
      ) {
    final taskStream = FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .where('assignedTo', isEqualTo: userId)
        .snapshots();

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.folder_copy_outlined,
                color: AppColors.primary,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  projectName,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: taskStream,
            builder: (context, taskSnapshot) {
              if (taskSnapshot.hasError) {
                return _smallMessage(
                  'Tasks could not be loaded for this project.',
                );
              }

              if (!taskSnapshot.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                      strokeWidth: 2,
                    ),
                  ),
                );
              }

              final tasks = taskSnapshot.data!.docs.toList();

              tasks.sort((a, b) {
                final aDate = _parseDate(a.data()['deadline']);
                final bDate = _parseDate(b.data()['deadline']);

                if (aDate == null && bDate == null) return 0;
                if (aDate == null) return 1;
                if (bDate == null) return -1;

                return aDate.compareTo(bDate);
              });

              if (tasks.isEmpty) {
                return _smallMessage(
                  'No tasks assigned to you in this project.',
                );
              }

              return Column(
                children: [
                  for (final task in tasks)
                    _taskCard(
                      task.id,
                      task.data(),
                      projectId,
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _taskCard(
      String taskId,
      Map<String, dynamic> data,
      String projectId,
      ) {
    final title = (data['title'] ?? 'Untitled Task').toString();
    final status = (data['status'] ?? 'Pending').toString();
    final priority = (data['priority'] ?? 'Medium').toString();
    final deadline = data['deadline'];

    final completed = status.toLowerCase() == 'completed';
    final overdue = _isOverdue(data);

    final priorityColor = _priorityColor(priority);
    final statusColor = _statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: overdue
              ? AppColors.danger.withOpacity(0.45)
              : AppColors.glassBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                completed
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: completed
                    ? AppColors.success
                    : AppColors.textHint,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: completed
                        ? AppColors.textSecondary
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    decoration: completed
                        ? TextDecoration.lineThrough
                        : TextDecoration.none,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _pill(priority, priorityColor),
              _pill(status, statusColor),
              if (overdue)
                _pill('Overdue', AppColors.danger),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(
                Icons.calendar_month_outlined,
                color: AppColors.textSecondary,
                size: 16,
              ),
              const SizedBox(width: 7),
              Text(
                'Deadline: ${_formatDate(deadline)}',
                style: TextStyle(
                  color: overdue
                      ? AppColors.danger
                      : AppColors.textSecondary,
                  fontSize: 11,
                  fontWeight: overdue
                      ? FontWeight.w700
                      : FontWeight.w400,
                ),
              ),
            ],
          ),
          if (!completed) ...[
            const SizedBox(height: 13),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _updateStatus(
                  taskId: taskId,
                  projectId: projectId,
                  currentStatus: status,
                ),
                icon: const Icon(
                  Icons.sync_rounded,
                  size: 17,
                ),
                label: Text(
                  status.toLowerCase() == 'in progress'
                      ? 'Mark as Completed'
                      : 'Start Task',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(
                    color: AppColors.primary.withOpacity(0.55),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _updateStatus({
    required String taskId,
    required String projectId,
    required String currentStatus,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final nextStatus =
    currentStatus.toLowerCase() == 'in progress'
        ? 'Completed'
        : 'In Progress';

    try {
      final reference = FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .doc(taskId);

      // Verify that this task is still assigned to the signed-in user.
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw Exception('This task no longer exists.');
        }

        final task = snapshot.data() as Map<String, dynamic>;

        if (task['assignedTo'] != user.uid) {
          throw Exception('This task is not assigned to you.');
        }

        final status = (task['status'] ?? 'Pending').toString();

        if (status.toLowerCase() == 'completed') {
          throw Exception('This task is already completed.');
        }

        final safeNextStatus =
        status.toLowerCase() == 'in progress'
            ? 'Completed'
            : 'In Progress';

        transaction.update(reference, {
          'status': safeNextStatus,
        });
      });
    } catch (error) {
      // This method has no BuildContext; use the caller's UI feedback
      // in a follow-up integration if required.
      debugPrint('Task status update failed: $error');
    }
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _smallMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: AppColors.textSecondary,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _message(
      IconData icon,
      String title,
      String description,
      ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: AppColors.primary,
              size: 48,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              description,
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
