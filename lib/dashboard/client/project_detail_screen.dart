
import 'package:flutter/material.dart';

import '../../ai/ai_hub_screen.dart';
import '../../projects/project_chat_screen.dart';
import '../../projects/project_tasks_screen.dart';
import '../../projects/project_media_screen.dart';
import '../../projects/project_activity_screen.dart';
import '../../features/vastu_ai/vastu_input_screen.dart';
import '../../theme/app_colors.dart';
import '../../utils/animated_route.dart';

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

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);

  Color get _statusColor {
    switch (status.trim().toLowerCase()) {
      case 'completed':
        return const Color(0xFF67D6A4);
      case 'in progress':
      case 'in_progress':
      case 'active':
        return const Color(0xFF8AB8FF);
      case 'on hold':
      case 'on_hold':
        return _gold;
      case 'pending':
        return const Color(0xFFC0A8E8);
      default:
        return _muted;
    }
  }

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      SlideFadeRoute(page: page),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0B0D0F),
              Color(0xFF111315),
              Color(0xFF0B0D0F),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(context),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildProjectCard(),
                    const SizedBox(height: 27),

                    _sectionTitle(
                      'Project workspace',
                      'Everything related to your project',
                    ),

                    const SizedBox(height: 15),

                    // PROJECT CHAT
                    _buildAction(
                      icon: Icons.chat_bubble_outline_rounded,
                      title: 'Project Chat',
                      subtitle:
                      'Discuss updates with your project team',
                      color: const Color(0xFF8AB8FF),
                      onTap: () => _open(
                        context,
                        ProjectChatScreen(
                          projectId: projectId,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // TASKS AND PROGRESS
                    _buildAction(
                      icon: Icons.task_alt_rounded,
                      title: 'Tasks & Progress',
                      subtitle:
                      'View project tasks and their status',
                      color: const Color(0xFF67D6A4),
                      onTap: () => _open(
                        context,
                        ProjectTasksScreen(
                          projectId: projectId,
                          role: 'client',
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // DRAWINGS AND MEDIA
                    _buildAction(
                      icon: Icons.folder_open_rounded,
                      title: 'Drawings & Media',
                      subtitle:
                      'Access project drawings and shared files',
                      color: _gold,
                      onTap: () => _open(
                        context,
                        ProjectMediaScreen(
                          projectId: projectId,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // ACTIVITY TIMELINE
                    _buildAction(
                      icon: Icons.timeline_rounded,
                      title: 'Activity Timeline',
                      subtitle:
                      'Review project activity and updates',
                      color: const Color(0xFFC0A8E8),
                      onTap: () => _open(
                        context,
                        ProjectActivityScreen(
                          projectId: projectId,
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    // NEW: AI PROJECT ASSISTANT
                    _buildAction(
                      icon: Icons.auto_awesome_rounded,
                      title: 'AI Project Assistant',
                      subtitle:
                      'Get project summaries, task planning '
                          'and meeting-note assistance',
                      color: _gold,
                      onTap: () => _open(
                        context,
                        AIHubScreen(
                          projectId: projectId,
                          projectName: projectName,
                        ),
                      ),
                    ),

                    const SizedBox(height: 27),

                    // DESIGN TOOLS
                    _sectionTitle(
                      'Design tools',
                      'Explore your architectural concept',
                    ),

                    const SizedBox(height: 15),

                    _buildVastuCard(context),

                    const SizedBox(height: 20),

                    const Center(
                      child: Text(
                        'ReArchFlow • Project Workspace',
                        style: TextStyle(
                          color: AppColors.textHint,
                          fontSize: 10,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF22201B),
            Color(0xFF151719),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border(
          bottom: BorderSide(
            color: _gold.withValues(alpha: 0.22),
          ),
        ),
      ),
      child: Row(
        children: [
          Material(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => Navigator.maybePop(context),
              child: Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.glassBorder,
                  ),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: _ivory,
                ),
              ),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'PROJECT DETAILS',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 9,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  projectName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            height: 42,
            width: 42,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: _gold,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProjectCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF302A20),
            Color(0xFF1C1D1F),
            Color(0xFF17191C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: _gold.withValues(alpha: 0.27),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: _statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(
                    color: _statusColor.withValues(alpha: 0.30),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      size: 7,
                      color: _statusColor,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      status.isEmpty
                          ? 'Status unavailable'
                          : status,
                      style: TextStyle(
                        color: _statusColor,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              const Icon(
                Icons.verified_outlined,
                color: _gold,
                size: 21,
              ),
            ],
          ),

          const SizedBox(height: 23),

          const Text(
            'Your project',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
            ),
          ),

          const SizedBox(height: 7),

          Text(
            projectName,
            style: const TextStyle(
              color: _ivory,
              fontSize: 24,
              height: 1.25,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.6,
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Your project information, team communication '
                'and shared resources in one workspace.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.65,
            ),
          ),

          const SizedBox(height: 19),

          Divider(
            color: Colors.white.withValues(alpha: 0.10),
            height: 1,
          ),

          const SizedBox(height: 14),

          Row(
            children: [
              const Icon(
                Icons.tag_rounded,
                color: _gold,
                size: 17,
              ),

              const SizedBox(width: 7),

              const Text(
                'Project reference',
                style: TextStyle(
                  color: _muted,
                  fontSize: 11,
                ),
              ),

              const Spacer(),

              Flexible(
                child: Text(
                  projectId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ivory,
            fontSize: 19,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          subtitle,
          style: const TextStyle(
            color: _muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: const Color(0xFF181A1E),
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        borderRadius: BorderRadius.circular(19),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 49,
                width: 49,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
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
                        color: _ivory,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 5),

                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              Icon(
                Icons.arrow_forward_ios_rounded,
                color: color,
                size: 15,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVastuCard(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(21),
      child: InkWell(
        borderRadius: BorderRadius.circular(21),
        onTap: () => _open(
          context,
          const VastuInputScreen(),
        ),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(21),
            gradient: LinearGradient(
              colors: [
                _gold.withValues(alpha: 0.12),
                AppColors.card,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: Border.all(
              color: _gold.withValues(alpha: 0.22),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 52,
                width: 52,
                decoration: BoxDecoration(
                  color: _gold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(
                  Icons.architecture_rounded,
                  color: _gold,
                  size: 26,
                ),
              ),

              const SizedBox(width: 14),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Vastu Floor Plan',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    SizedBox(height: 6),

                    Text(
                      'Explore the floor-plan design tool',
                      style: TextStyle(
                        color: _muted,
                        fontSize: 11,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.arrow_forward_rounded,
                color: _gold,
                size: 21,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
