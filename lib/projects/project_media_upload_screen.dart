import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../theme/app_colors.dart';

class ProjectMediaUploadScreen extends StatefulWidget {
  final String projectId;

  const ProjectMediaUploadScreen({super.key, required this.projectId});

  @override
  State<ProjectMediaUploadScreen> createState() => _ProjectMediaUploadScreenState();
}

class _ProjectMediaUploadScreenState extends State<ProjectMediaUploadScreen> {
  bool uploading = false;

  Future<void> pickAndUpload() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    final file = File(picked.path);
    setState(() => uploading = true);

    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child("project_files")
          .child(widget.projectId)
          .child(DateTime.now().millisecondsSinceEpoch.toString());

      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance
          .collection("projects")
          .doc(widget.projectId)
          .collection("files")
          .add({
        "fileName": "Site Image",
        "fileUrl": url,
        "uploadedBy": FirebaseAuth.instance.currentUser!.uid,
        "uploadedAt": Timestamp.now(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Uploaded successfully")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Upload failed: $e")),
        );
      }
    }

    if (mounted) setState(() => uploading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Upload Media",
            style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: Center(
        child: uploading
            ? const CircularProgressIndicator(color: AppColors.primary)
            : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_upload_outlined, size: 64, color: Colors.white.withOpacity(0.25)),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              icon: const Icon(Icons.upload_rounded, color: Colors.black),
              label: const Text("Upload Site Photo"),
              onPressed: pickAndUpload,
            ),
          ],
        ),
      ),
    );
  }
}