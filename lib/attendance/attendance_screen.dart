// ATTENDANCE (TEAM) — themed, logic unchanged

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'attendance_service.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  State<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends State<AttendanceScreen> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fade;
  late Animation<Offset> _slide;

  final user = FirebaseAuth.instance.currentUser!;
  final service = AttendanceService();

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fade = Tween(begin: 0.0, end: 1.0).animate(_controller);
    _slide = Tween(begin: const Offset(0, 0.2), end: Offset.zero)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String formatDate(DateTime date) => "${date.day}-${date.month}-${date.year}";

  String formatTime(Timestamp? time) {
    if (time == null) return "--:--";
    final dt = time.toDate();
    return "${dt.hour}:${dt.minute.toString().padLeft(2, '0')}";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      body: StreamBuilder<DocumentSnapshot>(
        stream: service.getTodayAttendance(user.uid),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          Map<String, dynamic>? data;
          if (snapshot.data!.data() != null) {
            data = snapshot.data!.data() as Map<String, dynamic>;
          }

          bool isCheckedIn = data != null;
          bool isCheckedOut = data?['checkOut'] != null;
          double hours = (data?['totalHours'] ?? 0).toDouble();
          final today = DateTime.now();

          return FadeTransition(
            opacity: _fade,
            child: SlideTransition(
              position: _slide,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(16, 50, 16, 30),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: AppColors.headerGradient),
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(30)),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.access_time_rounded, color: Colors.white, size: 40),
                        const SizedBox(height: 10),
                        const Text("Attendance",
                            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(formatDate(today), style: const TextStyle(color: Colors.white70)),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GlassCard(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Icon(
                            isCheckedOut
                                ? Icons.check_circle_rounded
                                : isCheckedIn
                                ? Icons.access_time_rounded
                                : Icons.cancel_rounded,
                            color: isCheckedOut
                                ? AppColors.success
                                : isCheckedIn
                                ? AppColors.primary
                                : AppColors.danger,
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            isCheckedOut ? "Checked Out" : isCheckedIn ? "Checked In" : "Not Checked In",
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "${hours.toStringAsFixed(2)} hrs",
                            style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        _card("Check In", formatTime(data?['checkIn'])),
                        const SizedBox(width: 10),
                        _card("Check Out", formatTime(data?['checkOut'])),
                        const SizedBox(width: 10),
                        _card("Hours", hours.toStringAsFixed(1)),
                      ],
                    ),
                  ),

                  const Spacer(),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.success,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            onPressed: isCheckedIn
                                ? null
                                : () async {
                              await service.checkIn(
                                userId: user.uid,
                                userName: user.email ?? "User",
                                role: "team",
                              );
                            },
                            child: const Text("Check In"),
                          ),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.danger,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                            ),
                            onPressed: (!isCheckedIn || isCheckedOut)
                                ? null
                                : () async {
                              await service.checkOut(userId: user.uid);
                            },
                            child: const Text("Check Out"),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _card(String title, String value) {
    return Expanded(
      child: GlassCard(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Text(title, style: const TextStyle(color: AppColors.textHint, fontSize: 12)),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}