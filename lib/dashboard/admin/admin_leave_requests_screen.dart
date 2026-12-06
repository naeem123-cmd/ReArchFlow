
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminLeaveRequestsScreen extends StatefulWidget {
  const AdminLeaveRequestsScreen({super.key});

  @override
  State<AdminLeaveRequestsScreen> createState() =>
      _AdminLeaveRequestsScreenState();
}

class _AdminLeaveRequestsScreenState
    extends State<AdminLeaveRequestsScreen> {
  String _filter = 'All';
  bool _processing = false;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const List<String> _filters = [
    'All',
    'Pending',
    'Approved',
    'Rejected',
  ];

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.success;
      case 'rejected':
        return AppColors.danger;
      default:
        return AppColors.warning;
    }
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      return '$day/$month/${date.year}';
    }

    if (value is DateTime) {
      final day = value.day.toString().padLeft(2, '0');
      final month = value.month.toString().padLeft(2, '0');
      return '$day/$month/${value.year}';
    }

    return 'Not available';
  }

  Future<bool> _verifyAdmin() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return false;

    final snapshot =
    await _firestore.collection('users').doc(user.uid).get();

    return snapshot.data()?['role'] == 'admin';
  }

  Future<void> _reviewRequest({
    required String requestId,
    required String status,
    required String currentStatus,
  }) async {
    if (_processing) return;

    if (currentStatus.toLowerCase() != 'pending') {
      _showMessage('This request has already been reviewed.');
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showMessage('Please log in again.');
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final isApproval = status == 'Approved';

        return AlertDialog(
          backgroundColor: AppColors.card,
          title: Text(
            isApproval ? 'Approve Leave?' : 'Reject Leave?',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            isApproval
                ? 'Are you sure you want to approve this leave request?'
                : 'Are you sure you want to reject this leave request?',
            style: const TextStyle(
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: isApproval
                    ? AppColors.success
                    : AppColors.danger,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: Text(isApproval ? 'Approve' : 'Reject'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _processing = true);

    try {
      final isAdmin = await _verifyAdmin();

      if (!isAdmin) {
        throw Exception('Only an Admin can review leave requests.');
      }

      final reference =
      _firestore.collection('leave_requests').doc(requestId);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(reference);

        if (!snapshot.exists) {
          throw Exception('Leave request no longer exists.');
        }

        final data = snapshot.data() as Map<String, dynamic>;
        final storedStatus =
        (data['status'] ?? '').toString();

        if (storedStatus != 'Pending') {
          throw Exception(
            'This request has already been reviewed.',
          );
        }

        transaction.update(reference, {
          'status': status,
          'reviewedBy': user.uid,
          'reviewedAt': FieldValue.serverTimestamp(),
          'adminRemark': '',
        });
      });

      if (mounted) {
        _showMessage(
          status == 'Approved'
              ? 'Leave request approved successfully.'
              : 'Leave request rejected successfully.',
        );
      }
    } catch (error) {
      if (mounted) {
        _showMessage(
          error.toString().replaceFirst('Exception: ', ''),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processing = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.card,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: AppColors.scaffold,
        body: Center(
          child: Text(
            'Please log in again.',
            style: TextStyle(color: AppColors.textPrimary),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Leave Management',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
            SizedBox(height: 3),
            Text(
              'Review team leave applications',
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _buildSummary(),
            _buildFilters(),
            Expanded(
              child: FutureBuilder<bool>(
                future: _verifyAdmin(),
                builder: (context, adminSnapshot) {
                  if (adminSnapshot.connectionState ==
                      ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }

                  if (adminSnapshot.hasError ||
                      adminSnapshot.data != true) {
                    return _emptyState(
                      icon: Icons.lock_outline_rounded,
                      title: 'Admin access required',
                      message:
                      'Only an authorised Admin can review leave requests.',
                    );
                  }

                  return _buildRequests();
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummary() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF25231E),
              Color(0xFF17191C),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.primary.withOpacity(0.28),
          ),
        ),
        child: const Row(
          children: [
            Icon(
              Icons.event_available_rounded,
              color: AppColors.primary,
              size: 31,
            ),
            SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Team Leave Requests',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Review applications and update their status.',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilters() {
    return SizedBox(
      height: 54,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 8,
        ),
        scrollDirection: Axis.horizontal,
        itemCount: _filters.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final value = _filters[index];
          final selected = _filter == value;

          return ChoiceChip(
            label: Text(value),
            selected: selected,
            onSelected: (_) {
              setState(() => _filter = value);
            },
            backgroundColor: AppColors.card,
            selectedColor: AppColors.primary,
            side: BorderSide(
              color: selected
                  ? AppColors.primary
                  : AppColors.glassBorder,
            ),
            labelStyle: TextStyle(
              color: selected
                  ? AppColors.scaffold
                  : AppColors.textSecondary,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
            showCheckmark: false,
          );
        },
      ),
    );
  }

  Widget _buildRequests() {
    return StreamBuilder<
        QuerySnapshot<Map<String, dynamic>>>(
      stream: _firestore
          .collection('leave_requests')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _emptyState(
            icon: Icons.cloud_off_rounded,
            title: 'Unable to load requests',
            message:
            'Check Firestore permissions and your connection.',
          );
        }

        if (snapshot.connectionState ==
            ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.primary,
            ),
          );
        }

        final documents =
            snapshot.data?.docs.toList() ?? [];

        documents.sort((a, b) {
          final aDate = a.data()['createdAt'];
          final bDate = b.data()['createdAt'];

          final aTime = aDate is Timestamp
              ? aDate.millisecondsSinceEpoch
              : 0;

          final bTime = bDate is Timestamp
              ? bDate.millisecondsSinceEpoch
              : 0;

          return bTime.compareTo(aTime);
        });

        final filtered = documents.where((doc) {
          final status =
          (doc.data()['status'] ?? 'Pending').toString();

          return _filter == 'All' || status == _filter;
        }).toList();

        if (filtered.isEmpty) {
          return _emptyState(
            icon: Icons.event_busy_rounded,
            title: 'No $_filter requests',
            message: _filter == 'Pending'
                ? 'There are no leave applications waiting for review.'
                : 'Leave applications will appear here when available.',
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: filtered.length,
          itemBuilder: (context, index) {
            final doc = filtered[index];
            return _requestCard(doc.id, doc.data());
          },
        );
      },
    );
  }

  Widget _requestCard(
      String requestId,
      Map<String, dynamic> data,
      ) {
    final name =
    (data['userName'] ?? 'Team Member').toString();

    final email =
    (data['userEmail'] ?? '').toString();

    final leaveType =
    (data['leaveType'] ?? 'Leave').toString();

    final reason =
    (data['reason'] ?? 'No reason provided').toString();

    final status =
    (data['status'] ?? 'Pending').toString();

    final remark =
    (data['adminRemark'] ?? '').toString();

    final days = data['totalDays'] ?? 0;

    final statusColor = _statusColor(status);
    final isPending = status == 'Pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.glassBorder.withOpacity(0.8),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        email,
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          _detailRow(
            Icons.category_outlined,
            'Leave type',
            leaveType,
          ),
          const SizedBox(height: 10),
          _detailRow(
            Icons.calendar_today_outlined,
            'Start date',
            _formatDate(data['startDate']),
          ),
          const SizedBox(height: 10),
          _detailRow(
            Icons.event_outlined,
            'End date',
            _formatDate(data['endDate']),
          ),
          const SizedBox(height: 10),
          _detailRow(
            Icons.timelapse_rounded,
            'Duration',
            '$days day(s)',
          ),
          const SizedBox(height: 15),
          const Text(
            'Reason',
            style: TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.scaffold,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              reason,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
          if (remark.trim().isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Admin remark: $remark',
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
          if (isPending) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _processing
                        ? null
                        : () => _reviewRequest(
                      requestId: requestId,
                      status: 'Rejected',
                      currentStatus: status,
                    ),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 17,
                    ),
                    label: const Text('Reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      side: BorderSide(
                        color: AppColors.danger.withOpacity(0.65),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _processing
                        ? null
                        : () => _reviewRequest(
                      requestId: requestId,
                      status: 'Approved',
                      currentStatus: status,
                    ),
                    icon: const Icon(
                      Icons.check_rounded,
                      size: 17,
                    ),
                    label: const Text('Approve'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: AppColors.scaffold,
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _detailRow(
      IconData icon,
      String label,
      String value,
      ) {
    return Row(
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.primary,
        ),
        const SizedBox(width: 9),
        SizedBox(
          width: 85,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 11,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 48,
              color: AppColors.textHint,
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
