
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'project_chat_screen.dart';
import 'project_tasks_screen.dart';
import 'project_media_screen.dart';
import 'project_activity_screen.dart';
import 'project_media_upload_screen.dart';
import 'notes_screen.dart';

import '../ai/ai_assistant_screen.dart';
import '../ai/ai_hub_screen.dart';
import '../company/bulk_upload_screen.dart';
import '../company/company_files_screen.dart';
import '../widgets/work_log_widget.dart';
import '../theme/app_colors.dart';

class ProjectDetailScreen extends StatelessWidget {
  final String projectId;
  final String projectName;
  final String status;

  const ProjectDetailScreen({
    super.key,
    required this.projectId,
    required this.projectName,
    required this.status,
  });

  void _open(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => screen,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: SafeArea(
        bottom: true,
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _buildHeader(context),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _sectionTitle('PROJECT OVERVIEW'),
                  const SizedBox(height: 14),
                  _buildProgressCard(),
                  const SizedBox(height: 26),

                  _sectionTitle('PROJECT WORKSPACE'),
                  const SizedBox(height: 14),

                  _buildFeatureTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: 'Project Chat',
                    subtitle: 'Messages and project discussions',
                    color: AppColors.glowBlue,
                    onTap: () => _open(
                      context,
                      ProjectChatScreen(projectId: projectId),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.task_alt_rounded,
                    title: 'Tasks & Assignments',
                    subtitle: 'Review project tasks and progress',
                    color: AppColors.success,
                    onTap: () => _open(
                      context,
                      ProjectTasksScreen(
                        projectId: projectId,
                        role: 'team',
                      ),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.note_alt_outlined,
                    title: 'Notes & Discussion',
                    subtitle: 'Project notes and shared information',
                    color: AppColors.glowPurple,
                    onTap: () => _open(
                      context,
                      NotesScreen(projectId: projectId),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.work_history_outlined,
                    title: 'Daily Work Log',
                    subtitle: 'Record and review work activities',
                    color: AppColors.warning,
                    onTap: () => _open(
                      context,
                      Scaffold(
                        backgroundColor: AppColors.scaffold,
                        appBar: AppBar(
                          backgroundColor: AppColors.scaffold,
                          foregroundColor: AppColors.textPrimary,
                          title: const Text('Daily Work Log'),
                        ),
                        body: SafeArea(
                          child: WorkLogWidget(
                            projectId: projectId,
                            userId: 'tempUserId',
                            userName: 'User',
                            role: 'team',
                          ),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  _sectionTitle('FILES & DOCUMENTS'),
                  const SizedBox(height: 14),

                  _buildFeatureTile(
                    icon: Icons.folder_outlined,
                    title: 'Project Media',
                    subtitle: 'View project files and media',
                    color: AppColors.glowBlue,
                    onTap: () => _open(
                      context,
                      ProjectMediaScreen(projectId: projectId),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.cloud_upload_outlined,
                    title: 'Upload Media',
                    subtitle: 'Add project photos and files',
                    color: AppColors.success,
                    onTap: () => _open(
                      context,
                      ProjectMediaUploadScreen(
                        projectId: projectId,
                      ),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.drive_folder_upload_outlined,
                    title: 'Bulk File Upload',
                    subtitle: 'Upload multiple project documents',
                    color: AppColors.warning,
                    onTap: () => _open(
                      context,
                      const BulkUploadScreen(),
                    ),
                  ),

                  _buildFeatureTile(
                    icon: Icons.folder_open_outlined,
                    title: 'Project Documents',
                    subtitle: 'Access shared project files',
                    color: AppColors.glowPurple,
                    onTap: () => _open(
                      context,
                      CompanyFilesScreen(
                        projectId: projectId,
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),
                  _sectionTitle('TOOLS & ACTIVITY'),
                  const SizedBox(height: 14),

                  _buildFeatureTile(
                    icon: Icons.timeline_rounded,
                    title: 'Activity Timeline',
                    subtitle: 'Follow recent project updates',
                    color: AppColors.success,
                    onTap: () => _open(
                      context,
                      ProjectActivityScreen(
                        projectId: projectId,
                      ),
                    ),
                  ),

                  // ReArch AI Hub
                  _buildFeatureTile(
                    icon: Icons.auto_awesome_rounded,
                    title: 'ReArch AI Hub',
                    subtitle:
                    'AI assistant, project summary and task planning',
                    color: AppColors.primary,
                    onTap: () => _open(
                      context,
                      AIHubScreen(
                        projectId: projectId,
                        projectName: projectName,
                      ),
                    ),
                  ),

                  // Existing AI Assistant is preserved.
                  _buildFeatureTile(
                    icon: Icons.smart_toy_outlined,
                    title: 'AI Assistant',
                    subtitle: 'Open the project AI assistant directly',
                    color: AppColors.primary,
                    onTap: () => _open(
                      context,
                      AIAssistantScreen(
                        projectId: projectId,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Center(
                    child: Text(
                      'REARCHFLOW  •  PROJECT WORKSPACE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color:
                        AppColors.textHint.withValues(alpha: 0.75),
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.3,
                      ),
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF29251D),
            Color(0xFF17191C),
            AppColors.scaffold,
          ],
        ),
        border: Border(
          bottom: BorderSide(
            color: AppColors.glassBorder,
            width: 0.7,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => Navigator.maybePop(context),
                  child: Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: AppColors.glassBorder,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: AppColors.textPrimary,
                      size: 18,
                    ),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.architecture_rounded,
                      color: AppColors.primary,
                      size: 16,
                    ),
                    SizedBox(width: 7),
                    Text(
                      'PROJECT',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 28),

          const Text(
            'PROJECT WORKSPACE',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),

          const SizedBox(height: 10),

          Text(
            projectName,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 27,
              fontWeight: FontWeight.w800,
              height: 1.2,
              letterSpacing: -0.5,
            ),
          ),

          const SizedBox(height: 14),

          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColors.glassBorder,
                  ),
                ),
                child: Text(
                  'Status: $status',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.textHint,
                size: 15,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Your project tools, tasks and documents in one place.',
                  style: TextStyle(
                    color:
                    AppColors.textSecondary.withValues(alpha: 0.9),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .collection('tasks')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _surface(
            child: const Row(
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.warning,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Project progress could not be loaded.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return _surface(
            child: const Center(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: CircularProgressIndicator(
                  color: AppColors.primary,
                  strokeWidth: 2,
                ),
              ),
            ),
          );
        }

        final tasks = snapshot.data?.docs ?? <QueryDocumentSnapshot<
            Map<String, dynamic>>>[];

        final total = tasks.length;

        final completed = tasks.where((task) {
          final status =
          (task.data()['status'] ?? '').toString().toLowerCase().trim();
          return status == 'completed';
        }).length;

        final progress = total == 0 ? 0.0 : completed / total;

        return _surface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    height: 44,
                    width: 44,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.insights_rounded,
                      color: AppColors.primary,
                      size: 23,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Task Progress',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'Based on completed project tasks',
                          style: TextStyle(
                            color: AppColors.textHint,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 23),

              ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 8,
                  backgroundColor: AppColors.divider,
                  color: AppColors.primary,
                ),
              ),

              const SizedBox(height: 17),

              Row(
                children: [
                  Expanded(
                    child: _statItem(
                      label: 'TOTAL TASKS',
                      value: '$total',
                      icon: Icons.list_alt_rounded,
                    ),
                  ),
                  Container(
                    height: 34,
                    width: 1,
                    color: AppColors.glassBorder,
                  ),
                  Expanded(
                    child: _statItem(
                      label: 'COMPLETED',
                      value: '$completed',
                      icon: Icons.check_circle_outline_rounded,
                    ),
                  ),
                  Container(
                    height: 34,
                    width: 1,
                    color: AppColors.glassBorder,
                  ),
                  Expanded(
                    child: _statItem(
                      label: 'REMAINING',
                      value: '${total - completed}',
                      icon: Icons.pending_actions_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statItem({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 7),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 18,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 8,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: AppColors.textHint,
        fontSize: 10,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildFeatureTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: AppColors.glassBorder,
                width: 0.8,
              ),
            ),
            child: Row(
              children: [
                Container(
                  height: 47,
                  width: 47,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.11),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: color.withValues(alpha: 0.17),
                    ),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: AppColors.textHint,
                          fontSize: 10,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  color: AppColors.textHint,
                  size: 14,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _surface({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: AppColors.glassBorder,
          width: 0.8,
        ),
      ),
      child: child,
    );
  }
}
