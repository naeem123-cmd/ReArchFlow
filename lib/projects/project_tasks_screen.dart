
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../notifications/notification_service.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/status_chip.dart';

class ProjectTasksScreen extends StatefulWidget {
  final String projectId;
  final String role;

  const ProjectTasksScreen({
    super.key,
    required this.projectId,
    required this.role,
  });

  @override
  State<ProjectTasksScreen> createState() => _ProjectTasksScreenState();
}

class _ProjectTasksScreenState extends State<ProjectTasksScreen> {
  final TextEditingController titleController = TextEditingController();
  final TextEditingController descriptionController =
  TextEditingController();

  final NotificationService notificationService = NotificationService();

  User? get currentUser => FirebaseAuth.instance.currentUser;

  String? selectedUserId;
  List<Map<String, dynamic>> teamUsers = [];

  DateTime? selectedDate;
  String priority = 'Medium';
  bool isAddingTask = false;
  bool isLoadingUsers = true;

  CollectionReference<Map<String, dynamic>> get taskCollection =>
      FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .collection('tasks');

  @override
  void initState() {
    super.initState();
    loadTeamUsers();
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  Future<void> loadTeamUsers() async {
    try {
      final projectDoc = await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .get();

      final rawTeamIds = projectDoc.data()?['teamIds'];
      final teamIds = rawTeamIds is List
          ? rawTeamIds.whereType<String>().toSet().toList()
          : <String>[];

      final users = <Map<String, dynamic>>[];

      for (final uid in teamIds) {
        final userDoc = await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .get();

        if (!userDoc.exists) continue;

        final data = userDoc.data();

        users.add({
          'id': uid,
          'name': data?['name'] ?? data?['email'] ?? 'User',
        });
      }

      if (!mounted) return;

      setState(() {
        teamUsers = users;
        isLoadingUsers = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingUsers = false;
      });

      _showMessage('Could not load team members: $e');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> pickDate() async {
    final now = DateTime.now();

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> addTask() async {
    final user = currentUser;

    if (user == null) {
      _showMessage('Please sign in before adding a task.');
      return;
    }

    final taskTitle = titleController.text.trim();
    final taskDescription = descriptionController.text.trim();

    if (taskTitle.isEmpty) {
      _showMessage('Please enter a task title.');
      return;
    }

    if (selectedUserId == null) {
      _showMessage('Select a team member.');
      return;
    }

    if (isAddingTask) return;

    setState(() {
      isAddingTask = true;
    });

    try {
      final adminDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      final adminData = adminDoc.data();

      final adminName = adminData?['name'] ??
          adminData?['email'] ??
          'User';

      await taskCollection.add({
        'title': taskTitle,
        'description': taskDescription,
        'status': 'Pending',
        'assignedTo': selectedUserId,
        'assignedByName': adminName,
        'priority': priority,
        'deadline': selectedDate != null
            ? Timestamp.fromDate(selectedDate!)
            : null,
        'createdAt': Timestamp.now(),
      });

      final assignedUserId = selectedUserId!;

      titleController.clear();
      descriptionController.clear();

      if (!mounted) return;

      setState(() {
        selectedUserId = null;
        selectedDate = null;
        priority = 'Medium';
      });

      _showMessage('Task added successfully.');

      try {
        await notificationService.sendNotification(
          userId: assignedUserId,
          title: 'New Task Assigned',
          message: '$adminName assigned: $taskTitle',
        );
      } catch (_) {
        // A notification failure should not undo the saved task.
      }
    } catch (e) {
      _showMessage('Could not add task: $e');
    } finally {
      if (mounted) {
        setState(() {
          isAddingTask = false;
        });
      }
    }
  }

  Future<void> completeTask(String taskId) async {
    final user = currentUser;

    if (user == null) {
      _showMessage('Please sign in again.');
      return;
    }

    try {
      await taskCollection.doc(taskId).update({
        'status': 'Completed',
        'completedAt': Timestamp.now(),
      });

      final projectDoc = await FirebaseFirestore.instance
          .collection('projects')
          .doc(widget.projectId)
          .get();

      final adminId = projectDoc.data()?['createdBy'];

      if (adminId != null && adminId.toString().isNotEmpty) {
        try {
          await notificationService.sendNotification(
            userId: adminId.toString(),
            title: 'Task Completed',
            message: 'A task has been completed.',
          );
        } catch (_) {
          // The task is already marked completed.
        }
      }

      _showMessage('Task marked as completed.');
    } catch (e) {
      _showMessage('Could not complete task: $e');
    }
  }

  Color _priorityColor(String value) {
    switch (value) {
      case 'High':
        return AppColors.danger;
      case 'Low':
        return AppColors.success;
      default:
        return AppColors.warning;
    }
  }

  InputDecoration _dec(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: AppColors.textHint),
      filled: true,
      fillColor: AppColors.glass,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final user = currentUser;

    final taskStream = taskCollection
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: AppColors.textPrimary,
        title: Text('Tasks (${widget.role})'),
      ),
      body: Column(
        children: [
          if (widget.role == 'admin')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: GlassCard(
                child: Column(
                  children: [
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      textCapitalization: TextCapitalization.sentences,
                      decoration: _dec('Task title'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: descriptionController,
                      style: const TextStyle(color: Colors.white),
                      textCapitalization: TextCapitalization.sentences,
                      minLines: 2,
                      maxLines: 4,
                      decoration: _dec(
                        'Task description (optional)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (isLoadingUsers)
                      const LinearProgressIndicator()
                    else if (teamUsers.isEmpty)
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'No team members found for this project.',
                          style: TextStyle(
                            color: AppColors.warning,
                          ),
                        ),
                      )
                    else
                      DropdownButtonFormField<String>(
                        value: selectedUserId,
                        dropdownColor: AppColors.scaffoldDeep,
                        style: const TextStyle(color: Colors.white),
                        decoration: _dec('Assign To'),
                        hint: const Text(
                          'Assign To',
                          style: TextStyle(
                            color: AppColors.textHint,
                          ),
                        ),
                        items: teamUsers.map((member) {
                          return DropdownMenuItem<String>(
                            value: member['id'] as String,
                            child: Text(
                              member['name'].toString(),
                              style: const TextStyle(
                                color: Colors.white,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            selectedUserId = value;
                          });
                        },
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: pickDate,
                            child: Text(
                              selectedDate == null
                                  ? 'Deadline (optional)'
                                  : _formatDate(selectedDate!),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: priority,
                            dropdownColor: AppColors.scaffoldDeep,
                            style: const TextStyle(
                              color: Colors.white,
                            ),
                            decoration: _dec('Priority'),
                            items: ['Low', 'Medium', 'High'].map((p) {
                              return DropdownMenuItem<String>(
                                value: p,
                                child: Text(
                                  p,
                                  style: const TextStyle(
                                    color: Colors.white,
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value == null) return;

                              setState(() {
                                priority = value;
                              });
                            },
                          ),
                        ),
                      ],
                    ),
                    if (selectedDate != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            setState(() {
                              selectedDate = null;
                            });
                          },
                          child: const Text('Remove deadline'),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isAddingTask ? null : addTask,
                        child: isAddingTask
                            ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                            : const Text('Add Task'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: taskStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Text(
                        'Could not load tasks.\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }

                if (snapshot.connectionState ==
                    ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final allTasks = snapshot.data?.docs ?? [];

                final tasks = widget.role == 'admin'
                    ? allTasks
                    : allTasks.where((task) {
                  return task.data()['assignedTo'] == user?.uid;
                }).toList();

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.task_alt_outlined,
                          size: 56,
                          color: Colors.white.withOpacity(0.2),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No tasks',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: tasks.length,
                  itemBuilder: (context, index) {
                    final taskDocument = tasks[index];
                    final data = taskDocument.data();

                    final title = (data['title'] ?? '').toString();
                    final description =
                    (data['description'] ?? '').toString().trim();
                    final taskPriority =
                    (data['priority'] ?? 'Medium').toString();
                    final status =
                    (data['status'] ?? 'Pending').toString();

                    final rawDeadline = data['deadline'];
                    final deadline = rawDeadline is Timestamp
                        ? rawDeadline.toDate()
                        : null;

                    final done =
                        status.toLowerCase() == 'completed';

                    final assignedBy =
                    (data['assignedByName'] ?? 'Unknown').toString();

                    final assignedUserId =
                    (data['assignedTo'] ?? '').toString();

                    final assignedMember = teamUsers.where(
                          (member) => member['id'] == assignedUserId,
                    );

                    final assignedName = assignedMember.isEmpty
                        ? 'Team member'
                        : assignedMember.first['name'].toString();

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title,
                                    style: TextStyle(
                                      color: done
                                          ? AppColors.success
                                          : Colors.white,
                                      fontWeight: FontWeight.w600,
                                      decoration: done
                                          ? TextDecoration.lineThrough
                                          : null,
                                    ),
                                  ),
                                  if (description.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      description,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        height: 1.4,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 8),
                                  Text(
                                    'Assigned to: $assignedName',
                                    style: const TextStyle(
                                      color: AppColors.textHint,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Assigned by: $assignedBy',
                                    style: const TextStyle(
                                      color: AppColors.textHint,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: [
                                      StatusChip(
                                        label: taskPriority,
                                        color: _priorityColor(
                                          taskPriority,
                                        ),
                                      ),
                                      StatusChip(
                                        label: deadline == null
                                            ? 'No deadline'
                                            : _formatDate(deadline),
                                        color: AppColors.info,
                                      ),
                                      StatusChip(
                                        label: status,
                                        color: done
                                            ? AppColors.success
                                            : AppColors.warning,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (widget.role == 'team' && !done)
                              IconButton(
                                tooltip: 'Mark completed',
                                icon: const Icon(
                                  Icons.check_circle_outline,
                                  color: AppColors.success,
                                ),
                                onPressed: () =>
                                    completeTask(taskDocument.id),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
