// ADMIN LIVE TRACKING (map + list) — themed, logic unchanged

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../theme/app_colors.dart';
import '../widgets/status_chip.dart';

class AdminLiveTrackingScreen extends StatefulWidget {
  const AdminLiveTrackingScreen({Key? key}) : super(key: key);

  @override
  State<AdminLiveTrackingScreen> createState() => _AdminLiveTrackingScreenState();
}

class _AdminLiveTrackingScreenState extends State<AdminLiveTrackingScreen> {
  GoogleMapController? _mapController;

  Set<Marker> _markers = {};
  List<QueryDocumentSnapshot> _users = [];

  String? selectedUserId;

  void moveCamera(double lat, double lng) {
    _mapController?.animateCamera(
      CameraUpdate.newCameraPosition(CameraPosition(target: LatLng(lat, lng), zoom: 16)),
    );
  }

  bool isActive(Timestamp lastUpdated) {
    final now = DateTime.now();
    final diff = now.difference(lastUpdated.toDate()).inSeconds;
    return diff <= 10;
  }

  void buildMarkers(List<QueryDocumentSnapshot> docs) {
    Set<Marker> newMarkers = {};

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      final bool active = isActive(data['lastUpdated']);

      newMarkers.add(
        Marker(
          markerId: MarkerId(data['userId']),
          position: LatLng(data['latitude'], data['longitude']),
          infoWindow: InfoWindow(title: data['userName'], snippet: active ? "Active" : "Inactive"),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            active ? BitmapDescriptor.hueGreen : BitmapDescriptor.hueRed,
          ),
        ),
      );
    }

    setState(() {
      _markers = newMarkers;
      _users = docs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text("Live Tracking", style: TextStyle(color: AppColors.primary)),
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance.collection('live_locations').snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                }

                final docs = snapshot.data!.docs;
                buildMarkers(docs);

                return GoogleMap(
                  initialCameraPosition: const CameraPosition(target: LatLng(28.6139, 77.2090), zoom: 12),
                  markers: _markers,
                  onMapCreated: (controller) => _mapController = controller,
                );
              },
            ),
          ),
          Expanded(
            flex: 2,
            child: Container(
              color: AppColors.scaffoldDeep,
              child: _users.isEmpty
                  ? Center(
                child: Text("No one online right now",
                    style: TextStyle(color: Colors.white.withOpacity(0.4))),
              )
                  : ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: _users.length,
                itemBuilder: (context, index) {
                  final user = _users[index].data() as Map<String, dynamic>;
                  final active = isActive(user['lastUpdated']);

                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: (active ? AppColors.success : AppColors.danger).withOpacity(0.2),
                      child: Icon(Icons.person, color: active ? AppColors.success : AppColors.danger),
                    ),
                    title: Text(user['userName'], style: const TextStyle(color: Colors.white)),
                    subtitle: StatusChip(
                      label: active ? "Active" : "Inactive",
                      color: active ? AppColors.success : AppColors.danger,
                    ),
                    trailing: const Icon(Icons.location_on_outlined, color: AppColors.primary),
                    onTap: () {
                      moveCamera(user['latitude'], user['longitude']);
                      setState(() => selectedUserId = user['userId']);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}