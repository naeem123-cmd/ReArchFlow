
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ClientCollaborationRequestsScreen extends StatelessWidget {
  const ClientCollaborationRequestsScreen({super.key});

  static const Color background = Color(0xFF0B0C0E);
  static const Color surface = Color(0xFF17191C);
  static const Color gold = Color(0xFFD9B875);
  static const Color muted = Color(0xFF9A9DA3);

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  Stream<QuerySnapshot<Map<String, dynamic>>> get requestStream {
    return FirebaseFirestore.instance
        .collection('collaboration_requests')
        .where('clientId', isEqualTo: uid)
        .snapshots();
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'accepted':
        return Colors.greenAccent;
      case 'rejected':
        return Colors.redAccent;
      case 'completed':
        return Colors.blueAccent;
      case 'in_progress':
        return Colors.cyanAccent;
      case 'cancelled':
        return Colors.orangeAccent;
      default:
        return gold;
    }
  }

  String readableStatus(String status) {
    switch (status.toLowerCase()) {
      case 'in_progress':
        return 'In Progress';
      case 'not_scheduled':
        return 'Not Scheduled';
      default:
        if (status.isEmpty) return 'Pending';

        return status
            .split('_')
            .map(
              (word) => word.isEmpty
              ? word
              : '${word[0].toUpperCase()}${word.substring(1)}',
        )
            .join(' ');
    }
  }

  String formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();

      final day = date.day.toString().padLeft(2, '0');
      final month = date.month.toString().padLeft(2, '0');
      final year = date.year;

      return '$day/$month/$year';
    }

    return 'Date unavailable';
  }

  Widget statCard(
      String title,
      int count,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: gold, size: 21),
            const SizedBox(height: 12),
            Text(
              count.toString(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                color: muted,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget infoRow(IconData icon, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: gold, size: 16),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget requestCard(Map<String, dynamic> data) {
    final professionalName =
    (data['professionalName'] ?? 'Professional').toString();

    final projectType =
    (data['projectType'] ?? 'Project').toString();

    final city = (data['projectCity'] ?? '').toString();
    final area = (data['projectArea'] ?? '').toString();
    final budget = (data['budgetRange'] ?? '').toString();
    final timeline = (data['timeline'] ?? '').toString();
    final brief = (data['projectBrief'] ?? '').toString();

    final status = (data['status'] ?? 'pending').toString();
    final meetingStatus =
    (data['meetingStatus'] ?? 'not_scheduled').toString();

    final color = statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: BoxDecoration(
                  color: gold.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.business_center_outlined,
                  color: gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      professionalName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      projectType,
                      style: const TextStyle(
                        color: gold,
                        fontSize: 12,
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
                  color: color.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: color.withOpacity(0.4),
                  ),
                ),
                child: Text(
                  readableStatus(status),
                  style: TextStyle(
                    color: color,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),
          const Divider(color: Colors.white12),
          const SizedBox(height: 5),

          infoRow(
            Icons.location_on_outlined,
            [area, city].where((e) => e.isNotEmpty).join(', '),
          ),

          infoRow(
            Icons.currency_rupee,
            budget,
          ),

          infoRow(
            Icons.schedule,
            timeline,
          ),

          if (brief.isNotEmpty) ...[
            const SizedBox(height: 13),
            const Text(
              'Project Brief',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              brief,
              style: const TextStyle(
                color: muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ],

          const SizedBox(height: 15),

          Row(
            children: [
              const Icon(
                Icons.event_available_outlined,
                color: gold,
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Meeting: ${readableStatus(meetingStatus)}',
                  style: const TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
              ),
              Text(
                formatDate(data['createdAt']),
                style: const TextStyle(
                  color: muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 11,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_outlined,
                  color: gold,
                  size: 15,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Request tracked through ReArch Flow',
                    style: TextStyle(
                      color: muted,
                      fontSize: 10,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text(
            'Please login to continue.',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'My Collaboration Requests',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: requestStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(25),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 38,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Unable to load your requests.',
                      style: TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${snapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: gold),
            );
          }

          final docs = snapshot.data?.docs.toList() ?? [];

          docs.sort((a, b) {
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

          final pending = docs
              .where((d) => d.data()['status'] == 'pending')
              .length;

          final accepted = docs
              .where((d) => d.data()['status'] == 'accepted')
              .length;

          final rejected = docs
              .where((d) => d.data()['status'] == 'rejected')
              .length;

          return RefreshIndicator(
            color: gold,
            onRefresh: () async {
              await FirebaseFirestore.instance
                  .collection('collaboration_requests')
                  .where('clientId', isEqualTo: uid)
                  .get(const GetOptions(source: Source.server));
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(18),
              children: [
                const Text(
                  'PROJECT ENQUIRIES',
                  style: TextStyle(
                    color: gold,
                    fontSize: 11,
                    letterSpacing: 1.8,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Track your professional connections.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 20),

                Row(
                  children: [
                    statCard(
                      'Total',
                      docs.length,
                      Icons.inbox_outlined,
                    ),
                    const SizedBox(width: 9),
                    statCard(
                      'Pending',
                      pending,
                      Icons.hourglass_empty,
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    statCard(
                      'Accepted',
                      accepted,
                      Icons.check_circle_outline,
                    ),
                    const SizedBox(width: 9),
                    statCard(
                      'Rejected',
                      rejected,
                      Icons.cancel_outlined,
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Your Requests',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      '${docs.length} enquiries',
                      style: const TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 15),

                if (docs.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: const Column(
                      children: [
                        Icon(
                          Icons.inbox_outlined,
                          color: gold,
                          size: 42,
                        ),
                        SizedBox(height: 13),
                        Text(
                          'No collaboration requests yet',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 7),
                        Text(
                          'Explore professionals and send your first project enquiry.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ...docs.map(
                        (doc) => requestCard(doc.data()),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
