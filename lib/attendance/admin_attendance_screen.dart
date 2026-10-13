import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'live_location_screen.dart';
import 'map_screen.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/status_chip.dart';

class AdminAttendanceScreen extends StatelessWidget {
  const AdminAttendanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final start = DateTime(today.year, today.month, today.day);
    final end = DateTime(
      today.year,
      today.month,
      today.day,
      23,
      59,
      59,
      999,
    );

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text(
          'Attendance Overview',
          style: TextStyle(color: AppColors.primary),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: _navigationCard(
                      title: 'Map View',
                      icon: Icons.map_rounded,
                      colors: [
                        AppColors.primary,
                        AppColors.primary.withOpacity(0.7),
                      ],
                      iconColor: Colors.black,
                      textColor: Colors.black,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const MapScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _navigationCard(
                      title: 'Live List',
                      icon: Icons.list_alt_rounded,
                      colors: [
                        AppColors.info,
                        AppColors.accent,
                      ],
                      iconColor: Colors.white,
                      textColor: Colors.white,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LiveLocationScreen(),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: StreamBuilder<
                  QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('attendance')
                    .where(
                  'date',
                  isGreaterThanOrEqualTo: Timestamp.fromDate(start),
                )
                    .where(
                  'date',
                  isLessThanOrEqualTo: Timestamp.fromDate(end),
                )
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState ==
                      ConnectionState.waiting &&
                      !snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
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
                              Icons.error_outline,
                              color: Colors.redAccent,
                              size: 42,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Unable to load attendance records.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.white),
                            ),
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: () {
                                // Rebuild the screen to retry the query.
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                    const AdminAttendanceScreen(),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.refresh),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  final docs = snapshot.data?.docs ?? [];

                  final totalUsers = docs.length;

                  final present = docs.where((doc) {
                    final data = doc.data();
                    return data['checkOut'] == null;
                  }).length;

                  double totalHours = 0;

                  for (final doc in docs) {
                    final data = doc.data();
                    final value = data['totalHours'];

                    if (value is num) {
                      totalHours += value.toDouble();
                    }
                  }

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        child: Row(
                          children: [
                            _statCard(
                              'Total',
                              totalUsers,
                              Colors.white,
                            ),
                            const SizedBox(width: 10),
                            _statCard(
                              'Active',
                              present,
                              AppColors.success,
                            ),
                            const SizedBox(width: 10),
                            _statCard(
                              'Hours',
                              totalHours.toStringAsFixed(1),
                              AppColors.primary,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 12),

                      Expanded(
                        child: docs.isEmpty
                            ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.event_busy_rounded,
                                  size: 48,
                                  color: Colors.white
                                      .withOpacity(0.35),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No attendance records today',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white
                                        .withOpacity(0.6),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                            : ListView.builder(
                          keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior
                              .onDrag,
                          padding: const EdgeInsets.fromLTRB(
                            16,
                            4,
                            16,
                            24,
                          ),
                          itemCount: docs.length,
                          itemBuilder: (context, index) {
                            final data = docs[index].data();

                            final name =
                            (data['userName'] ?? 'User')
                                .toString();

                            final rawHours = data['totalHours'];
                            final hours = rawHours is num
                                ? rawHours.toDouble()
                                : 0.0;

                            final isOut =
                                data['checkOut'] != null;

                            return Padding(
                              padding: const EdgeInsets.only(
                                bottom: 12,
                              ),
                              child: GlassCard(
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      backgroundColor:
                                      (isOut
                                          ? AppColors.info
                                          : AppColors.success)
                                          .withOpacity(0.18),
                                      child: Icon(
                                        isOut
                                            ? Icons.logout_rounded
                                            : Icons
                                            .access_time_rounded,
                                        color: isOut
                                            ? AppColors.info
                                            : AppColors.success,
                                      ),
                                    ),
                                    const SizedBox(width: 12),

                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            name,
                                            maxLines: 2,
                                            overflow:
                                            TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontWeight:
                                              FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          StatusChip(
                                            label: isOut
                                                ? 'Checked Out'
                                                : 'Active',
                                            color: isOut
                                                ? AppColors.danger
                                                : AppColors.success,
                                          ),
                                        ],
                                      ),
                                    ),

                                    const SizedBox(width: 8),

                                    Text(
                                      '${hours.toStringAsFixed(1)}h',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navigationCard({
    required String title,
    required IconData icon,
    required List<Color> colors,
    required Color iconColor,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.symmetric(
            horizontal: 8,
            vertical: 16,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: colors),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              Icon(icon, color: iconColor, size: 26),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: textColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statCard(String title, dynamic value, Color color) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 14,
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$value',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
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