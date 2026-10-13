// ADD NOTE DIALOG — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_colors.dart';

class AddNoteDialog extends StatefulWidget {
  final String projectId;

  const AddNoteDialog({super.key, required this.projectId});

  @override
  State<AddNoteDialog> createState() => _AddNoteDialogState();
}

class _AddNoteDialogState extends State<AddNoteDialog> {
  TextEditingController controller = TextEditingController();
  String selectedType = "MOM";
  final types = ["MOM", "Site Instruction", "Client Discussion"];

  Future<void> addNote() async {
    final user = FirebaseAuth.instance.currentUser;
    if (controller.text.isEmpty || user == null) return;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
    final userName = userDoc.data()?['name'] ?? "User";

    await FirebaseFirestore.instance.collection('projects').doc(widget.projectId).collection('notes').add({
      'text': controller.text,
      'type': selectedType,
      'userId': user.uid,
      'userName': userName,
      'date': DateTime.now().toIso8601String(),
    });

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.scaffoldDeep,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Add Note", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              style: const TextStyle(color: Colors.white),
              maxLines: 3,
              decoration: InputDecoration(
                hintText: "Enter note...",
                hintStyle: const TextStyle(color: AppColors.textHint),
                filled: true,
                fillColor: AppColors.glass,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(color: AppColors.glass, borderRadius: BorderRadius.circular(14)),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: selectedType,
                  isExpanded: true,
                  dropdownColor: AppColors.scaffoldDeep,
                  items: types.map((type) {
                    return DropdownMenuItem(value: type, child: Text(type, style: const TextStyle(color: Colors.white)));
                  }).toList(),
                  onChanged: (value) => setState(() => selectedType = value!),
                ),
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(onPressed: addNote, child: const Text("Save Note")),
            ),
          ],
        ),
      ),
    );
  }
}