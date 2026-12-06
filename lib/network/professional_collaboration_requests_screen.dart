
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ProfessionalCollaborationRequestsScreen extends StatefulWidget {
  const ProfessionalCollaborationRequestsScreen({super.key});

  @override
  State<ProfessionalCollaborationRequestsScreen> createState() =>
      _ProfessionalCollaborationRequestsScreenState();
}

class _ProfessionalCollaborationRequestsScreenState
    extends State<ProfessionalCollaborationRequestsScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final Color gold = const Color(0xFFD9B875);
  final Color background = const Color(0xFF0B0C0E);
  final Color surface = const Color(0xFF17191C);
  final Color muted = const Color(0xFF9A9DA3);

  String selectedFilter = 'All';
  String? updatingRequestId;

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  Query<Map<String, dynamic>> get requestQuery {
    return _db
        .collection('collaboration_requests')
        .where('professionalId', isEqualTo: uid);
  }

  DateTime? _dateValue(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }

  String formatDate(dynamic value) {
    final date = _dateValue(value);
    if (date == null) return 'Date unavailable';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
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
        return Colors.grey;
      default:
        return gold;
    }
  }

  void showMessage(String message, {bool error = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor:
          error ? Colors.red.shade900 : surface,
        ),
      );
  }

  Future<void> updateRequest(
      String documentId,
      String newStatus,
      ) async {
    if (updatingRequestId != null) return;
    if (uid.isEmpty) return;

    setState(() => updatingRequestId = documentId);

    try {
      final ref = _db
          .collection('collaboration_requests')
          .doc(documentId);

      await _db.runTransaction((transaction) async {
        final snapshot = await transaction.get(ref);

        if (!snapshot.exists) {
          throw Exception('Request no longer exists.');
        }

        final data = snapshot.data();

        if (data == null) {
          throw Exception('Request details are unavailable.');
        }

        if (data['professionalId'] != uid) {
          throw Exception('You cannot update this request.');
        }

        if (data['status'] != 'pending') {
          throw Exception('This request has already been processed.');
        }

        if (data['source'] != 'ReArch Flow') {
          throw Exception('Invalid collaboration request source.');
        }

        transaction.update(ref, {
          'status': newStatus,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });

      showMessage(
        newStatus == 'accepted'
            ? 'Collaboration request accepted.'
            : 'Collaboration request rejected.',
      );
    } on FirebaseException catch (e) {
      debugPrint(
        'REQUEST UPDATE FIREBASE ERROR: ${e.code} ${e.message}',
      );

      showMessage(
        e.code == 'permission-denied'
            ? 'Permission denied. Please check Firestore rules.'
            : 'Unable to update request. Please try again.',
        error: true,
      );
    } catch (e) {
      debugPrint('REQUEST UPDATE ERROR: $e');
      showMessage(
        e.toString().replaceFirst('Exception: ', ''),
        error: true,
      );
    } finally {
      if (mounted) {
        setState(() => updatingRequestId = null);
      }
    }
  }

  Widget buildFilter(String label) {
    final active = selectedFilter == label;

    return GestureDetector(
      onTap: () => setState(() => selectedFilter = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          color: active ? gold : surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active ? gold : Colors.white12,
          ),
        ),
        child: Text(
          label == 'All'
              ? 'All'
              : label.replaceAll('_', ' ').toUpperCase(),
          style: TextStyle(
            color: active ? Colors.black : Colors.white70,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget infoItem(
      IconData icon,
      String label,
      String value,
      ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: gold, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: muted,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value.trim().isEmpty ? 'Not provided' : value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget requestCard(
      String documentId,
      Map<String, dynamic> data,
      ) {
    final status = (data['status'] ?? 'pending').toString();
    final clientName = (data['clientName'] ?? 'Client').toString();
    final projectType = (data['projectType'] ?? '').toString();
    final city = (data['projectCity'] ?? '').toString();
    final area = (data['projectArea'] ?? '').toString();
    final budget = (data['budgetRange'] ?? '').toString();
    final brief = (data['projectBrief'] ?? '').toString();
    final timeline = (data['timeline'] ?? '').toString();
    final source = (data['source'] ?? '').toString();

    final location = [area, city]
        .where((item) => item.trim().isNotEmpty)
        .join(', ');

    final isUpdating = updatingRequestId == documentId;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: gold.withOpacity(0.15),
                child: Icon(
                  Icons.person_outline,
                  color: gold,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      clientName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatDate(data['createdAt']),
                      style: TextStyle(
                        color: muted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor(status).withOpacity(0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  status.replaceAll('_', ' ').toUpperCase(),
                  style: TextStyle(
                    color: statusColor(status),
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          Text(
            projectType.isEmpty ? 'Project enquiry' : projectType,
            style: TextStyle(
              color: gold,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 17),

          infoItem(
            Icons.location_on_outlined,
            'Project location',
            location,
          ),

          infoItem(
            Icons.currency_rupee,
            'Estimated budget',
            budget,
          ),

          infoItem(
            Icons.schedule,
            'Expected timeline',
            timeline,
          ),

          const Divider(color: Colors.white12, height: 25),

          const Text(
            'PROJECT BRIEF',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 9),

          Text(
            brief.isEmpty ? 'No project brief provided.' : brief,
            style: TextStyle(
              color: muted,
              fontSize: 13,
              height: 1.6,
            ),
          ),

          if (source.isNotEmpty) ...[
            const SizedBox(height: 15),
            Row(
              children: [
                Icon(
                  source == 'ReArch Flow'
                      ? Icons.verified_outlined
                      : Icons.info_outline,
                  color: source == 'ReArch Flow'
                      ? Colors.greenAccent
                      : muted,
                  size: 16,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Source: $source',
                    style: TextStyle(
                      color: source == 'ReArch Flow'
                          ? Colors.greenAccent
                          : muted,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ],

          if (status == 'pending') ...[
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: isUpdating || updatingRequestId != null
                        ? null
                        : () => updateRequest(
                      documentId,
                      'rejected',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.redAccent,
                      side: const BorderSide(
                        color: Colors.redAccent,
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                    onPressed: isUpdating || updatingRequestId != null
                        ? null
                        : () => updateRequest(
                      documentId,
                      'accepted',
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: gold,
                      foregroundColor: Colors.black,
                      padding: const EdgeInsets.symmetric(
                        vertical: 14,
                      ),
                    ),
                    child: isUpdating
                        ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.black,
                      ),
                    )
                        : const Text(
                      'Accept Request',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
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

  Widget emptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 55,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 48,
            color: gold,
          ),
          const SizedBox(height: 16),
          const Text(
            'No collaboration requests',
            style: TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'New client enquiries will appear here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: muted),
          ),
        ],
      ),
    );
  }

  Widget _counter(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: gold,
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            color: muted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text(
            'Please login to view collaboration requests.',
            style: TextStyle(color: muted),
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
          'Collaboration Inbox',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: requestQuery.snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Unable to load requests.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.redAccent,
                    ),
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return Center(
                child: CircularProgressIndicator(color: gold),
              );
            }

            final documents = [...?snapshot.data?.docs];

            documents.sort((a, b) {
              final dateA = _dateValue(a.data()['createdAt']);
              final dateB = _dateValue(b.data()['createdAt']);

              if (dateA == null && dateB == null) return 0;
              if (dateA == null) return 1;
              if (dateB == null) return -1;

              return dateB.compareTo(dateA);
            });

            final filtered = documents.where((doc) {
              final status =
              (doc.data()['status'] ?? 'pending').toString();

              if (selectedFilter == 'All') return true;

              return status.toLowerCase() ==
                  selectedFilter.toLowerCase();
            }).toList();

            final pendingCount = documents.where(
                  (doc) => doc.data()['status'] == 'pending',
            ).length;

            return RefreshIndicator(
              color: gold,
              onRefresh: () async {
                await requestQuery.get(
                  const GetOptions(source: Source.server),
                );
              },
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(18),
                children: [
                  Container(
                    padding: const EdgeInsets.all(21),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF302719),
                          Color(0xFF17191C),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: gold.withOpacity(0.45),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'REARCH FLOW NETWORK',
                          style: TextStyle(
                            color: gold,
                            fontSize: 11,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 15),
                        const Text(
                          'Your Collaboration Inbox',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Manage your incoming project enquiries.',
                          style: TextStyle(color: muted),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            _counter(
                              'Total requests',
                              documents.length.toString(),
                            ),
                            const SizedBox(width: 25),
                            _counter(
                              'Pending',
                              pendingCount.toString(),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 25),

                  const Text(
                    'Incoming Requests',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        buildFilter('All'),
                        const SizedBox(width: 9),
                        buildFilter('pending'),
                        const SizedBox(width: 9),
                        buildFilter('accepted'),
                        const SizedBox(width: 9),
                        buildFilter('rejected'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  if (filtered.isEmpty)
                    emptyState()
                  else
                    ...filtered.map(
                          (doc) => requestCard(
                        doc.id,
                        doc.data(),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
