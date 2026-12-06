import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../projects/project_chat_screen.dart';

class AdminProjectDetailScreen extends StatelessWidget {
  final String projectId;

  const AdminProjectDetailScreen({
    super.key,
    required this.projectId,
  });

  static const Color _background = Color(0xFF0B0C0E);
  static const Color _surface = Color(0xFF181A1E);
  static const Color _surfaceLight = Color(0xFF22252B);
  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _blue = Color(0xFF8AB8FF);
  static const Color _red = Color(0xFFFF777F);

  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  String _normaliseStatus(dynamic value) {
    final status = (value ?? '').toString().trim().toLowerCase();

    switch (status) {
      case 'completed':
        return 'Completed';
      case 'on hold':
      case 'on_hold':
      case 'onhold':
        return 'On Hold';
      case 'in progress':
      case 'in_progress':
      case 'inprogress':
        return 'In Progress';
      case 'pending':
        return 'Pending';
      default:
        return 'In Progress';
    }
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Completed':
        return _green;
      case 'On Hold':
        return _gold;
      case 'Pending':
        return _muted;
      default:
        return _blue;
    }
  }

  int _statusProgress(String status) {
    switch (status) {
      case 'Completed':
        return 100;
      case 'On Hold':
        return 30;
      case 'Pending':
        return 0;
      default:
        return 50;
    }
  }

  String _formatDate(dynamic value) {
    DateTime? date;

    if (value is Timestamp) {
      date = value.toDate();
    } else if (value is DateTime) {
      date = value;
    }

    if (date == null) return 'Not available';

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  List<String> _getTeamIds(Map<String, dynamic> data) {
    final result = <String>[];

    final rawTeamIds = data['teamIds'];

    if (rawTeamIds is List) {
      for (final value in rawTeamIds) {
        if (value != null && value.toString().trim().isNotEmpty) {
          result.add(value.toString().trim());
        }
      }
    }

    // Support older project documents that use teamId.
    final singleTeamId = data['teamId'];

    if (singleTeamId != null &&
        singleTeamId.toString().trim().isNotEmpty) {
      result.add(singleTeamId.toString().trim());
    }

    return result.toSet().toList();
  }

  String _getProfileName(Map<String, dynamic> data) {
    final fullName = data['fullName']?.toString().trim();

    if (fullName != null && fullName.isNotEmpty) {
      return fullName;
    }

    final name = data['name']?.toString().trim();

    if (name != null && name.isNotEmpty) {
      return name;
    }

    final firstName = data['firstName']?.toString().trim() ?? '';
    final lastName = data['lastName']?.toString().trim() ?? '';
    final combined = '$firstName $lastName'.trim();

    if (combined.isNotEmpty) return combined;

    final email = data['email']?.toString().trim();

    if (email != null && email.isNotEmpty) {
      return email;
    }

    return 'Name not available';
  }

  Widget _panel({
    required Widget child,
    EdgeInsetsGeometry padding = const EdgeInsets.all(20),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white.withOpacity(0.075)),
      ),
      child: child,
    );
  }

  Widget _sectionHeading(String title, {String? subtitle}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _ivory,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
          Text(
            subtitle,
            style: const TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
        ],
      ],
    );
  }

  Widget _profileTile({
    required String uid,
    required String role,
  }) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: _db.collection('users').doc(uid).get(),
      builder: (context, snapshot) {
        var displayName = 'Name not available';
        var email = '';

        if (snapshot.hasData && snapshot.data!.exists) {
          final profile = snapshot.data!.data();

          if (profile != null) {
            displayName = _getProfileName(profile);
            email = profile['email']?.toString().trim() ?? '';
          }
        } else if (snapshot.hasError) {
          displayName = 'Unable to load profile';
        } else if (snapshot.connectionState != ConnectionState.done) {
          displayName = 'Loading profile...';
        } else {
          displayName = 'Profile not found';
        }

        return Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: _surfaceLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: _gold.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  role == 'Client'
                      ? Icons.person_outline_rounded
                      : Icons.engineering_outlined,
                  color: _gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      role.toUpperCase(),
                      style: const TextStyle(
                        color: _gold,
                        fontSize: 10,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      displayName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: _ivory,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        email,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _updateStatus(
      BuildContext context,
      String status,
      ) async {
    try {
      await _db.collection('projects').doc(projectId).update({
        'status': status,
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Project status updated to $status'),
          backgroundColor: const Color(0xFF245B48),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Status update failed: $error'),
          backgroundColor: const Color(0xFF7A3038),
        ),
      );
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _surface,
          title: const Text(
            'Delete project?',
            style: TextStyle(color: _ivory),
          ),
          content: const Text(
            'This will delete the project document. '
                'Related chats, files and other records may remain. '
                'This action cannot be undone from this screen.',
            style: TextStyle(color: _muted, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text(
                'CANCEL',
                style: TextStyle(color: _ivory),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: _red,
                foregroundColor: Colors.black,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('DELETE'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await _db.collection('projects').doc(projectId).delete();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Project document deleted.')),
      );

      Navigator.of(context).pop();
    } catch (error) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $error'),
          backgroundColor: const Color(0xFF7A3038),
        ),
      );
    }
  }

  void _openChat(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProjectChatScreen(projectId: projectId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: _ivory),
        ),
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PROJECT OVERVIEW',
              style: TextStyle(
                color: _gold,
                fontSize: 10,
                letterSpacing: 2,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Project Details',
              style: TextStyle(
                color: _ivory,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: _db.collection('projects').doc(projectId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _gold),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.cloud_off_rounded,
                      size: 42,
                      color: _red,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load project',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _muted),
                    ),
                  ],
                ),
              ),
            );
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Project not found.',
                style: TextStyle(color: _ivory),
              ),
            );
          }

          final data = snapshot.data!.data() ?? <String, dynamic>{};
          final name = data['name']?.toString().trim().isNotEmpty == true
              ? data['name'].toString().trim()
              : 'Untitled Project';

          final status = _normaliseStatus(data['status']);
          final statusColor = _statusColor(status);
          final progress = _statusProgress(status);
          final clientId = data['clientId']?.toString().trim() ?? '';
          final teamIds = _getTeamIds(data);

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                // Hero / project identity
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF302A20),
                        Color(0xFF1B1C1F),
                        Color(0xFF181A1E),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: _gold.withOpacity(0.28),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: _gold.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: const Icon(
                              Icons.apartment_rounded,
                              color: _gold,
                              size: 26,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 11,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: statusColor.withOpacity(0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: statusColor,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  status,
                                  style: TextStyle(
                                    color: statusColor,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 22),
                      Text(
                        name,
                        style: const TextStyle(
                          color: _ivory,
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Project ID: $projectId',
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: _heroDate(
                              'CREATED',
                              _formatDate(data['createdAt']),
                              Icons.calendar_today_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: _heroDate(
                              'LAST ACTIVITY',
                              _formatDate(data['lastMessageTime']),
                              Icons.history_rounded,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Progress
                _panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading(
                        'Project progress',
                        subtitle: 'Current progress indicator based on status',
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$progress%',
                            style: const TextStyle(
                              color: _gold,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 10,
                              letterSpacing: 1,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: progress / 100,
                          minHeight: 9,
                          backgroundColor: Colors.white.withOpacity(0.09),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            _gold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 22),
                      const Text(
                        'UPDATE PROJECT STATUS',
                        style: TextStyle(
                          color: _muted,
                          fontSize: 10,
                          letterSpacing: 1.3,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        value: status,
                        dropdownColor: _surfaceLight,
                        style: const TextStyle(
                          color: _ivory,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: _surfaceLight,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Pending',
                            child: Text('Pending'),
                          ),
                          DropdownMenuItem(
                            value: 'In Progress',
                            child: Text('In Progress'),
                          ),
                          DropdownMenuItem(
                            value: 'On Hold',
                            child: Text('On Hold'),
                          ),
                          DropdownMenuItem(
                            value: 'Completed',
                            child: Text('Completed'),
                          ),
                        ],
                        onChanged: (value) {
                          if (value != null) {
                            _updateStatus(context, value);
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Client and team profiles
                _sectionHeading(
                  'Project team',
                  subtitle: 'Client and assigned team member profiles',
                ),

                if (clientId.isNotEmpty)
                  _profileTile(uid: clientId, role: 'Client')
                else
                  _emptyProfile('No client assigned'),

                if (teamIds.isEmpty)
                  _emptyProfile('No team members assigned')
                else
                  ...teamIds.map(
                        (uid) => _profileTile(
                      uid: uid,
                      role: 'Team Member',
                    ),
                  ),

                const SizedBox(height: 26),

                // Standout quick action
                _panel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _sectionHeading(
                        'Project communication',
                        subtitle: 'Open the existing project conversation',
                      ),
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        height: 54,
                        child: FilledButton.icon(
                          onPressed: () => _openChat(context),
                          style: FilledButton.styleFrom(
                            backgroundColor: _gold,
                            foregroundColor: const Color(0xFF17130C),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(15),
                            ),
                          ),
                          icon: const Icon(Icons.forum_rounded),
                          label: const Text(
                            'OPEN PROJECT CHAT',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Destructive action
                OutlinedButton.icon(
                  onPressed: () => _confirmDelete(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _red,
                    side: BorderSide(color: _red.withOpacity(0.55)),
                    minimumSize: const Size(double.infinity, 52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text(
                    'DELETE PROJECT',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Deleting removes the project document only. '
                      'Associated records may need separate cleanup.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: _muted,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _heroDate(String label, String date, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _gold, size: 16),
          const SizedBox(height: 10),
          Text(
            label,
            style: const TextStyle(
              color: _muted,
              fontSize: 9,
              letterSpacing: 0.7,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            date,
            style: const TextStyle(
              color: _ivory,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyProfile(String message) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Text(
        message,
        style: const TextStyle(color: _muted, fontSize: 13),
      ),
    );
  }
}