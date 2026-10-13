// TASK CARD — themed, logic unchanged

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';
import 'status_chip.dart';

class TaskCard extends StatelessWidget {
  final Map<String, dynamic> task;

  const TaskCard({super.key, required this.task});

  Color getPriorityColor(String priority) {
    switch (priority) {
      case "High":
        return AppColors.danger;
      case "Medium":
        return AppColors.warning;
      default:
        return AppColors.success;
    }
  }

  bool isOverdue() {
    if (task['deadline'] == null) return false;
    DateTime deadline = DateTime.parse(task['deadline']);
    return deadline.isBefore(DateTime.now()) && task['status'] != "Completed";
  }

  @override
  Widget build(BuildContext context) {
    String title = task['title'] ?? "";
    String status = task['status'] ?? "In Progress";
    String priority = task['priority'] ?? "Low";

    DateTime deadline = task['deadline'] != null ? DateTime.parse(task['deadline']) : DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 10),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
                StatusChip(label: status, color: status == "Completed" ? AppColors.success : AppColors.primary),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.event_outlined, size: 14, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text("Deadline: ${deadline.toString().split(" ")[0]}",
                    style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              "Priority: $priority",
              style: TextStyle(color: getPriorityColor(priority), fontSize: 12, fontWeight: FontWeight.w600),
            ),
            if (isOverdue()) ...[
              const SizedBox(height: 8),
              Row(
                children: const [
                  Icon(Icons.warning_amber_rounded, color: AppColors.danger, size: 16),
                  SizedBox(width: 4),
                  Text("Overdue", style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.bold, fontSize: 12)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}