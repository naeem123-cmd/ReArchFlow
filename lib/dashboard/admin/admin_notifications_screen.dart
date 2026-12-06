
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminNotificationsScreen extends StatelessWidget {
  const AdminNotificationsScreen({super.key});

  String _text(dynamic value) => (value ?? '').toString().trim();

  DateTime? _date(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String _formatDate(dynamic value) {
    final date = _date(value);
    if (date == null) return 'Date unavailable';

    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1 && !difference.isNegative) {
      return 'Just now';
    }
    if (difference.inHours < 1 && !difference.isNegative) {
      return '${difference.inMinutes} min ago';
    }
    if (difference.inDays < 1 && !difference.isNegative) {
      return '${difference.inHours} hr ago';
    }
    if (difference.inDays < 7 && !difference.isNegative) {
      return '${difference.inDays} days ago';
    }

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    return '$day/$month/${date.year}';
  }

  bool _isRead(Map<String, dynamic> data) {
    return data['isRead'] == true || data['read'] == true;
  }

  Future<void> _markRead(
      BuildContext context,
      DocumentReference<Map<String, dynamic>> reference,
      Map<String, dynamic> data,
      ) async {
    if (_isRead(data)) return;

    try {
      await reference.update({
        'isRead': true,
        'read': true,
      });
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not update notification. Check Firestore permissions.',
          ),
        ),
      );
    }
  }

  Future<void> _markAllRead(
      BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) async {
    final unread = docs.where((doc) => !_isRead(doc.data())).toList();

    if (unread.isEmpty) return;

    try {
      final firestore = FirebaseFirestore.instance;

      for (var start = 0; start < unread.length; start += 400) {
        final batch = firestore.batch();
        final end = (start + 400 < unread.length)
            ? start + 400
            : unread.length;

        for (final doc in unread.sublist(start, end)) {
          batch.update(doc.reference, {
            'isRead': true,
            'read': true,
          });
        }

        await batch.commit();
      }
    } catch (_) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Unable to mark all notifications as read.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('notifications')
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData || snapshot.hasError) {
                return const SizedBox.shrink();
              }

              final docs = snapshot.data!.docs;
              final hasUnread = docs.any((doc) => !_isRead(doc.data()));

              if (!hasUnread) return const SizedBox.shrink();

              return TextButton(
                onPressed: () => _markAllRead(context, docs),
                child: const Text(
                  'Read all',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _state(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load notifications',
              subtitle:
              'Check your Firebase connection and notification permissions.',
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          final docs = [...snapshot.data!.docs];

          docs.sort((a, b) {
            final dateA = _date(
              a.data()['createdAt'] ?? a.data()['timestamp'],
            );
            final dateB = _date(
              b.data()['createdAt'] ?? b.data()['timestamp'],
            );

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;
            return dateB.compareTo(dateA);
          });

          final unreadCount =
              docs.where((doc) => !_isRead(doc.data())).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _summaryCard(
                total: docs.length,
                unread: unreadCount,
              ),
              const SizedBox(height: 25),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'RECENT ACTIVITY',
                      style: TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ),
                  Text(
                    '${docs.length} notifications',
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (docs.isEmpty)
                _state(
                  icon: Icons.notifications_none_rounded,
                  title: 'All quiet for now',
                  subtitle:
                  'New notifications will appear here when they are saved in Firebase.',
                )
              else
                ...docs.map((doc) {
                  final data = doc.data();
                  final title = _text(data['title']).isNotEmpty
                      ? _text(data['title'])
                      : 'Notification';

                  final message = _text(data['message']).isNotEmpty
                      ? _text(data['message'])
                      : _text(data['body']).isNotEmpty
                      ? _text(data['body'])
                      : 'No additional details';

                  final read = _isRead(data);
                  final type = _text(data['type']).toLowerCase();

                  final icon = type.contains('task')
                      ? Icons.task_alt_rounded
                      : type.contains('project')
                      ? Icons.apartment_rounded
                      : type.contains('attendance')
                      ? Icons.access_time_rounded
                      : Icons.notifications_active_outlined;

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: Material(
                      color: read
                          ? AppColors.card
                          : const Color(0xFF24221D),
                      borderRadius: BorderRadius.circular(18),
                      child: InkWell(
                        onTap: () => _markRead(
                          context,
                          doc.reference,
                          data,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        child: Container(
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: read
                                  ? AppColors.glassBorder
                                  : AppColors.primary.withValues(alpha: 0.45),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                height: 43,
                                width: 43,
                                decoration: BoxDecoration(
                                  color: AppColors.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  icon,
                                  color: AppColors.primary,
                                  size: 21,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            title,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                        if (!read) ...[
                                          const SizedBox(width: 7),
                                          Container(
                                            height: 7,
                                            width: 7,
                                            decoration: const BoxDecoration(
                                              color: AppColors.primary,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 7),
                                    Text(
                                      message,
                                      style: const TextStyle(
                                        color: AppColors.textSecondary,
                                        fontSize: 11,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      _formatDate(
                                        data['createdAt'] ??
                                            data['timestamp'],
                                      ),
                                      style: const TextStyle(
                                        color: AppColors.textHint,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Widget _summaryCard({
    required int total,
    required int unread,
  }) {
    return Container(
      padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF30291D),
            Color(0xFF191B1E),
          ],
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(
                Icons.notifications_active_rounded,
                color: AppColors.primary,
                size: 25,
              ),
              SizedBox(width: 10),
              Text(
                'REARCHFLOW ALERTS',
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
          const SizedBox(height: 19),
          const Text(
            'Stay in the loop.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Important updates from your projects and team.',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _stat(
                  value: '$total',
                  label: 'TOTAL',
                ),
              ),
              Container(
                height: 38,
                width: 1,
                color: AppColors.glassBorder,
              ),
              Expanded(
                child: _stat(
                  value: '$unread',
                  label: 'UNREAD',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _stat({
    required String value,
    required String label,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 27,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _state({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.glassBorder,
        ),
      ),
      child: Column(
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 39,
          ),
          const SizedBox(height: 13),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
