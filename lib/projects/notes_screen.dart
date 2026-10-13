// PROJECT NOTES — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/activity_service.dart';
import '../theme/app_colors.dart';

class NotesScreen extends StatefulWidget {
  final String projectId;

  const NotesScreen({super.key, required this.projectId});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _controller = TextEditingController();
  final user = FirebaseAuth.instance.currentUser!;

  Future<void> addNote() async {
    if (_controller.text.trim().isEmpty) return;

    final text = _controller.text.trim();

    await FirebaseFirestore.instance
        .collection('projects')
        .doc(widget.projectId)
        .collection('notes')
        .add({
      'text': text,
      'userId': user.uid,
      'userEmail': user.email,
      'createdAt': Timestamp.now(),
    });

    await ActivityService.logActivity(
      projectId: widget.projectId,
      action: "Note added: $text",
    );

    _controller.clear();
  }

  String formatTime(Timestamp? t) {
    if (t == null) return "";
    final d = t.toDate();
    return "${d.day}/${d.month}  ${d.hour}:${d.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text("Project Notes", style: TextStyle(color: AppColors.primary)),
        backgroundColor: Colors.transparent,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('projects')
                  .doc(widget.projectId)
                  .collection('notes')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }

                final notes = snapshot.data!.docs;

                if (notes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.sticky_note_2_outlined,
                            size: 56, color: Colors.white.withOpacity(0.2)),
                        const SizedBox(height: 12),
                        const Text("No notes yet", style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: notes.length,
                  itemBuilder: (_, i) {
                    final data = notes[i].data();
                    final isMe = data['userId'] == user.uid;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isMe ? AppColors.primary.withOpacity(0.12) : AppColors.glass,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: isMe ? AppColors.primary.withOpacity(0.3) : AppColors.glassBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['text'] ?? "", style: const TextStyle(color: Colors.white)),
                          const SizedBox(height: 8),
                          Text(
                            "${data['userEmail'] ?? ""} · ${formatTime(data['createdAt'])}",
                            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),

          /// INPUT
          Container(
            padding: EdgeInsets.only(
              left: 10,
              right: 6,
              bottom: MediaQuery.of(context).viewInsets.bottom + 8,
              top: 8,
            ),
            decoration: BoxDecoration(
              color: AppColors.scaffoldDeep,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "Write a note...",
                      hintStyle: TextStyle(color: AppColors.textHint),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                Container(
                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                  child: IconButton(
                    icon: const Icon(Icons.send_rounded, color: Colors.black, size: 20),
                    onPressed: addNote,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}