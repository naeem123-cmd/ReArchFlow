import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TeamProjectDetailScreen extends StatelessWidget {
  final String projectId;
  final Map<String, dynamic> projectData;

  const TeamProjectDetailScreen({
    super.key,
    required this.projectId,
    required this.projectData,
  });

  Future<void> updateStatus(String status) async {
    await FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .update({'status': status});
  }

  @override
  Widget build(BuildContext context) {
    final status = projectData['status'];

    return Scaffold(
      appBar: AppBar(title: const Text('Project Details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              projectData['name'],
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text('Current Status: $status'),

            const SizedBox(height: 30),

            if (status == 'assigned')
              ElevatedButton(
                onPressed: () async {
                  await updateStatus('in_progress');
                  Navigator.pop(context);
                },
                child: const Text('Mark In Progress'),
              ),

            if (status == 'in_progress')
              ElevatedButton(
                onPressed: () async {
                  await updateStatus('completed');
                  Navigator.pop(context);
                },
                child: const Text('Mark Completed'),
              ),

            if (status == 'completed')
              const Text(
                'Project Completed ✅',
                style: TextStyle(color: Colors.green),
              ),
          ],
        ),
      ),
    );
  }
}
