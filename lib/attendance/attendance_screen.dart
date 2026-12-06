
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'attendance_service.dart';
import '../theme/app_colors.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  final User user = FirebaseAuth.instance.currentUser!;
  final AttendanceService service = AttendanceService();

  late final AnimationController _controller;
  late final Animation<double> _fade;
  bool _isProcessing = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _fade = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatDate(DateTime date) {
    const months = [
      'January', 'February', 'March', 'April',
      'May', 'June', 'July', 'August',
      'September', 'October', 'November', 'December',
    ];

    const weekdays = [
      'Monday', 'Tuesday', 'Wednesday',
      'Thursday', 'Friday', 'Saturday', 'Sunday',
    ];

    return '${weekdays[date.weekday - 1]}, '
        '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _formatTime(dynamic value) {
    if (value == null || value is! Timestamp) return '--:--';

    final date = value.toDate();
    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$hour:$minute $period';
  }

  Future<void> _handleCheckIn() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      await service.checkIn(
        userId: user.uid,
        userName: user.email ?? 'User',
        role: 'team',
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-in request completed.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to check in: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  Future<void> _handleCheckOut() async {
    if (_isProcessing) return;

    setState(() => _isProcessing = true);

    try {
      await service.checkOut(userId: user.uid);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Check-out request completed.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to check out: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: StreamBuilder<DocumentSnapshot>(
        stream: service.getTodayAttendance(user.uid),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildErrorState(snapshot.error.toString());
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          Map<String, dynamic>? data;

          final document = snapshot.data!;
          if (document.exists && document.data() != null) {
            data = document.data() as Map<String, dynamic>;
          }

          final bool isCheckedIn = data != null;
          final bool isCheckedOut = data?['checkOut'] != null;

          final dynamic rawHours = data?['totalHours'] ?? 0;
          final double hours = rawHours is num
              ? rawHours.toDouble()
              : double.tryParse(rawHours.toString()) ?? 0;

          final Color statusColor = isCheckedOut
              ? AppColors.success
              : isCheckedIn
              ? AppColors.primary
              : AppColors.textSecondary;

          final String status = isCheckedOut
              ? 'Shift Completed'
              : isCheckedIn
              ? 'Currently Working'
              : 'Not Checked In';

          return FadeTransition(
            opacity: _fade,
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  _buildHeader(today),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _sectionTitle('TODAY AT A GLANCE'),
                          const SizedBox(height: 14),

                          _buildStatusCard(
                            status: status,
                            statusColor: statusColor,
                            hours: hours,
                            isCheckedIn: isCheckedIn,
                            isCheckedOut: isCheckedOut,
                          ),

                          const SizedBox(height: 22),

                          _sectionTitle('ATTENDANCE DETAILS'),
                          const SizedBox(height: 14),

                          Row(
                            children: [
                              Expanded(
                                child: _buildInfoCard(
                                  icon: Icons.login_rounded,
                                  title: 'Check In',
                                  value: _formatTime(data?['checkIn']),
                                  color: AppColors.success,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildInfoCard(
                                  icon: Icons.logout_rounded,
                                  title: 'Check Out',
                                  value: _formatTime(data?['checkOut']),
                                  color: AppColors.danger,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 12),

                          _buildHoursCard(hours),

                          const SizedBox(height: 24),

                          _sectionTitle('YOUR SHIFT'),
                          const SizedBox(height: 14),

                          _buildTimeline(
                            checkInTime: _formatTime(data?['checkIn']),
                            checkOutTime: _formatTime(data?['checkOut']),
                            isCheckedIn: isCheckedIn,
                            isCheckedOut: isCheckedOut,
                          ),

                          const SizedBox(height: 26),

                          Row(
                            children: [
                              Expanded(
                                child: _buildActionButton(
                                  label: 'Check In',
                                  icon: Icons.login_rounded,
                                  color: AppColors.success,
                                  foreground: Colors.black,
                                  enabled: !isCheckedIn,
                                  onPressed: _handleCheckIn,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildActionButton(
                                  label: 'Check Out',
                                  icon: Icons.logout_rounded,
                                  color: AppColors.danger,
                                  foreground: Colors.white,
                                  enabled: isCheckedIn && !isCheckedOut,
                                  onPressed: _handleCheckOut,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 14),

                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 15,
                                color: AppColors.textHint,
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Your attendance status updates automatically.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: AppColors.textHint,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(DateTime today) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 54, 22, 28),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF29251D),
            AppColors.scaffold,
          ],
        ),
        border: const Border(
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
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: const Icon(
                  Icons.access_time_filled_rounded,
                  color: AppColors.primary,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Attendance',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Track your workday',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.circle,
                      color: AppColors.primary,
                      size: 7,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'TODAY',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Text(
            _formatDate(today),
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            TimeOfDay.now().format(context),
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 30,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.6,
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
        fontSize: 11,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.5,
      ),
    );
  }

  Widget _buildStatusCard({
    required String status,
    required Color statusColor,
    required double hours,
    required bool isCheckedIn,
    required bool isCheckedOut,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF22201B),
            Color(0xFF17191C),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 42,
                width: 42,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  isCheckedOut
                      ? Icons.task_alt_rounded
                      : isCheckedIn
                      ? Icons.work_history_rounded
                      : Icons.schedule_rounded,
                  color: statusColor,
                  size: 23,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      status,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isCheckedOut
                          ? 'Your attendance is complete'
                          : isCheckedIn
                          ? 'Your workday is in progress'
                          : 'Check in to start your workday',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                isCheckedIn
                    ? Icons.check_circle_rounded
                    : Icons.circle_outlined,
                color: statusColor,
                size: 22,
              ),
            ],
          ),

          const SizedBox(height: 25),
          Container(height: 1, color: AppColors.divider),
          const SizedBox(height: 20),

          const Text(
            'TOTAL WORKING HOURS',
            style: TextStyle(
              color: AppColors.textHint,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),

          const SizedBox(height: 8),

          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                hours.toStringAsFixed(2),
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 38,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1.3,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 8, bottom: 4),
                child: Text(
                  'hours',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 19),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHoursCard(double hours) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.timelapse_rounded,
            color: AppColors.primary,
            size: 24,
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hours recorded today',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Based on your attendance record',
                  style: TextStyle(
                    color: AppColors.textHint,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${hours.toStringAsFixed(1)} h',
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeline({
    required String checkInTime,
    required String checkOutTime,
    required bool isCheckedIn,
    required bool isCheckedOut,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Column(
        children: [
          _timelineRow(
            icon: Icons.login_rounded,
            title: 'Workday started',
            subtitle: isCheckedIn
                ? 'Checked in at $checkInTime'
                : 'Waiting for check-in',
            color: isCheckedIn
                ? AppColors.success
                : AppColors.textHint,
            completed: isCheckedIn,
            showLine: true,
          ),
          const SizedBox(height: 5),
          _timelineRow(
            icon: Icons.logout_rounded,
            title: 'Workday completed',
            subtitle: isCheckedOut
                ? 'Checked out at $checkOutTime'
                : isCheckedIn
                ? 'Shift is still in progress'
                : 'Available after check-in',
            color: isCheckedOut
                ? AppColors.success
                : AppColors.textHint,
            completed: isCheckedOut,
            showLine: false,
          ),
        ],
      ),
    );
  }

  Widget _timelineRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required bool completed,
    required bool showLine,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 30,
          child: Column(
            children: [
              Container(
                height: 30,
                width: 30,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              if (showLine)
                Container(
                  height: 34,
                  width: 1,
                  color: AppColors.glassBorder,
                ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: completed
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 11,
                  ),
                ),
                if (showLine) const SizedBox(height: 20),
              ],
            ),
          ),
        ),
        if (completed)
          const Icon(
            Icons.check_circle_rounded,
            color: AppColors.success,
            size: 18,
          ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    required Color color,
    required Color foreground,
    required bool enabled,
    required Future<void> Function() onPressed,
  }) {
    return SizedBox(
      height: 54,
      child: ElevatedButton.icon(
        onPressed: (!enabled || _isProcessing) ? null : onPressed,
        icon: _isProcessing
            ? SizedBox(
          height: 17,
          width: 17,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: foreground,
          ),
        )
            : Icon(icon, size: 19),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
          foregroundColor: foreground,
          disabledBackgroundColor: AppColors.card,
          disabledForegroundColor: AppColors.textHint,
          elevation: enabled ? 2 : 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
            side: BorderSide(
              color: enabled ? color : AppColors.glassBorder,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: AppColors.danger,
              size: 42,
            ),
            const SizedBox(height: 14),
            const Text(
              'Could not load attendance',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
