import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';

class UserDetailScreen extends StatelessWidget {
  final String userId;

  const UserDetailScreen({
    super.key,
    required this.userId,
  });

  Future<void> _openGoogleMaps(
      BuildContext context,
      double lat,
      double lng,
      ) async {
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

      if (!launched && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open Google Maps.'),
          ),
        );
      }
    } catch (_) {
      if (!context.mounted) return;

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
          'User Tracking',
          style: TextStyle(color: AppColors.primary),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: StreamBuilder<
            DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('live_locations')
              .doc(userId)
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
                  child: Text(
                    'Unable to load user location.\n${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
              );
            }

            final data = snapshot.data?.data();

            if (data == null) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.person_off_outlined,
                      size: 56,
                      color: Colors.white.withOpacity(0.25),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'No location data found',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            final name = (data['userName'] ?? 'User').toString();
            final rawLat = data['lat'];
            final rawLng = data['lng'];
            final timestamp = data['updatedAt'];

            double? lat;
            double? lng;

            if (rawLat is num && rawLng is num) {
              final parsedLat = rawLat.toDouble();
              final parsedLng = rawLng.toDouble();

              if (parsedLat.isFinite &&
                  parsedLng.isFinite &&
                  parsedLat >= -90 &&
                  parsedLat <= 90 &&
                  parsedLng >= -180 &&
                  parsedLng <= 180) {
                lat = parsedLat;
                lng = parsedLng;
              }
            }

            String timeText = 'Time unavailable';

            if (timestamp is Timestamp) {
              final time = timestamp.toDate();
              final seconds = DateTime.now()
                  .difference(time)
                  .inSeconds;

              if (seconds < 0) {
                timeText = 'Just updated';
              } else if (seconds < 60) {
                timeText = '$seconds sec ago';
              } else if (seconds < 3600) {
                timeText = '${seconds ~/ 60} min ago';
              } else if (seconds < 86400) {
                timeText = '${seconds ~/ 3600} hr ago';
              } else {
                timeText = '${seconds ~/ 86400} days ago';
              }
            }

            final initial = name.trim().isNotEmpty
                ? name.trim()[0].toUpperCase()
                : 'U';

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 24,
                        backgroundColor:
                        AppColors.primary.withOpacity(0.15),
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.my_location_rounded,
                              color: AppColors.primary,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              'Current Location',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        _detailRow(
                          'Latitude',
                          lat?.toStringAsFixed(6) ?? 'Unavailable',
                        ),
                        const SizedBox(height: 12),

                        _detailRow(
                          'Longitude',
                          lng?.toStringAsFixed(6) ?? 'Unavailable',
                        ),
                        const SizedBox(height: 12),

                        _detailRow('Last updated', timeText),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      icon: const Icon(
                        Icons.map_outlined,
                        color: Colors.black,
                      ),
                      label: const Text(
                        'Open in Google Maps',
                        style: TextStyle(
                          color: Colors.black,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: lat != null && lng != null
                          ? () => _openGoogleMaps(context, lat!, lng!)
                          : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        disabledBackgroundColor:
                        AppColors.textSecondary.withOpacity(0.25),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  if (lat == null || lng == null)
                    const Text(
                      'Google Maps is unavailable because valid coordinates '
                          'have not been saved for this user.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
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

  Widget _detailRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textHint,
              fontSize: 13,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}