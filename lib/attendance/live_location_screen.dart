import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import 'user_detail_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class LiveLocationScreen extends StatefulWidget {
  const LiveLocationScreen({super.key});

  @override
  State<LiveLocationScreen> createState() =>
      _LiveLocationScreenState();
}

class _LiveLocationScreenState extends State<LiveLocationScreen> {
  GoogleMapController? mapController;

  static const LatLng _defaultLocation = LatLng(28.6139, 77.2090);

  @override
  void dispose() {
    mapController?.dispose();
    super.dispose();
  }

  Future<void> _openGoogleMaps(double lat, double lng) async {
    final uri = Uri.https(
      'www.google.com',
      '/maps/search/',
      {
        'api': '1',
        'query': '$lat,$lng',
      },
    );

    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Google Maps.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not open Google Maps.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        title: const Text(
          'Live Team Location',
          style: TextStyle(color: AppColors.primary),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: StreamBuilder<
            QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('live_locations')
              .orderBy('updatedAt', descending: true)
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting &&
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
                        size: 42,
                        color: Colors.redAccent,
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Unable to load live locations.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${snapshot.error}',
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

            final docs = snapshot.data?.docs ?? [];

            if (docs.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.location_off_outlined,
                      size: 56,
                      color: Colors.white.withOpacity(0.25),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No active users',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            final Set<Marker> markers = {};
            final Map<String, LatLng> validLocations = {};

            for (final doc in docs) {
              final data = doc.data();
              final rawLat = data['lat'];
              final rawLng = data['lng'];

              if (rawLat is! num || rawLng is! num) continue;

              final lat = rawLat.toDouble();
              final lng = rawLng.toDouble();

              if (!lat.isFinite ||
                  !lng.isFinite ||
                  lat < -90 ||
                  lat > 90 ||
                  lng < -180 ||
                  lng > 180) {
                continue;
              }

              final name = (data['userName'] ?? 'User').toString();
              final position = LatLng(lat, lng);

              validLocations[doc.id] = position;

              markers.add(
                Marker(
                  markerId: MarkerId(doc.id),
                  position: position,
                  infoWindow: InfoWindow(title: name),
                  onTap: () {
                    mapController?.animateCamera(
                      CameraUpdate.newLatLngZoom(position, 15),
                    );
                  },
                ),
              );
            }

            final initialPosition = markers.isNotEmpty
                ? markers.first.position
                : _defaultLocation;

            return Column(
              children: [
                SizedBox(
                  height: 250,
                  width: double.infinity,
                  child: GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: initialPosition,
                      zoom: 12,
                    ),
                    markers: markers,
                    onMapCreated: (controller) {
                      mapController = controller;
                    },
                    myLocationButtonEnabled: false,
                    mapToolbarEnabled: true,
                    zoomControlsEnabled: true,
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.people_alt_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Team Locations',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      Text(
                        '${docs.length} records',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(
                      16,
                      8,
                      16,
                      24,
                    ),
                    itemCount: docs.length,
                    itemBuilder: (context, index) {
                      final doc = docs[index];
                      final data = doc.data();

                      final name =
                      (data['userName'] ?? 'User').toString();

                      final position = validLocations[doc.id];
                      final timestamp = data['updatedAt'];

                      String timeText = 'Time unavailable';

                      if (timestamp is Timestamp) {
                        final time = timestamp.toDate();
                        final secondsAgo = DateTime.now()
                            .difference(time)
                            .inSeconds;

                        if (secondsAgo < 0) {
                          timeText = 'Just updated';
                        } else if (secondsAgo < 60) {
                          timeText = '$secondsAgo sec ago';
                        } else if (secondsAgo < 3600) {
                          timeText = '${secondsAgo ~/ 60} min ago';
                        } else if (secondsAgo < 86400) {
                          timeText = '${secondsAgo ~/ 3600} hr ago';
                        } else {
                          timeText = '${secondsAgo ~/ 86400} days ago';
                        }
                      }

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GlassCard(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserDetailScreen(
                                  userId: doc.id,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              CircleAvatar(
                                backgroundColor:
                                AppColors.primary.withOpacity(0.15),
                                child: const Icon(
                                  Icons.person_pin_circle_outlined,
                                  color: AppColors.primary,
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
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 6),

                                    if (position != null) ...[
                                      Text(
                                        '${position.latitude.toStringAsFixed(5)}, '
                                            '${position.longitude.toStringAsFixed(5)}',
                                        style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ] else
                                      const Text(
                                        'Coordinates unavailable',
                                        style: TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 11,
                                        ),
                                      ),

                                    const SizedBox(height: 5),

                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time_rounded,
                                          size: 14,
                                          color: AppColors.primary,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            timeText,
                                            style: const TextStyle(
                                              color: AppColors.primary,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),

                              if (position != null)
                                IconButton(
                                  tooltip: 'Open in Google Maps',
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    color: AppColors.primary,
                                  ),
                                  onPressed: () => _openGoogleMaps(
                                    position.latitude,
                                    position.longitude,
                                  ),
                                )
                              else
                                const SizedBox(width: 12),

                              const Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.circle,
                                    size: 9,
                                    color: AppColors.success,
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Active',
                                    style: TextStyle(
                                      color: AppColors.success,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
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
    );
  }
}