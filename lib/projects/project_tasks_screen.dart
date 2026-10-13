// PROJECT TASKS — themed, logic unchanged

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

  const ProjectTasksScreen({super.key, required this.projectId, required this.role});

  @override
  State<ProjectTasksScreen> createState() => _ProjectTasksScreenState();
}

class _ProjectTasksScreenState extends State<ProjectTasksScreen> {
  final TextEditingController titleController = TextEditingController();
  final currentUser = FirebaseAuth.instance.currentUser!;
  final NotificationService notificationService = NotificationService();

  String? selectedUserId;
  List<Map<String, dynamic>> teamUsers = [];

  DateTime? selectedDate;
  String priority = "Medium";

  @override
  void initState() {
    super.initState();
    loadTeamUsers();
  }

  Future<void> loadTeamUsers() async {
    final projectDoc =
    await FirebaseFirestore.instance.collection('projects').doc(widget.projectId).get();

    final teamIds = List<String>.from(projectDoc.data()?['teamIds'] ?? []);
    List<Map<String, dynamic>> users = [];

    for (String uid in teamIds) {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (userDoc.exists) {
        final data = userDoc.data();
        users.add({'id': uid, 'name': data?['name'] ?? data?['email'] ?? "User"});
      }
    }

    setState(() => teamUsers = users);
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked != null) setState(() => selectedDate = picked);
  }

  Future<void> addTask() async {
    if (titleController.text.trim().isEmpty) return;

    if (selectedUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Select team member")),
      );
      return;
    }

    final taskTitle = titleController.text.trim();

    final adminDoc =
    await FirebaseFirestore.instance.collection('users').doc(currentUser.uid).get();
    final adminName = adminDoc.data()?['name'] ?? adminDoc.data()?['email'] ?? "Admin";

    await FirebaseFirestore.instance
        .collection('projects')
        .doc(widget.projectId)
        .collection('tasks')
        .add({
      'title': taskTitle,
      'status': "Pending",
      'assignedTo': selectedUserId,
      'assignedByName': adminName,
      'priority': priority,
      'deadline': selectedDate != null ? Timestamp.fromDate(selectedDate!) : null,
      'createdAt': Timestamp.now(),
    });

    await notificationService.sendNotification(
      userId: selectedUserId!,
      title: "New Task Assigned",
      message: "$adminName assigned: $taskTitle",
    );

    titleController.clear();
    selectedUserId = null;
    selectedDate = null;
    priority = "Medium";

    setState(() {});
  }

  Future<void> completeTask(String taskId) async {
    await FirebaseFirestore.instance
        .collection('projects')
        .doc(widget.projectId)
        .collection('tasks')
        .doc(taskId)
        .update({'status': "Completed"});

    final projectDoc =
    await FirebaseFirestore.instance.collection('projects').doc(widget.projectId).get();
    final adminId = projectDoc.data()?['createdBy'];

    if (adminId != null) {
      await notificationService.sendNotification(
        userId: adminId,
        title: "Task Completed",
        message: "A task has been completed",
      );
    }
  }

  Color _priorityColor(String p) {
    switch (p) {
      case "High":
        return AppColors.danger;
      case "Low":
        return AppColors.success;
      default:
        return AppColors.warning;
    }
  }

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    hintStyle: const TextStyle(color: AppColors.textHint),
    filled: true,
    fillColor: AppColors.glass,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
  );

  @override
  Widget build(BuildContext context) {
    final taskStream = FirebaseFirestore.instance
        .collection('projects')
        .doc(widget.projectId)
        .collection('tasks')
        .orderBy('createdAt', descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text("Tasks (${widget.role})"),
      ),
      body: Column(
        children: [
          if (widget.role == "admin")
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: GlassCard(
                child: Column(
                  children: [
                    TextField(
                      controller: titleController,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dec("Add task"),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      value: selectedUserId,
                      dropdownColor: AppColors.scaffoldDeep,
                      style: const TextStyle(color: Colors.white),
                      decoration: _dec("Assign To"),
                      hint: const Text("Assign To", style: TextStyle(color: AppColors.textHint)),
                      items: teamUsers.map<DropdownMenuItem<String>>((user) {
                        return DropdownMenuItem<String>(
                          value: user['id'],
                          child: Text(user['name'], style: const TextStyle(color: Colors.white)),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedUserId = val),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: pickDate,
                            child: Text(
                              selectedDate == null
                                  ? "Deadline"
                                  : "${selectedDate!.day}/${selectedDate!.month}",
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: priority,
                            dropdownColor: AppColors.scaffoldDeep,
                            style: const TextStyle(color: Colors.white),
                            decoration: _dec("Priority"),
                            items: ["Low", "Medium", "High"].map((p) {
                              return DropdownMenuItem(
                                  value: p, child: Text(p, style: const TextStyle(color: Colors.white)));
                            }).toList(),
                            onChanged: (val) => setState(() => priority = val!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(onPressed: addTask, child: const Text("Add Task")),
                    ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: taskStream,
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final allTasks = snapshot.data!.docs;

                final tasks = widget.role == "admin"
                    ? allTasks
                    : allTasks.where((task) {
                  final data = task.data() as Map<String, dynamic>;
                  return data['assignedTo'] == currentUser.uid;
                }).toList();

                if (tasks.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.task_alt_outlined, size: 56, color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 12),
                        const Text("No tasks", style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: tasks.length,
                  itemBuilder: (_, index) {
                    final data = tasks[index].data() as Map<String, dynamic>;

                    final deadline = data['deadline'] as Timestamp?;
                    final priority = data['priority'] ?? "Medium";
                    final status = data['status'] ?? "Pending";
                    final done = status == "Completed";

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: GlassCard(
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    data['title'] ?? '',
                                    style: TextStyle(
                                      color: done ? AppColors.success : Colors.white,
                                      fontWeight: FontWeight.w600,
                                      decoration: done ? TextDecoration.lineThrough : null,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Text("Assigned by: ${data['assignedByName']}",
                                      style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    children: [
                                      StatusChip(label: priority, color: _priorityColor(priority)),
                                      StatusChip(
                                        label: deadline == null
                                            ? "No deadline"
                                            : "${deadline.toDate().day}/${deadline.toDate().month}",
                                        color: AppColors.info,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (widget.role == "team" && !done)
                              IconButton(
                                icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
                                onPressed: () => completeTask(tasks[index].id),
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