import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddTaskDialog extends StatefulWidget {
  final String projectId;

  const AddTaskDialog({super.key, required this.projectId});

  @override
  State<AddTaskDialog> createState() => _AddTaskDialogState();
}

class _AddTaskDialogState extends State<AddTaskDialog> {
  TextEditingController titleController = TextEditingController();

  String selectedPriority = "Low";
  DateTime? selectedDate;

  final List<String> priorities = ["Low", "Medium", "High"];

  Future<void> pickDate() async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime.now().subtract(Duration(days: 1)),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        selectedDate = picked;
      });
    }
  }

  Future<void> addTask() async {
    if (titleController.text.isEmpty || selectedDate == null) return;

    await FirebaseFirestore.instance
        .collection('projects')
        .doc(widget.projectId)
        .collection('tasks')
        .add({
      'title': titleController.text,
      'status': 'In Progress',
      'priority': selectedPriority,
      'deadline': selectedDate!.toIso8601String(),
      'createdAt': DateTime.now().toIso8601String(),
    });

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: Colors.transparent, // UI SAME
      content: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.8), // glass UI feel
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Add Task", style: TextStyle(color: Colors.white)),

            SizedBox(height: 10),

            TextField(
              controller: titleController,
              style: TextStyle(color: Colors.white),
              decoration: InputDecoration(hintText: "Task Title"),
            ),

            SizedBox(height: 10),

            DropdownButtonFormField(
              value: selectedPriority,
              dropdownColor: Colors.black,
              items: priorities.map((p) {
                return DropdownMenuItem(
                  value: p,
                  child: Text(p, style: TextStyle(color: Colors.white)),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedPriority = value!;
                });
              },
            ),

            SizedBox(height: 10),

            Row(
              children: [
                Expanded(
                  child: Text(
                    selectedDate == null
                        ? "Select Deadline"
                        : selectedDate.toString().split(" ")[0],
                    style: TextStyle(color: Colors.white),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.calendar_today, color: Colors.white),
                  onPressed: pickDate,
                )
              ],
            ),

            SizedBox(height: 10),

            ElevatedButton(
              onPressed: addTask,
              child: Text("Add"),
            )
          ],
        ),
      ),
    );
  }
}