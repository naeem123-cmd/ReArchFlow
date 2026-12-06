
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';

class AdminTeamScreen extends StatefulWidget {
  const AdminTeamScreen({super.key});

  @override
  State<AdminTeamScreen> createState() => _AdminTeamScreenState();
}

class _AdminTeamScreenState extends State<AdminTeamScreen> {
  final TextEditingController _searchController = TextEditingController();

  String _search = '';
  String _roleFilter = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _text(dynamic value) => (value ?? '').toString().trim();

  String _displayName(Map<String, dynamic> data, String id) {
    final name = _text(data['name']).isNotEmpty
        ? _text(data['name'])
        : _text(data['fullName']).isNotEmpty
        ? _text(data['fullName'])
        : _text(data['displayName']);

    return name.isNotEmpty ? name : 'Team Member';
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
          'Team Management',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 19,
          ),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'team')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _emptyState(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load team',
              subtitle:
              'Check your Firebase connection and Firestore permissions.',
            );
          }

          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          final allMembers = snapshot.data!.docs;

          final members = allMembers.where((doc) {
            final data = doc.data();
            final name = _displayName(data, doc.id).toLowerCase();
            final email = _text(data['email']).toLowerCase();
            final query = _search.toLowerCase().trim();

            final matchesSearch = query.isEmpty ||
                name.contains(query) ||
                email.contains(query);

            final status = _text(data['status']).toLowerCase();
            final isActive = data['isActive'] != false &&
                status != 'inactive' &&
                status != 'disabled';

            final matchesRole = _roleFilter == 'All' ||
                (_roleFilter == 'Active' && isActive) ||
                (_roleFilter == 'Inactive' && !isActive);

            return matchesSearch && matchesRole;
          }).toList();

          final activeCount = allMembers.where((doc) {
            final data = doc.data();
            final status = _text(data['status']).toLowerCase();

            return data['isActive'] != false &&
                status != 'inactive' &&
                status != 'disabled';
          }).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              _headerCard(
                total: allMembers.length,
                active: activeCount,
              ),
              const SizedBox(height: 22),

              const Text(
                'TEAM DIRECTORY',
                style: TextStyle(
                  color: AppColors.textHint,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 13),

              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() => _search = value);
                },
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by name or email...',
                  hintStyle: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 12,
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppColors.primary,
                  ),
                  suffixIcon: _search.isEmpty
                      ? null
                      : IconButton(
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _search = '');
                    },
                    icon: const Icon(
                      Icons.close_rounded,
                      color: AppColors.textHint,
                    ),
                  ),
                  filled: true,
                  fillColor: AppColors.card,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.glassBorder,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.glassBorder,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 13),

              Wrap(
                spacing: 8,
                children: ['All', 'Active', 'Inactive'].map((filter) {
                  final selected = _roleFilter == filter;

                  return ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _roleFilter = filter);
                    },
                    selectedColor: AppColors.primary.withValues(alpha: 0.2),
                    backgroundColor: AppColors.card,
                    side: BorderSide(
                      color: selected
                          ? AppColors.primary
                          : AppColors.glassBorder,
                    ),
                    labelStyle: TextStyle(
                      color: selected
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                    showCheckmark: false,
                  );
                }).toList(),
              ),

              const SizedBox(height: 17),

              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Team Members',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${members.length} members',
                    style: const TextStyle(
                      color: AppColors.textHint,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (members.isEmpty)
                _emptyState(
                  icon: Icons.people_outline_rounded,
                  title: 'No team members found',
                  subtitle: allMembers.isEmpty
                      ? 'Team accounts will appear here when they exist in Firebase.'
                      : 'Try another search or filter.',
                )
              else
                ...members.map((doc) {
                  final data = doc.data();
                  final name = _displayName(data, doc.id);
                  final email = _text(data['email']);
                  final designation = _text(data['designation']).isNotEmpty
                      ? _text(data['designation'])
                      : _text(data['jobTitle']).isNotEmpty
                      ? _text(data['jobTitle'])
                      : 'Team Member';

                  final status = _text(data['status']).toLowerCase();
                  final isActive = data['isActive'] != false &&
                      status != 'inactive' &&
                      status != 'disabled';

                  final photoUrl = _text(data['photoUrl']).isNotEmpty
                      ? _text(data['photoUrl'])
                      : _text(data['profileImage']);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _memberCard(
                      name: name,
                      email: email,
                      designation: designation,
                      isActive: isActive,
                      photoUrl: photoUrl,
                      onTap: () => _showMemberDetails(
                        context,
                        name: name,
                        email: email,
                        designation: designation,
                        userId: doc.id,
                        isActive: isActive,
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

  Widget _headerCard({
    required int total,
    required int active,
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
                Icons.groups_rounded,
                color: AppColors.primary,
                size: 26,
              ),
              SizedBox(width: 10),
              Text(
                'REARCHFLOW PEOPLE',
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
            'Your team, one place.',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'View team accounts and their available profile information.',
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
                child: _headerStat(
                  value: '$total',
                  label: 'TOTAL MEMBERS',
                  icon: Icons.people_alt_outlined,
                ),
              ),
              Container(
                height: 42,
                width: 1,
                color: AppColors.glassBorder,
              ),
              Expanded(
                child: _headerStat(
                  value: '$active',
                  label: 'ACTIVE ACCOUNTS',
                  icon: Icons.verified_user_outlined,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerStat({
    required String value,
    required String label,
    required IconData icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 19),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 9,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _memberCard({
    required String name,
    required String email,
    required String designation,
    required bool isActive,
    required String photoUrl,
    required VoidCallback onTap,
  }) {
    final statusColor =
    isActive ? AppColors.success : AppColors.danger;

    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(19),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(19),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(19),
            border: Border.all(
              color: AppColors.glassBorder,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: AppColors.primary.withValues(alpha: 0.13),
                backgroundImage: photoUrl.isNotEmpty
                    ? NetworkImage(photoUrl)
                    : null,
                child: photoUrl.isEmpty
                    ? Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'T',
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      email.isEmpty ? 'Email not available' : email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      designation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 6,
                          width: 6,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isActive ? 'Active' : 'Inactive',
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showMemberDetails(
      BuildContext context, {
        required String name,
        required String email,
        required String designation,
        required String userId,
        required bool isActive,
      }) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(25),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 25, 22, 30),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    height: 4,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.glassBorder,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  name,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                _detailRow('Role', 'Team Member'),
                _detailRow(
                  'Email',
                  email.isEmpty ? 'Not available' : email,
                ),
                _detailRow('Designation', designation),
                _detailRow(
                  'Account status',
                  isActive ? 'Active' : 'Inactive',
                ),
                _detailRow('User ID', userId),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(
                        color: AppColors.primary,
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Close'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textHint,
                fontSize: 12,
              ),
            ),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 32,
      ),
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
