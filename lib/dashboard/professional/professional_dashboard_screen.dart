
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../network/architect_profile_editor_screen.dart';
import '../../network/architecture_network_screen.dart';
import '../../network/professional_collaboration_requests_screen.dart';

class ProfessionalDashboardScreen extends StatefulWidget {
  const ProfessionalDashboardScreen({super.key});

  @override
  State<ProfessionalDashboardScreen> createState() =>
      _ProfessionalDashboardScreenState();
}

class _ProfessionalDashboardScreenState
    extends State<ProfessionalDashboardScreen> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final Color gold = const Color(0xFFD9B875);
  final Color background = const Color(0xFF0B0C0E);
  final Color surface = const Color(0xFF17191C);
  final Color muted = const Color(0xFF9A9DA3);

  String get uid => FirebaseAuth.instance.currentUser?.uid ?? '';

  void openScreen(Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> get profileStream {
    return _db.collection('public_profiles').doc(uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> get requestsStream {
    return _db
        .collection('collaboration_requests')
        .where('professionalId', isEqualTo: uid)
        .snapshots();
  }

  Widget statCard(
      String title,
      String value,
      IconData icon,
      ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: gold, size: 22),
            const SizedBox(height: 13),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 23,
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
        ),
      ),
    );
  }

  Widget actionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        margin: const EdgeInsets.only(bottom: 13),
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(
          children: [
            Container(
              height: 47,
              width: 47,
              decoration: BoxDecoration(
                color: gold.withOpacity(0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: gold),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              color: Colors.white54,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }

  Widget profileHeader(Map<String, dynamic> data) {
    final name =
    (data['fullName'] ?? data['name'] ?? 'Professional').toString();

    final profession =
    (data['profession'] ?? 'Architecture Professional').toString();

    final city = (data['city'] ?? '').toString();
    final photo = (data['profilePhotoUrl'] ?? '').toString();
    final isPublic = data['isPublic'] == true;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF302719),
            Color(0xFF17191C),
          ],
        ),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(
          color: gold.withOpacity(0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 29,
                backgroundColor: gold.withOpacity(0.18),
                backgroundImage:
                photo.isNotEmpty ? NetworkImage(photo) : null,
                child: photo.isEmpty
                    ? Icon(
                  Icons.person,
                  color: gold,
                  size: 30,
                )
                    : null,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      profession,
                      style: TextStyle(
                        color: gold,
                        fontSize: 12,
                      ),
                    ),
                    if (city.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        city,
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Icon(
                isPublic
                    ? Icons.public
                    : Icons.visibility_off_outlined,
                color: isPublic
                    ? Colors.greenAccent
                    : Colors.orangeAccent,
                size: 17,
              ),
              const SizedBox(width: 8),
              Text(
                isPublic
                    ? 'Profile published'
                    : 'Profile not published',
                style: TextStyle(
                  color: isPublic
                      ? Colors.greenAccent
                      : Colors.orangeAccent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  openScreen(const ArchitectProfileEditorScreen());
                },
                child: Text(
                  'Edit Profile',
                  style: TextStyle(color: gold),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildProfileSection() {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: profileStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _profileUnavailable(
            'Unable to load profile. Check Firestore permissions.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: 150,
            alignment: Alignment.center,
            child: CircularProgressIndicator(color: gold),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return _profileUnavailable(
            'Complete your professional profile to get listed.',
          );
        }

        return profileHeader(snapshot.data!.data()!);
      },
    );
  }

  Widget _profileUnavailable(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.account_circle_outlined,
            color: Color(0xFFD9B875),
            size: 30,
          ),
          const SizedBox(height: 10),
          Text(
            message,
            style: TextStyle(
              color: muted,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: () {
              openScreen(const ArchitectProfileEditorScreen());
            },
            style: FilledButton.styleFrom(
              backgroundColor: gold,
              foregroundColor: Colors.black,
            ),
            child: const Text('Complete Profile'),
          ),
        ],
      ),
    );
  }

  Widget buildStatistics() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: requestsStream,
      builder: (context, snapshot) {
        final docs = snapshot.data?.docs ?? [];

        final pending = docs.where(
              (doc) => doc.data()['status'] == 'pending',
        ).length;

        final accepted = docs.where(
              (doc) => doc.data()['status'] == 'accepted',
        ).length;

        return Row(
          children: [
            statCard(
              'Total Enquiries',
              snapshot.hasError ? '—' : docs.length.toString(),
              Icons.inbox_outlined,
            ),
            const SizedBox(width: 10),
            statCard(
              'Pending',
              snapshot.hasError ? '—' : pending.toString(),
              Icons.hourglass_empty,
            ),
            const SizedBox(width: 10),
            statCard(
              'Accepted',
              snapshot.hasError ? '—' : accepted.toString(),
              Icons.check_circle_outline,
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (uid.isEmpty) {
      return Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text(
            'Please login to continue.',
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
          'Professional Studio',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Collaboration Inbox',
            onPressed: () {
              openScreen(
                const ProfessionalCollaborationRequestsScreen(),
              );
            },
            icon: const Icon(Icons.notifications_none),
          ),
          PopupMenuButton<String>(
            tooltip: 'Account options',
            icon: const Icon(Icons.more_vert),
            onSelected: (value) async {
              if (value == 'logout') {
                await FirebaseAuth.instance.signOut();
              } else if (value == 'marketplace') {
                openScreen(const ArchitectureNetworkScreen());
              }
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'marketplace',
                child: Text('Explore Marketplace'),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Text('Logout / Exit Professional Portal'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: gold,
          onRefresh: () async {
            await _db
                .collection('public_profiles')
                .doc(uid)
                .get(const GetOptions(source: Source.server));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
            children: [
              Text(
                'WELCOME BACK',
                style: TextStyle(
                  color: gold,
                  fontSize: 11,
                  letterSpacing: 2,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Grow your professional network.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              buildProfileSection(),
              const SizedBox(height: 25),
              const Text(
                'Your Marketplace Overview',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 13),
              buildStatistics(),
              const SizedBox(height: 27),
              const Text(
                'Professional Workspace',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              actionCard(
                icon: Icons.inbox_outlined,
                title: 'Collaboration Inbox',
                subtitle:
                'View and respond to client project enquiries',
                onTap: () {
                  openScreen(
                    const ProfessionalCollaborationRequestsScreen(),
                  );
                },
              ),
              actionCard(
                icon: Icons.person_outline,
                title: 'My Professional Profile',
                subtitle:
                'Update your details, skills and experience',
                onTap: () {
                  openScreen(const ArchitectProfileEditorScreen());
                },
              ),
              actionCard(
                icon: Icons.work_outline,
                title: 'Explore Professionals',
                subtitle:
                'Discover other architecture professionals',
                onTap: () {
                  openScreen(const ArchitectureNetworkScreen());
                },
              ),
              actionCard(
                icon: Icons.folder_open_outlined,
                title: 'Portfolio Management',
                subtitle:
                'Manage your public projects and portfolio',
                onTap: () {
                  openScreen(const ArchitectProfileEditorScreen());
                },
              ),
              const SizedBox(height: 15),
              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: gold.withOpacity(0.25),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      color: gold,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'All collaborations originating through ReArch Flow are tracked by the platform.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
