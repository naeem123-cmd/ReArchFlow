
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'ai_assistant_screen.dart';

class AIProjectSummaryScreen extends StatelessWidget {
  final String projectId;
  final String projectName;

  const AIProjectSummaryScreen({
    super.key,
    required this.projectId,
    required this.projectName,
  });

  DateTime? _readDate(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  String _dateLabel(DateTime? date) {
    if (date == null) return 'No deadline';

    final localDate = date.toLocal();
    final day = localDate.day.toString().padLeft(2, '0');
    final month = localDate.month.toString().padLeft(2, '0');

    return '$day/$month/${localDate.year}';
  }

  String _status(Map<String, dynamic> data) {
    return (data['status'] ?? 'Pending')
        .toString()
        .trim()
        .toLowerCase();
  }

  bool _isCompleted(Map<String, dynamic> data) {
    return _status(data) == 'completed';
  }

  bool _isCancelled(Map<String, dynamic> data) {
    final status = _status(data);
    return status == 'cancelled' || status == 'canceled';
  }

  bool _isOverdue(Map<String, dynamic> data) {
    final deadline = _readDate(data['deadline']);

    if (deadline == null ||
        _isCompleted(data) ||
        _isCancelled(data)) {
      return false;
    }

    final now = DateTime.now();
    final deadlineDate = DateTime(
      deadline.year,
      deadline.month,
      deadline.day,
    );
    final today = DateTime(now.year, now.month, now.day);

    // A task due today is not overdue until the following day.
    return deadlineDate.isBefore(today);
  }

  String _priority(Map<String, dynamic> data) {
    final value = (data['priority'] ?? 'Medium').toString().trim();

    if (value.isEmpty) return 'Medium';

    return value;
  }

  String _buildTaskData(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
      ) {
    final completedTasks = <String>[];
    final pendingTasks = <String>[];
    final overdueTasks = <String>[];
    final cancelledTasks = <String>[];

    final priorityCounts = <String, int>{
      'High': 0,
      'Medium': 0,
      'Low': 0,
      'Other': 0,
    };

    for (final task in tasks) {
      final data = task.data();

      final title = (data['title'] ?? 'Untitled task').toString();
      final description =
      (data['description'] ?? '').toString().trim();
      final status = (data['status'] ?? 'Pending').toString();
      final priority = _priority(data);
      final deadline = _readDate(data['deadline']);

      final line = '- $title | Status: $status | '
          'Priority: $priority | Deadline: ${_dateLabel(deadline)}'
          '${description.isEmpty ? '' : ' | Description: $description'}';

      final normalizedPriority = priority.toLowerCase();

      if (!_isCancelled(data)) {
        if (normalizedPriority == 'high') {
          priorityCounts['High'] = priorityCounts['High']! + 1;
        } else if (normalizedPriority == 'medium') {
          priorityCounts['Medium'] = priorityCounts['Medium']! + 1;
        } else if (normalizedPriority == 'low') {
          priorityCounts['Low'] = priorityCounts['Low']! + 1;
        } else {
          priorityCounts['Other'] = priorityCounts['Other']! + 1;
        }
      }

      if (_isCancelled(data)) {
        cancelledTasks.add(line);
      } else if (_isCompleted(data)) {
        completedTasks.add(line);
      } else {
        pendingTasks.add(line);

        if (_isOverdue(data)) {
          overdueTasks.add(line);
        }
      }
    }

    return '''
PROJECT NAME: $projectName
PROJECT ID: $projectId

TASK STATISTICS
Total tasks: ${tasks.length}
Completed tasks: ${completedTasks.length}
Pending/incomplete tasks: ${pendingTasks.length}
Overdue incomplete tasks: ${overdueTasks.length}
Cancelled tasks: ${cancelledTasks.length}

ACTIVE TASK PRIORITIES
High priority: ${priorityCounts['High']}
Medium priority: ${priorityCounts['Medium']}
Low priority: ${priorityCounts['Low']}
Other/unspecified priority: ${priorityCounts['Other']}

COMPLETED TASKS
${completedTasks.isEmpty ? 'No completed tasks recorded.' : completedTasks.take(40).join('\n')}

PENDING TASKS
${pendingTasks.isEmpty ? 'No pending tasks recorded.' : pendingTasks.take(40).join('\n')}

OVERDUE TASKS
${overdueTasks.isEmpty ? 'No overdue tasks identified from available deadlines.' : overdueTasks.take(40).join('\n')}

CANCELLED TASKS
${cancelledTasks.isEmpty ? 'No cancelled tasks recorded.' : cancelledTasks.take(20).join('\n')}

INSTRUCTIONS
Prepare a concise project summary using only the supplied task data.
Identify completed work, pending work, overdue items and sensible next actions.
Highlight priorities only when supported by the task data.
Do not invent progress percentages, budgets, work logs, blockers, team activity or project facts.
Do not claim that any task was created, edited or saved.
''';
  }

  void _openAI(
      BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> tasks,
      ) {
    final prompt = '''
Prepare an AI project summary for "$projectName".

Use the following task information retrieved from the project's Firestore tasks:

${_buildTaskData(tasks)}

Organize the response under these headings:

1. Overall Project Task Status
2. Completed Work
3. Pending Work
4. Overdue Tasks Requiring Attention
5. Priority-Wise Breakdown
6. Recommended Next Actions
7. Information That May Be Missing

Use clear, professional language suitable for an architecture and interior design project team.

Base all factual statements on the supplied data. If information is missing, say so instead of making assumptions.

Cancelled tasks should not be counted as pending or active tasks. Do not invent budgets, project completion dates, blockers, team activity, or work logs.

These recommendations are suggestions only. Do not create or modify project tasks.
''';

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AIAssistantScreen(
          projectId: projectId,
          initialPrompt: prompt,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasksStream = FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('AI Project Summary'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: tasksStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 48,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Project tasks could not be loaded.',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Check your internet connection and project access.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_rounded),
                      label: const Text('Go Back'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final tasks = snapshot.data?.docs ??
              <QueryDocumentSnapshot<Map<String, dynamic>>>[];

          final completed = tasks.where((task) {
            return _isCompleted(task.data());
          }).length;

          final cancelled = tasks.where((task) {
            return _isCancelled(task.data());
          }).length;

          final overdue = tasks.where((task) {
            return _isOverdue(task.data());
          }).length;

          final activeTasks = tasks.length - cancelled;
          final pending = activeTasks - completed;

          // Cancelled tasks are excluded from the progress denominator.
          final progress = activeTasks <= 0
              ? 0.0
              : (completed / activeTasks).clamp(0.0, 1.0);

          final highPriority = tasks.where((task) {
            final data = task.data();

            return !_isCancelled(data) &&
                _priority(data).toLowerCase() == 'high';
          }).length;

          final mediumPriority = tasks.where((task) {
            final data = task.data();

            return !_isCancelled(data) &&
                _priority(data).toLowerCase() == 'medium';
          }).length;

          final lowPriority = tasks.where((task) {
            final data = task.data();

            return !_isCancelled(data) &&
                _priority(data).toLowerCase() == 'low';
          }).length;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Theme.of(context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.analytics_rounded,
                      size: 34,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      projectName,
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'A live overview based on the tasks currently '
                          'available in this project.',
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Active task completion'),
                        Text('${(progress * 100).round()}%'),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$completed of $activeTasks active tasks completed',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (cancelled > 0) ...[
                      const SizedBox(height: 5),
                      Text(
                        '$cancelled cancelled task(s) excluded from progress',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'PROJECT METRICS',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _SummaryMetric(
                label: 'Total Tasks',
                count: tasks.length,
                icon: Icons.checklist_rounded,
                color: Colors.blue,
              ),
              _SummaryMetric(
                label: 'Completed',
                count: completed,
                icon: Icons.task_alt_rounded,
                color: Colors.green,
              ),
              _SummaryMetric(
                label: 'Pending / Incomplete',
                count: pending,
                icon: Icons.pending_actions_rounded,
                color: Colors.orange,
              ),
              _SummaryMetric(
                label: 'Overdue',
                count: overdue,
                icon: Icons.event_busy_rounded,
                color: Colors.red,
              ),
              _SummaryMetric(
                label: 'Cancelled',
                count: cancelled,
                icon: Icons.cancel_outlined,
                color: Colors.grey,
              ),
              const SizedBox(height: 18),
              Text(
                'ACTIVE TASK PRIORITIES',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              _SummaryMetric(
                label: 'High Priority',
                count: highPriority,
                icon: Icons.priority_high_rounded,
                color: Colors.red,
              ),
              _SummaryMetric(
                label: 'Medium Priority',
                count: mediumPriority,
                icon: Icons.remove_rounded,
                color: Colors.orange,
              ),
              _SummaryMetric(
                label: 'Low Priority',
                count: lowPriority,
                icon: Icons.low_priority_rounded,
                color: Colors.green,
              ),
              const SizedBox(height: 18),
              if (tasks.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          size: 30,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'No tasks found',
                          style:
                          Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'This project currently has no tasks available '
                              'in the tasks collection. The AI summary will '
                              'have limited information.',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _openAI(context, tasks),
                  icon: const Icon(Icons.auto_awesome_rounded),
                  label: const Text('Prepare AI Project Summary'),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'AI recommendations are suggestions only. '
                    'This screen does not create or modify tasks.',
                textAlign: TextAlign.center,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Color color;

  const _SummaryMetric({
    required this.label,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: color,
          ),
        ),
        title: Text(label),
        trailing: Text(
          '$count',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
