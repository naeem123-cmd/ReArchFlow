import 'package:cloud_firestore/cloud_firestore.dart';

class ProjectProgressService {

  static Future<void> updateProgress(String projectId) async {

    final tasksSnapshot = await FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .collection('tasks')
        .get();

    final tasks = tasksSnapshot.docs;

    if (tasks.isEmpty) {

      await FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .update({
        "progress": 0,
      });

      return;
    }

    int completed = tasks.where((task) {
      return task['status'] == "Completed";
    }).length;

    double progress = completed / tasks.length;

    await FirebaseFirestore.instance
        .collection('projects')
        .doc(projectId)
        .update({
      "progress": progress * 100,
    });
  }
}