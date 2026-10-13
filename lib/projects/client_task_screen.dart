import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ClientTaskScreen extends StatelessWidget {
  final String projectId;

  const ClientTaskScreen({super.key, required this.projectId});

  Color getPriorityColor(String priority) {
    switch (priority) {
      case "High":
        return Colors.red;
      case "Medium":
        return Colors.orange;
      default:
        return Colors.green;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),

      appBar: AppBar(
        title: const Text("Project Tasks"),
        backgroundColor: Colors.transparent,
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('projects')
            .doc(projectId)
            .collection('tasks')
            .snapshots(),
        builder: (context, snapshot) {

          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final tasks = snapshot.data!.docs;

          if (tasks.isEmpty) {
            return const Center(
              child: Text("No tasks",
                  style: TextStyle(color: Colors.white)),
            );
          }

          return ListView.builder(
            itemCount: tasks.length,
            itemBuilder: (context, index) {

              final task =
              tasks[index].data() as Map<String, dynamic>;

              final title = task['title'] ?? "";
              final status = task['status'] ?? "";
              final priority = task['priority'] ?? "Low";

              return Container(
                margin:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),

                    const SizedBox(height: 6),

                    Text("Status: $status",
                        style: const TextStyle(color: Colors.grey)),

                    Text("Priority: $priority",
                        style: TextStyle(
                            color: getPriorityColor(priority))),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}