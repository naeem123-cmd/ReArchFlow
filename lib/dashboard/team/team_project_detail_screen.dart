
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class TeamProjectDetailScreen extends StatelessWidget {
  final String projectId;
  final Map<String, dynamic> projectData;

  const TeamProjectDetailScreen({
    super.key,
    required this.projectId,
    required this.projectData,
  });

  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _blue = Color(0xFF8AB8FF);

  String get _name =>
      (projectData['name'] ?? projectData['projectName'] ?? 'Untitled Project')
          .toString();

  String get _status =>
      (projectData['status'] ?? 'assigned').toString().toLowerCase();

  Color get _statusColor {
    switch (_status) {
      case 'completed':
        return _green;
      case 'in_progress':
        return _blue;
      case 'on_hold':
        return _gold;
      default:
        return const Color(0xFFC0A8E8);
    }
  }

  String get _statusLabel {
    switch (_status) {
      case 'assigned':
        return 'Assigned';
      case 'in_progress':
        return 'In Progress';
      case 'completed':
        return 'Completed';
      case 'on_hold':
        return 'On Hold';
      default:
        return _status.replaceAll('_', ' ');
    }
  }

  Future<void> _updateStatus(
      BuildContext context,
      String newStatus,
      ) async {
    try {
      await FirebaseFirestore.instance
          .collection('projects')
          .doc(projectId)
          .update({'status': newStatus});

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            newStatus == 'completed'
                ? 'Project marked as completed.'
                : 'Project status updated.',
          ),
          backgroundColor: AppColors.card,
          behavior: SnackBarBehavior.floating,
        ),
      );

      Navigator.of(context).pop();
    } catch (e) {
      debugPrint('Project status update error: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to update status. Please try again.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _confirmStatusUpdate(
      BuildContext context,
      String newStatus,
      ) async {
    final isCompleted = newStatus == 'completed';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        title: Text(
          isCompleted ? 'Complete project?' : 'Start project?',
          style: const TextStyle(
            color: _ivory,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: Text(
          isCompleted
              ? 'Confirm that this project is completed.'
              : 'Move this project to In Progress?',
          style: const TextStyle(
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: _muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: _gold,
              foregroundColor: Colors.black,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(isCompleted ? 'Complete' : 'Start'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      await _updateStatus(context, newStatus);
    }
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
                child: _header(context),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 30),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _projectCard(),
                    const SizedBox(height: 25),
                    _sectionTitle(
                      'Project information',
                      'Overview of your assigned project',
                    ),
                    const SizedBox(height: 13),
                    _infoCard(
                      icon: Icons.tag_rounded,
                      label: 'Project ID',
                      value: projectId,
                    ),
                    const SizedBox(height: 11),
                    _infoCard(
                      icon: Icons.person_outline_rounded,
                      label: 'Client',
                      value: (projectData['clientName'] ?? 'Not specified')
                          .toString(),
                    ),
                    const SizedBox(height: 11),
                    _infoCard(
                      icon: Icons.location_on_outlined,
                      label: 'Location',
                      value: (projectData['location'] ??
                          projectData['address'] ??
                          'Not specified')
                          .toString(),
                    ),
                    const SizedBox(height: 11),
                    _infoCard(
                      icon: Icons.calendar_month_outlined,
                      label: 'Deadline',
                      value: (projectData['deadline'] ??
                          projectData['endDate'] ??
                          'Not specified')
                          .toString(),
                    ),
                    const SizedBox(height: 25),
                    _sectionTitle(
                      'Project actions',
                      'Update the status as work progresses',
                    ),
                    const SizedBox(height: 13),
                    if (_status == 'assigned')
                      _actionButton(
                        label: 'Mark In Progress',
                        icon: Icons.play_arrow_rounded,
                        onPressed: () => _confirmStatusUpdate(
                          context,
                          'in_progress',
                        ),
                      ),
                    if (_status == 'in_progress')
                      _actionButton(
                        label: 'Mark Completed',
                        icon: Icons.check_circle_outline_rounded,
                        onPressed: () => _confirmStatusUpdate(
                          context,
                          'completed',
                        ),
                      ),
                    if (_status == 'completed')
                      _completedCard(),
                    if (_status == 'on_hold')
                      _infoNotice(
                        icon: Icons.pause_circle_outline_rounded,
                        message:
                        'This project is currently on hold. Contact your administrator for the next steps.',
                      ),
                    if (_status != 'assigned' &&
                        _status != 'in_progress' &&
                        _status != 'completed' &&
                        _status != 'on_hold')
                      _infoNotice(
                        icon: Icons.info_outline_rounded,
                        message:
                        'Current status: $_statusLabel. Contact your administrator if you need to change it.',
                      ),
                    const SizedBox(height: 18),
                    const Text(
                      'Status updates are saved to your project in Firestore.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10,
                        height: 1.5,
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

  Widget _header(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 13, 18, 19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF22201B),
            Color(0xFF151719),
          ],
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
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: const Icon(
                  Icons.arrow_back_rounded,
                  color: _ivory,
                ),
              ),
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TEAM WORKSPACE',
                  style: TextStyle(
                    color: _gold,
                    fontSize: 9,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Project Details',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.apartment_rounded,
              color: _gold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _projectCard() {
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
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: _statusColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: _statusColor.withValues(alpha: 0.28),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.circle,
                  color: _statusColor,
                  size: 7,
                ),
                const SizedBox(width: 7),
                Text(
                  _statusLabel,
                  style: TextStyle(
                    color: _statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'YOUR ASSIGNED PROJECT',
            style: TextStyle(
              color: _muted,
              fontSize: 9,
              letterSpacing: 1.4,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            _name,
            style: const TextStyle(
              color: _ivory,
              fontSize: 25,
              fontWeight: FontWeight.w900,
              height: 1.25,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Keep your project information updated and move the work forward one milestone at a time.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 20),
          Divider(
            color: Colors.white.withValues(alpha: 0.10),
            height: 1,
          ),
          const SizedBox(height: 15),
          const Row(
            children: [
              Icon(
                Icons.cloud_done_outlined,
                color: _green,
                size: 17,
              ),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Project information synced with Firestore',
                  style: TextStyle(
                    color: _ivory,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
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
            fontSize: 18,
            fontWeight: FontWeight.w900,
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

  Widget _infoCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Container(
            height: 43,
            width: 43,
            decoration: BoxDecoration(
              color: _gold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              icon,
              color: _gold,
              size: 21,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 10,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value.isEmpty ? 'Not specified' : value,
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon),
        label: Text(label),
        style: ElevatedButton.styleFrom(
          backgroundColor: _gold,
          foregroundColor: const Color(0xFF17130C),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }

  Widget _completedCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: _green.withValues(alpha: 0.25),
        ),
      ),
      child: const Row(
        children: [
          Icon(
            Icons.check_circle_rounded,
            color: _green,
            size: 25,
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              'Project completed successfully.',
              style: TextStyle(
                color: _ivory,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoNotice({
    required IconData icon,
    required String message,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _gold.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _gold.withValues(alpha: 0.20),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _gold, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: _ivory,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
