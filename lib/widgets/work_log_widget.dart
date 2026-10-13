// WORK LOG WIDGET — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../services/work_log_service.dart';
import '../theme/app_colors.dart';
import 'glass_card.dart';

class WorkLogWidget extends StatefulWidget {
  final String projectId;
  final String userId;
  final String userName;
  final String role;

  const WorkLogWidget({
    super.key,
    required this.projectId,
    required this.userId,
    required this.userName,
    required this.role,
  });

  @override
  State<WorkLogWidget> createState() => _WorkLogWidgetState();
}

class _WorkLogWidgetState extends State<WorkLogWidget> {
  final TextEditingController _controller = TextEditingController();
  final WorkLogService _service = WorkLogService();

  double progress = 0;
  bool isLoading = false;

  Future<void> sendLog() async {
    if (_controller.text.trim().isEmpty) return;

    setState(() => isLoading = true);

    await _service.addWorkLog(
      projectId: widget.projectId,
      userId: widget.userId,
      userName: widget.userName,
      role: widget.role,
      message: _controller.text.trim(),
      progress: progress.toInt(),
    );

    _controller.clear();

    setState(() {
      progress = 0;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: GlassCard(
            child: Column(
              children: [
                TextField(
                  controller: _controller,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "What did you work on today?",
                    hintStyle: TextStyle(color: AppColors.textHint),
                    border: InputBorder.none,
                  ),
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Text("Progress", style: TextStyle(color: AppColors.textSecondary)),
                    Expanded(
                      child: SliderTheme(
                        data: SliderThemeData(
                          activeTrackColor: AppColors.primary,
                          thumbColor: AppColors.primary,
                          inactiveTrackColor: Colors.white12,
                        ),
                        child: Slider(
                          value: progress,
                          min: 0,
                          max: 100,
                          divisions: 10,
                          label: "${progress.toInt()}%",
                          onChanged: (val) => setState(() => progress = val),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : sendLog,
                    child: isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                    )
                        : const Text("Submit Log"),
                  ),
                )
              ],
            ),
          ),
        ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: _service.getWorkLogs(widget.projectId),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              final logs = snapshot.data!.docs;

              if (logs.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.work_history_outlined, size: 48, color: Colors.white.withOpacity(0.2)),
                      const SizedBox(height: 10),
                      const Text("No work logs yet", style: TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final data = logs[index];
                  final progressVal = ((data['progress'] ?? 0) / 100).toDouble();

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: GlassCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(data['userName'] ?? '',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(data['message'] ?? '', style: const TextStyle(color: AppColors.textSecondary)),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: progressVal,
                              minHeight: 6,
                              backgroundColor: Colors.white12,
                              color: AppColors.primary,
                            ),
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
    );
  }
}