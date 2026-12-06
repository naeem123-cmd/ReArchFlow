
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../auth/marketplace_auth_screen.dart';
import '../theme/app_colors.dart';
import 'architect_review_screen.dart';
import 'client_collaboration_request_screen.dart';

class ArchitectureNetworkScreen extends StatefulWidget {
  const ArchitectureNetworkScreen({super.key});

  @override
  State<ArchitectureNetworkScreen> createState() =>
      _ArchitectureNetworkScreenState();
}

class _ArchitectureNetworkScreenState
    extends State<ArchitectureNetworkScreen> {
  static const Color _gold = Color(0xFFD5B477);
  static const Color _ivory = Color(0xFFF4F0E8);
  static const Color _muted = Color(0xFFA4A6AD);
  static const Color _surface = Color(0xFF181A1E);
  static const Color _green = Color(0xFF67D6A4);
  static const Color _blue = Color(0xFF8AB8FF);
  static const Color _red = Color(0xFFFF777F);

  final _searchController = TextEditingController();

  String _search = '';
  String _category = 'All';
  String _sort = 'Best match';

  final _db = FirebaseFirestore.instance;

  static const _categories = [
    'All',
    'Architect',
    'Interior Designer',
    'Site Engineer',
    'Consultant',
    '3D Visualizer',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String _string(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      final value = data[key];
      if (value == null) continue;
      if (value is String && value.trim().isEmpty) continue;
      return value.toString().trim();
    }
    return '';
  }

  List<String> _strings(dynamic value) {
    if (value is List) {
      return value
          .where((item) => item != null)
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value.split(',').map((e) => e.trim()).toList();
    }
    return [];
  }

  String _name(Map<String, dynamic> data) {
    final name = _string(data, ['fullName', 'name', 'displayName']);
    if (name.isNotEmpty) return name;

    final first = _string(data, ['firstName']);
    final last = _string(data, ['lastName']);
    final joined = '$first $last'.trim();

    return joined.isEmpty ? 'Unnamed professional' : joined;
  }

  String _profession(Map<String, dynamic> data) {
    final value = _string(data, ['profession', 'designation']);
    if (value.isNotEmpty) return value;

    final role = _string(data, ['role']).toLowerCase();
    if (role == 'team') return 'Team Member';
    return role.isEmpty ? 'Professional' : role;
  }

  bool _isProfessional(Map<String, dynamic> data) {
    // public_profiles contains only fields intentionally published by a user.
    // It does not expose private account role, email, or phone fields.
    final profession = _string(data, ['profession', 'designation'])
        .toLowerCase()
        .replaceAll('_', ' ');

    const supported = {
      'architect',
      'architectural designer',
      'interior designer',
      'designer',
      'site engineer',
      'consultant',
      'contractor',
      '3d visualizer',
      'team member',
    };

    return supported.any((item) => profession == item || profession.contains(item));
  }

  double _rating(Map<String, dynamic> data) {
    final value = data['averageRating'] ??
        data['rating'] ??
        data['ratingAverage'];

    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  int _experience(Map<String, dynamic> data) {
    final value = data['experienceYears'] ?? data['experience'];
    if (value is num) return value.toInt();

    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  bool _matchesCategory(Map<String, dynamic> data) {
    if (_category == 'All') return true;

    final profession = _profession(data).toLowerCase().replaceAll('_', ' ');
    final category = _category.toLowerCase().replaceAll('_', ' ');

    return profession == category;
  }

  bool _matchesSearch(
      Map<String, dynamic> data,
      List<Map<String, dynamic>> projects,
      ) {
    if (_search.isEmpty) return true;

    final terms = [
      _name(data),
      _profession(data),
      _string(data, ['company', 'companyName', 'organization']),
      _string(data, ['location', 'city', 'address', 'baseLocation']),
      _string(data, ['bio', 'about']),
      _string(data, ['skills', 'expertise', 'specialization']),
      ..._strings(data['skills']),
      ..._strings(data['specializations']),
      ...projects.map((p) => _string(p, ['title', 'projectName', 'name'])),
      ...projects.map((p) => _string(p, ['location', 'city', 'area'])),
    ].join(' ').toLowerCase();

    return terms.contains(_search);
  }

  int _localProjectCount(
      List<Map<String, dynamic>> projects,
      String search,
      ) {
    if (search.trim().isEmpty) return 0;

    return projects.where((project) {
      final location = _string(
        project,
        ['location', 'city', 'area', 'projectLocation'],
      ).toLowerCase();

      final status = _string(project, ['status']).toLowerCase();
      final completed = status == 'completed' ||
          project['isCompleted'] == true;

      return location.contains(search.toLowerCase()) && completed;
    }).length;
  }

  int _completedProjects(List<Map<String, dynamic>> projects) {
    return projects.where((project) {
      final status = _string(project, ['status']).toLowerCase();
      return status == 'completed' || project['isCompleted'] == true;
    }).length;
  }

  double _rankingScore({
    required Map<String, dynamic> user,
    required List<Map<String, dynamic>> projects,
  }) {
    final rating = _rating(user).clamp(0.0, 5.0);
    final completed = _completedProjects(projects);
    final reviews = _reviewCount(user);

    // Search text may be a name, skill, company, or city. Do not use it as
    // a location-ranking signal; doing so would make rankings change unfairly
    // when someone searches for a name or skill. This is only a heuristic.
    final ratingScore = (rating / 5).clamp(0.0, 1.0) * 30;
    final projectScore = (completed / 20).clamp(0.0, 1.0) * 30;
    final reviewScore = (reviews / 20).clamp(0.0, 1.0) * 20;
    final experienceScore =
        (_experience(user) / 10).clamp(0.0, 1.0) * 20;

    return ratingScore + projectScore + reviewScore + experienceScore;
  }

  int _reviewCount(Map<String, dynamic> user) {
    final value = user['reviewCount'] ?? user['totalReviews'];
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  Future<void> _contact(String email, String phone) async {
    // Public network profiles intentionally do not expose email or phone.
    // Do not read private users/{uid} documents just to enable contact.
    if (email.trim().isNotEmpty || phone.trim().isNotEmpty) {
      _message('Contact details are not available in public profiles.');
      return;
    }
    _message(
      'Direct contact details are private. Use the review/profile options for now.',
    );
  }

  void _message(String text) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(text),
          backgroundColor: _surface,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.scaffold,
        elevation: 0,
        iconTheme: const IconThemeData(color: _ivory),
        title: const Text(
          'Architecture Network',
          style: TextStyle(
            color: _ivory,
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFF0B0D0F),
              Color(0xFF101215),
              Color(0xFF0B0D0F),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _db
              .collection('public_profiles')
              .where('isPublic', isEqualTo: true)
              .snapshots(),
          builder: (context, usersSnapshot) {
            if (usersSnapshot.hasError) {
              return _messageScreen(
                'Profiles load nahi ho paaye',
                'public_profiles collection aur published profile permissions check karo.',
                Icons.cloud_off_rounded,
              );
            }

            if (!usersSnapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _gold),
              );
            }

            return StreamBuilder<
                QuerySnapshot<Map<String, dynamic>>>(
              stream: _db
                  .collection('architect_projects')
                  .where('isPublic', isEqualTo: true)
                  .snapshots(),
              builder: (context, projectsSnapshot) {
                if (projectsSnapshot.hasError) {
                  return _messageScreen(
                    'Portfolio load nahi ho paaya',
                    'architect_projects collection aur Firestore rules check karo.',
                    Icons.photo_library_outlined,
                  );
                }

                if (!projectsSnapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: _gold),
                  );
                }

                return StreamBuilder<
                    QuerySnapshot<Map<String, dynamic>>>(
                  stream: _db.collection('architect_reviews').snapshots(),
                  builder: (context, reviewsSnapshot) {
                    if (reviewsSnapshot.hasError) {
                      return _messageScreen(
                        'Reviews load nahi ho paaye',
                        'architect_reviews collection aur Firestore rules check karo.',
                        Icons.star_outline_rounded,
                      );
                    }

                    if (!reviewsSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(color: _gold),
                      );
                    }

                    final allProjects = projectsSnapshot.data!.docs
                        .map((doc) => doc.data())
                        .toList();

                    final allReviews = reviewsSnapshot.data!.docs
                        .map((doc) => doc.data())
                        .toList();

                    final professionals =
                    usersSnapshot.data!.docs.where((doc) {
                      return _isProfessional(doc.data());
                    }).toList();

                    final cards = <_ProfessionalData>[];

                    for (final doc in professionals) {
                      final user = doc.data();

                      final projects = allProjects.where((project) {
                        final owner = _string(
                          project,
                          ['architectId', 'ownerId', 'userId', 'professionalId'],
                        );
                        return owner == doc.id;
                      }).toList();

                      final reviews = allReviews.where((review) {
                        final owner = _string(
                          review,
                          ['architectId', 'professionalId', 'userId'],
                        );
                        return owner == doc.id;
                      }).toList();

                      final publishedProjects = projects.where((project) {
                        return project['isPublic'] != false;
                      }).toList();

                      final publishedReviews = reviews.where((review) {
                        return review['isPublic'] == true;
                      }).toList();

                      final totalRating = publishedReviews.fold<double>(
                        0,
                            (sum, review) {
                          final rating = review['rating'];
                          if (rating is num) return sum + rating.toDouble();
                          return sum +
                              (double.tryParse(rating?.toString() ?? '') ?? 0);
                        },
                      );

                      final averageRating = publishedReviews.isNotEmpty
                          ? totalRating / publishedReviews.length
                          : _rating(user);

                      final localCount = _localProjectCount(
                        publishedProjects,
                        _search,
                      );

                      cards.add(
                        _ProfessionalData(
                          id: doc.id,
                          user: user,
                          projects: publishedProjects,
                          reviews: publishedReviews,
                          rating: averageRating,
                          localProjects: localCount,
                          score: _rankingScore(
                            user: user,
                            projects: publishedProjects,
                          ),
                        ),
                      );
                    }

                    var filtered = cards.where((card) {
                      return _matchesCategory(card.user) &&
                          _matchesSearch(card.user, card.projects);
                    }).toList();

                    if (_sort == 'Highest rated') {
                      filtered.sort(
                            (a, b) => b.rating.compareTo(a.rating),
                      );
                    } else if (_sort == 'Most projects') {
                      filtered.sort(
                            (a, b) => b.projects.length.compareTo(a.projects.length),
                      );
                    } else {
                      filtered.sort(
                            (a, b) => b.score.compareTo(a.score),
                      );
                    }

                    return ListView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(18, 12, 18, 30),
                      children: [
                        _hero(filtered.length),
                        const SizedBox(height: 22),
                        const Text(
                          'Find the right professional',
                          style: TextStyle(
                            color: _ivory,
                            fontSize: 21,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 7),
                        const Text(
                          'Search by location, expertise or project type.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 17),
                        _searchField(),
                        const SizedBox(height: 12),
                        _categorySelector(),
                        const SizedBox(height: 14),
                        _sortSelector(),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Professionals',
                                style: TextStyle(
                                  color: _ivory,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${filtered.length} found',
                              style: const TextStyle(
                                color: _gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (filtered.isEmpty)
                          _empty()
                        else
                          ...filtered.asMap().entries.map((entry) {
                            return _profileCard(
                              entry.value,
                              entry.key == 0 && _search.isNotEmpty,
                            );
                          }),
                        const SizedBox(height: 16),
                        const Text(
                          'Rankings depend on available profile, portfolio and review data. Missing data is not treated as a verified achievement.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 10,
                            height: 1.6,
                          ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  Widget _hero(int count) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF30291E),
            Color(0xFF1B1B1C),
            Color(0xFF17191C),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(23),
        border: Border.all(color: _gold.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.hub_rounded, color: _gold, size: 21),
              SizedBox(width: 8),
              Text(
                'REARCHFLOW NETWORK',
                style: TextStyle(
                  color: _gold,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          const Text(
            'Great spaces start\nwith the right people.',
            style: TextStyle(
              color: _ivory,
              fontSize: 24,
              fontWeight: FontWeight.w900,
              height: 1.2,
              letterSpacing: -0.6,
            ),
          ),
          const SizedBox(height: 9),
          const Text(
            'Discover professionals by location, experience and completed work.',
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: _green,
                size: 17,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '$count registered professionals available',
                  style: const TextStyle(
                    color: _ivory,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) => setState(() => _search = value.trim()),
      style: const TextStyle(color: _ivory, fontSize: 13),
      decoration: InputDecoration(
        hintText: 'Try Sohna, Gurugram, villa, interiors...',
        hintStyle: const TextStyle(color: _muted, fontSize: 12),
        prefixIcon: const Icon(Icons.search_rounded, color: _gold),
        suffixIcon: _search.isEmpty
            ? null
            : IconButton(
          onPressed: () {
            _searchController.clear();
            setState(() => _search = '');
          },
          icon: const Icon(Icons.close_rounded, color: _muted),
        ),
        filled: true,
        fillColor: _surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: AppColors.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: _gold),
        ),
      ),
    );
  }

  Widget _categorySelector() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((category) {
          final selected = category == _category;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(category),
              selected: selected,
              showCheckmark: false,
              selectedColor: _gold,
              backgroundColor: _surface,
              side: BorderSide(
                color: selected ? _gold : AppColors.glassBorder,
              ),
              labelStyle: TextStyle(
                color: selected ? Colors.black : _muted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) => setState(() => _category = category),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _sortSelector() {
    return Row(
      children: [
        const Icon(Icons.sort_rounded, color: _muted, size: 18),
        const SizedBox(width: 8),
        const Text(
          'Sort by',
          style: TextStyle(color: _muted, fontSize: 11),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: DropdownButtonFormField<String>(
            value: _sort,
            dropdownColor: _surface,
            style: const TextStyle(color: _ivory, fontSize: 12),
            decoration: InputDecoration(
              filled: true,
              fillColor: _surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.glassBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.glassBorder),
              ),
            ),
            items: const [
              DropdownMenuItem(
                value: 'Best match',
                child: Text('Best match'),
              ),
              DropdownMenuItem(
                value: 'Highest rated',
                child: Text('Highest rated'),
              ),
              DropdownMenuItem(
                value: 'Most projects',
                child: Text('Most projects'),
              ),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _sort = value);
            },
          ),
        ),
      ],
    );
  }

  Widget _profileCard(_ProfessionalData item, bool topMatch) {
    final user = item.user;
    final name = _name(user);
    final profession = _profession(user);
    final company = _string(user, ['company', 'companyName', 'organization']);
    final location = _string(user, ['location', 'city', 'baseLocation']);
    final bio = _string(user, ['bio', 'about']);
    final photo = _string(
      user,
      ['profilePhotoUrl', 'photoURL', 'photoUrl', 'profileImageUrl', 'imageUrl'],
    );
    const email = '';
    const phone = '';
    final experience = _experience(user);
    final completed = _completedProjects(item.projects);
    final rating = item.rating;
    final reviews = item.reviews.length;
    final cover = _projectCover(item.projects);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: topMatch
              ? _gold.withValues(alpha: 0.65)
              : Colors.white.withValues(alpha: 0.07),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (cover.isNotEmpty)
            Image.network(
              cover,
              height: 155,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            )
          else
            Container(
              height: 90,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF30291E), Color(0xFF191A1C)],
                ),
              ),
              child: const Icon(
                Icons.architecture_rounded,
                color: _gold,
                size: 38,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 29,
                      backgroundColor: _gold.withValues(alpha: 0.15),
                      backgroundImage:
                      photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty
                          ? const Icon(
                        Icons.person_rounded,
                        color: _gold,
                        size: 29,
                      )
                          : null,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (topMatch && _search.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(bottom: 5),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _gold.withValues(alpha: 0.13),
                                borderRadius: BorderRadius.circular(30),
                              ),
                              child: const Text(
                                'TOP MATCH',
                                style: TextStyle(
                                  color: _gold,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1,
                                ),
                              ),
                            ),
                          Text(
                            name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: _ivory,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            profession,
                            style: const TextStyle(
                              color: _gold,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (company.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              company,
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
                if (location.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _info(Icons.location_on_outlined, location),
                ],
                if (bio.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    bio,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 11,
                      height: 1.5,
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: _stat(
                        Icons.star_rounded,
                        rating > 0 ? rating.toStringAsFixed(1) : '—',
                        reviews > 0 ? '$reviews reviews' : 'No reviews',
                        _gold,
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        Icons.business_outlined,
                        '$completed',
                        'Completed',
                        _green,
                      ),
                    ),
                    Expanded(
                      child: _stat(
                        Icons.workspace_premium_outlined,
                        experience > 0 ? '$experience+' : '—',
                        'Years exp.',
                        _blue,
                      ),
                    ),
                  ],
                ),
                if (_search.isNotEmpty && item.localProjects > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _green.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Text(
                      '${item.localProjects} completed projects matching "$_search"',
                      style: const TextStyle(
                        color: _green,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                if (item.projects.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'PORTFOLIO',
                    style: TextStyle(
                      color: _muted,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 9),
                  SizedBox(
                    height: 82,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: item.projects.take(6).map((project) {
                        final image = _projectCover([project]);
                        final title = _string(
                          project,
                          ['title', 'projectName', 'name'],
                        );
                        final projectLocation = _string(
                          project,
                          ['location', 'city', 'area'],
                        );

                        return Container(
                          width: 150,
                          margin: const EdgeInsets.only(right: 9),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(
                              color: AppColors.glassBorder,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (image.isNotEmpty)
                                Image.network(
                                  image,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                  const SizedBox.shrink(),
                                ),
                              Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.black.withValues(alpha: 0.05),
                                      Colors.black.withValues(alpha: 0.85),
                                    ],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                ),
                              ),
                              Positioned(
                                left: 8,
                                right: 8,
                                bottom: 7,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      title.isEmpty ? 'Project' : title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (projectLocation.isNotEmpty)
                                      Text(
                                        projectLocation,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 9,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                const SizedBox(height: 15),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _showDetails(item),
                        icon: const Icon(
                          Icons.person_search_rounded,
                          size: 16,
                        ),
                        label: const Text('View profile'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: _gold,
                          side: const BorderSide(color: _gold),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _contact(email, phone),
                        icon: const Icon(Icons.mail_outline_rounded, size: 16),
                        label: const Text('Contact'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: Colors.black,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _projectCover(List<Map<String, dynamic>> projects) {
    for (final project in projects) {
      final direct = _string(
        project,
        ['coverImageUrl', 'imageUrl', 'thumbnailUrl', 'photoUrl'],
      );
      if (direct.isNotEmpty) return direct;

      final images = _strings(
        project['imageUrls'] ?? project['photos'] ?? project['images'],
      );
      if (images.isNotEmpty) return images.first;
    }
    return '';
  }

  Widget _info(IconData icon, String value) {
    return Row(
      children: [
        Icon(icon, color: _muted, size: 15),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: _muted,
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }

  Widget _stat(
      IconData icon,
      String value,
      String label,
      Color color,
      ) {
    return Column(
      children: [
        Icon(icon, color: color, size: 19),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            color: _ivory,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _muted,
            fontSize: 9,
          ),
        ),
      ],
    );
  }

  Widget _empty() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: const Column(
        children: [
          Icon(Icons.person_search_rounded, color: _gold, size: 42),
          SizedBox(height: 12),
          Text(
            'No matching professionals',
            style: TextStyle(
              color: _ivory,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Try a different location, profession or project type.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageScreen(
      String title,
      String message,
      IconData icon,
      ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _gold, size: 42),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _ivory,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 14),
            OutlinedButton(
              onPressed: () => setState(() {}),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(_ProfessionalData item) {
    final user = item.user;
    final photo = _string(
      user,
      ['profilePhotoUrl', 'photoURL', 'photoUrl', 'profileImageUrl', 'imageUrl'],
    );
    final name = _name(user);
    final bio = _string(user, ['bio', 'about']);
    const email = '';
    const phone = '';
    final location = _string(user, ['location', 'city', 'baseLocation']);
    final skills = [
      ..._strings(user['skills']),
      ..._strings(user['specializations']),
      ..._strings(user['expertise']),
    ].toSet().toList();

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.8,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (context, controller) {
              return ListView(
                controller: controller,
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
                children: [
                  Center(
                    child: Container(
                      height: 5,
                      width: 42,
                      decoration: BoxDecoration(
                        color: AppColors.glassBorder,
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: CircleAvatar(
                      radius: 44,
                      backgroundColor: _gold.withValues(alpha: 0.15),
                      backgroundImage:
                      photo.isNotEmpty ? NetworkImage(photo) : null,
                      child: photo.isEmpty
                          ? const Icon(
                        Icons.person_rounded,
                        color: _gold,
                        size: 44,
                      )
                          : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _ivory,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    _profession(user),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _gold,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _stat(
                        Icons.star_rounded,
                        item.rating > 0
                            ? item.rating.toStringAsFixed(1)
                            : '—',
                        '${item.reviews.length} reviews',
                        _gold,
                      ),
                      _stat(
                        Icons.business_outlined,
                        '${_completedProjects(item.projects)}',
                        'Completed projects',
                        _green,
                      ),
                      _stat(
                        Icons.workspace_premium_outlined,
                        _experience(user) > 0
                            ? '${_experience(user)}+'
                            : '—',
                        'Years experience',
                        _blue,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (location.isNotEmpty)
                    _detailLine(Icons.location_on_outlined, location),
                  if (_string(user, ['company', 'companyName']).isNotEmpty)
                    _detailLine(
                      Icons.business_outlined,
                      _string(user, ['company', 'companyName']),
                    ),
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    const Text(
                      'About',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      bio,
                      style: const TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.6,
                      ),
                    ),
                  ],
                  if (skills.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Text(
                      'Expertise',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: skills.map((skill) {
                        return Chip(
                          label: Text(skill),
                          backgroundColor: _gold.withValues(alpha: 0.1),
                          side: BorderSide(
                            color: _gold.withValues(alpha: 0.3),
                          ),
                          labelStyle: const TextStyle(
                            color: _gold,
                            fontSize: 10,
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                  if (item.projects.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    const Text(
                      'Project portfolio',
                      style: TextStyle(
                        color: _ivory,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...item.projects.map((project) {
                      final image = _projectCover([project]);
                      final title = _string(
                        project,
                        ['title', 'projectName', 'name'],
                      );
                      final place = _string(
                        project,
                        ['location', 'city', 'area'],
                      );
                      final description =
                      _string(project, ['description', 'scope']);
                      final status = _string(project, ['status']);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.035),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: AppColors.glassBorder),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (image.isNotEmpty)
                              Image.network(
                                image,
                                height: 170,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                              ),
                            Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    title.isEmpty ? 'Project' : title,
                                    style: const TextStyle(
                                      color: _ivory,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (place.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    _detailLine(
                                      Icons.location_on_outlined,
                                      place,
                                    ),
                                  ],
                                  if (status.isNotEmpty) ...[
                                    const SizedBox(height: 5),
                                    Text(
                                      status,
                                      style: const TextStyle(
                                        color: _green,
                                        fontSize: 10,
                                      ),
                                    ),
                                  ],
                                  if (description.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      description,
                                      style: const TextStyle(
                                        color: _muted,
                                        fontSize: 11,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);

                        final currentUser =
                            FirebaseAuth.instance.currentUser;

                        Navigator.of(this.context).push<bool>(
                          MaterialPageRoute<bool>(
                            builder: (_) {
                              if (currentUser == null) {
                                return MarketplaceAuthScreen(
                                  professionalId: item.id,
                                  professionalName: name,
                                );
                              }

                              return ClientCollaborationRequestScreen(
                                professionalId: item.id,
                                professionalName: name,
                              );
                            },
                          ),
                        ).then((sent) {
                          if (sent == true && mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Collaboration request sent successfully.',
                                ),
                              ),
                            );
                          }
                        });
                      },
                      icon: const Icon(Icons.handshake_outlined),
                      label: const Text('Send Collaboration Request'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push<bool>(
                          this.context,
                          MaterialPageRoute(
                            builder: (_) => ArchitectReviewScreen(
                              professionalId: item.id,
                              professionalName: name,
                            ),
                          ),
                        ).then((submitted) {
                          if (submitted == true && mounted) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text('Review submitted successfully.'),
                              ),
                            );
                          }
                        });
                      },
                      icon: const Icon(Icons.rate_review_outlined),
                      label: const Text('Write a Review'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _gold,
                        side: const BorderSide(color: _gold),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _contact(email, phone);
                      },
                      icon: const Icon(Icons.mail_outline_rounded),
                      label: const Text('Contact professional'),
                      style: FilledButton.styleFrom(
                        backgroundColor: _gold,
                        foregroundColor: Colors.black,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _detailLine(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: _gold, size: 17),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfessionalData {
  final String id;
  final Map<String, dynamic> user;
  final List<Map<String, dynamic>> projects;
  final List<Map<String, dynamic>> reviews;
  final double rating;
  final int localProjects;
  final double score;

  const _ProfessionalData({
    required this.id,
    required this.user,
    required this.projects,
    required this.reviews,
    required this.rating,
    required this.localProjects,
    required this.score,
  });
}

