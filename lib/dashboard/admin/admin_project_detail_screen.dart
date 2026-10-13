// ⚠️ DUPLICATE CLASS NAME WARNING — see chat explanation.
// This is the SECOND "AdminProjectDetailScreen" you sent (status dropdown +
// delete project + client/team info). Saved under a different filename so it
// doesn't collide with the other admin_project_detail_screen.dart already
// themed earlier. Check which one your admin_dashboard.dart actually
// imports/uses, keep that one, delete the other, and rename this file back
// to admin_project_detail_screen.dart if this is the one you're keeping.

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../projects/project_chat_screen.dart';

import '../../theme/app_colors.dart';
import '../../widgets/glass_card.dart';

class AdminProjectDetailScreen extends StatelessWidget {
  final String projectId;

  const AdminProjectDetailScreen({super.key, required this.projectId});

  String formatDate(Timestamp? timestamp) {
    if (timestamp == null) return "-";
    final date = timestamp.toDate();
    return "${date.day}/${date.month}/${date.year}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text("Project Details", style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('projects').doc(projectId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;

          final name = data['name'] ?? "";
          final rawStatus = data['status'] ?? "In Progress";
          final clientId = data['clientId'];
          final teamIds = List<String>.from(data['teamIds'] ?? []);
          final createdAt = data['createdAt'];
          final lastMessageTime = data['lastMessageTime'];

          String status;
          if (rawStatus == "In progress") {
            status = "In Progress";
          } else if (rawStatus == "on hold") {
            status = "On Hold";
          } else {
            status = rawStatus;
          }

          const statusOptions = ["In Progress", "On Hold", "Completed"];
          if (!statusOptions.contains(status)) status = "In Progress";

          int progress = 50;
          if (status == "Completed") progress = 100;
          if (status == "On Hold") progress = 30;

          Color statusColor = status == "Completed"
              ? AppColors.success
              : status == "On Hold"
              ? AppColors.warning
              : AppColors.info;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Text("Created: ${formatDate(createdAt)}", style: const TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 5),
                      Text("Last Activity: ${formatDate(lastMessageTime)}", style: const TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Status", style: TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: statusColor.withOpacity(0.4)),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            dropdownColor: AppColors.scaffoldDeep,
                            value: status,
                            isExpanded: true,
                            items: const [
                              DropdownMenuItem(value: "In Progress", child: Text("In Progress", style: TextStyle(color: Colors.white))),
                              DropdownMenuItem(value: "On Hold", child: Text("On Hold", style: TextStyle(color: Colors.white))),
                              DropdownMenuItem(value: "Completed", child: Text("Completed", style: TextStyle(color: Colors.white))),
                            ],
                            onChanged: (value) {
                              FirebaseFirestore.instance.collection('projects').doc(projectId).update({'status': value});
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress / 100,
                          backgroundColor: Colors.white12,
                          color: AppColors.primary,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text("$progress% Complete", style: const TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                GlassCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Client ID", style: TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      Text(clientId ?? "-", style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 16),
                      const Text("Team Members", style: TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 6),
                      ...teamIds.map((id) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(id, style: const TextStyle(color: Colors.white)),
                      )),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.black),
                    label: const Text("GO TO CHAT"),
                    onPressed: () {
                      Navigator.push(context, MaterialPageRoute(builder: (_) => ProjectChatScreen(projectId: projectId)));
                    },
                  ),
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.danger),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    label: const Text("DELETE PROJECT", style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      await FirebaseFirestore.instance.collection('projects').doc(projectId).delete();
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}