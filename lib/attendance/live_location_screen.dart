
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'user_detail_screen.dart';
import '../theme/app_colors.dart';

class LiveLocationScreen extends StatefulWidget {
  const LiveLocationScreen({super.key});

  @override
  State<LiveLocationScreen> createState() => _LiveLocationScreenState();
}

class _LiveLocationScreenState extends State<LiveLocationScreen> {
  GoogleMapController? _mapController;

  static const LatLng _defaultLocation = LatLng(28.6139, 77.2090);

  String? _selectedUserId;

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  double? _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '');
  }

  LatLng? _position(Map<String, dynamic> data) {
    final lat = _number(data['latitude'] ?? data['lat']);
    final lng = _number(data['longitude'] ?? data['lng']);

    if (lat == null || lng == null) return null;
    if (!lat.isFinite || !lng.isFinite) return null;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      return null;
    }

    return LatLng(lat, lng);
  }

  DateTime? _updatedAt(Map<String, dynamic> data) {
    final value = data['lastUpdated'] ?? data['updatedAt'];

    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;

    return null;
  }

  String _timeAgo(DateTime? date) {
    if (date == null) return 'Time unavailable';

    final difference = DateTime.now().difference(date);

    if (difference.isNegative || difference.inSeconds < 30) {
      return 'Just updated';
    }
    if (difference.inMinutes < 1) {
      return '${difference.inSeconds} sec ago';
    }
    if (difference.inHours < 1) {
      return '${difference.inMinutes} min ago';
    }
    if (difference.inDays < 1) {
      return '${difference.inHours} hr ago';
    }

    return '${difference.inDays} days ago';
  }

  Future<void> _openGoogleMaps(LatLng position) async {
    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': '${position.latitude},${position.longitude}',
      },
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        _showMessage('Could not open Google Maps.');
      }
    } catch (_) {
      if (mounted) _showMessage('Could not open Google Maps.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _focusLocation(String userId, LatLng position) {
    setState(() => _selectedUserId = userId);

    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(position, 16),
    );
  }

  void _openUserDetails(String userId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => UserDetailScreen(userId: userId),
      ),
    );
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
          'Live Team Location',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.success.withValues(alpha: 0.25),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.circle,
                  size: 7,
                  color: AppColors.success,
                ),
                SizedBox(width: 6),
                Text(
                  'LIVE',
                  style: TextStyle(
                    color: AppColors.success,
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
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('live_locations')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildMessageState(
              icon: Icons.cloud_off_rounded,
              title: 'Unable to load locations',
              subtitle: 'Check your connection and Firebase permissions.',
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(
                color: AppColors.primary,
              ),
            );
          }

          final docs = [...?snapshot.data?.docs];

          docs.sort((a, b) {
            final dateA = _updatedAt(a.data());
            final dateB = _updatedAt(b.data());

            if (dateA == null && dateB == null) return 0;
            if (dateA == null) return 1;
            if (dateB == null) return -1;

            return dateB.compareTo(dateA);
          });

          final validLocations = <String, LatLng>{};
          final markers = <Marker>{};

          for (final doc in docs) {
            final position = _position(doc.data());

            if (position == null) continue;

            validLocations[doc.id] = position;

            final data = doc.data();
            final name = (data['userName'] ?? 'Team Member').toString();

            markers.add(
              Marker(
                markerId: MarkerId(doc.id),
                position: position,
                infoWindow: InfoWindow(title: name),
                onTap: () {
                  _focusLocation(doc.id, position);
                },
              ),
            );
          }

          final selectedPosition = _selectedUserId == null
              ? null
              : validLocations[_selectedUserId];

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: _summaryCard(
                        icon: Icons.people_alt_rounded,
                        label: 'TEAM RECORDS',
                        value: '${docs.length}',
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _summaryCard(
                        icon: Icons.location_on_rounded,
                        label: 'LOCATIONS',
                        value: '${validLocations.length}',
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: SizedBox(
                    height: 280,
                    width: double.infinity,
                    child: markers.isEmpty
                        ? _buildMapPlaceholder()
                        : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: selectedPosition ??
                            markers.first.position,
                        zoom: 12,
                      ),
                      markers: markers,
                      mapToolbarEnabled: true,
                      zoomControlsEnabled: false,
                      myLocationButtonEnabled: false,
                      compassEnabled: true,
                      onMapCreated: (controller) {
                        _mapController = controller;
                      },
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Team Members',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${validLocations.length} with coordinates',
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: docs.isEmpty
                    ? _buildMessageState(
                  icon: Icons.location_off_outlined,
                  title: 'No location records',
                  subtitle:
                  'Team location records will appear here when saved.',
                )
                    : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final data = doc.data();
                    final position = validLocations[doc.id];
                    final name =
                    (data['userName'] ?? 'Team Member').toString();
                    final updatedAt = _updatedAt(data);
                    final isSelected = _selectedUserId == doc.id;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 11),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: position == null
                              ? () => _openUserDetails(doc.id)
                              : () {
                            _focusLocation(doc.id, position);
                          },
                          borderRadius: BorderRadius.circular(20),
                          child: Ink(
                            padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF24231F)
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.primary.withValues(
                                  alpha: 0.55,
                                )
                                    : AppColors.glassBorder,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  height: 46,
                                  width: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.primary.withValues(
                                      alpha: 0.12,
                                    ),
                                    borderRadius:
                                    BorderRadius.circular(15),
                                  ),
                                  child: const Icon(
                                    Icons.person_pin_circle_rounded,
                                    color: AppColors.primary,
                                    size: 25,
                                  ),
                                ),
                                const SizedBox(width: 13),

                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textPrimary,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        position == null
                                            ? 'Coordinates unavailable'
                                            : '${position.latitude.toStringAsFixed(5)}, '
                                            '${position.longitude.toStringAsFixed(5)}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 10,
                                        ),
                                      ),
                                      const SizedBox(height: 7),
                                      Row(
                                        children: [
                                          const Icon(
                                            Icons.update_rounded,
                                            size: 13,
                                            color: AppColors.primary,
                                          ),
                                          const SizedBox(width: 5),
                                          Expanded(
                                            child: Text(
                                              _timeAgo(updatedAt),
                                              style: const TextStyle(
                                                color: AppColors.primary,
                                                fontSize: 11,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 5),

                                if (position != null)
                                  IconButton(
                                    tooltip: 'Open Google Maps',
                                    onPressed: () =>
                                        _openGoogleMaps(position),
                                    icon: const Icon(
                                      Icons.map_outlined,
                                      color: AppColors.primary,
                                    ),
                                  )
                                else
                                  IconButton(
                                    tooltip: 'View user details',
                                    onPressed: () =>
                                        _openUserDetails(doc.id),
                                    icon: const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                              ],
                            ),
                          ),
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
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.glassBorder),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textHint,
                    fontSize: 8,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapPlaceholder() {
    return Container(
      width: double.infinity,
      color: AppColors.card,
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_searching_rounded,
            size: 42,
            color: AppColors.primary,
          ),
          SizedBox(height: 12),
          Text(
            'Waiting for valid coordinates',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(height: 6),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              'The map will show markers when location data is available.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 76,
              width: 76,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Icon(
                icon,
                color: AppColors.primary,
                size: 36,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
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
