import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class AttendanceService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Timer? _locationTimer;

  /// 🔥 OFFICE LOCATION (LATER USE)
  static const double officeLat = 28.6139;
  static const double officeLng = 77.2090;
  static const double allowedRadius = 150;

  /// 🔥 LOCATION PERMISSION
  Future<Position> _getLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception("Location services OFF ❌");
    }

    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied) {
      throw Exception("Location permission denied ❌");
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception("Enable location from settings ❌");
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  /// 🔥 CHECK-IN
  Future<void> checkIn({
    required String userId,
    required String userName,
    required String role,
  }) async {
    final today = DateTime.now();
    final dateId = "${today.year}-${today.month}-${today.day}-$userId";

    final docRef = _db.collection('attendance').doc(dateId);

    final existing = await docRef.get();

    if (existing.exists) {
      throw Exception("Already checked in today");
    }

    /// 📍 GET LOCATION
    Position position = await _getLocation();

    print("USER LAT: ${position.latitude}");
    print("USER LNG: ${position.longitude}");

    /// 🔴 MOCK CHECK
    if (position.isMocked) {
      throw Exception("Fake location detected ❌");
    }

    /// 🔥 DISTANCE CHECK (OPTIONAL)
    double distance = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      officeLat,
      officeLng,
    );

    print("DISTANCE: $distance");

    /// ❌ DISABLED FOR NOW
    // if (distance > allowedRadius) {
    //   throw Exception("You are not at office location ❌");
    // }

    /// ✅ SAVE ATTENDANCE
    await docRef.set({
      'userId': userId,
      'userName': userName,
      'role': role,
      'checkIn': Timestamp.now(),
      'checkOut': null,
      'totalHours': 0,
      'lat': position.latitude,
      'lng': position.longitude,
      'date': Timestamp.fromDate(
        DateTime(today.year, today.month, today.day),
      ),
    });

    /// 🔥 START LIVE TRACKING
    startLiveTracking(userId, userName);
  }

  /// 🔥 LIVE TRACKING (FIXED)
  static void startLiveTracking(String userId, String userName) {
    _locationTimer?.cancel();

    _locationTimer =
        Timer.periodic(const Duration(seconds: 5), (timer) async {
          try {
            Position position = await Geolocator.getCurrentPosition(
              desiredAccuracy: LocationAccuracy.high,
            );

            final data = {
              'userId': userId,
              'userName': userName,

              /// ✅ FIXED FIELD NAMES
              'latitude': position.latitude,
              'longitude': position.longitude,
              'lastUpdated': FieldValue.serverTimestamp(),
            };

            /// 🔥 LIVE LOCATION (PER USER)
            await FirebaseFirestore.instance
                .collection('live_locations')
                .doc(userId)
                .set(data);

            /// 🔥 HISTORY
            await FirebaseFirestore.instance
                .collection('location_history')
                .add({
              ...data,
              'timestamp': FieldValue.serverTimestamp(),
            });

          } catch (e) {
            print("TRACK ERROR: $e");
          }
        });
  }

  /// 🔴 STOP TRACKING
  static void stopLiveTracking() {
    _locationTimer?.cancel();
  }

  /// 🔥 CHECK-OUT
  Future<void> checkOut({
    required String userId,
  }) async {
    final today = DateTime.now();
    final dateId = "${today.year}-${today.month}-${today.day}-$userId";

    final docRef = _db.collection('attendance').doc(dateId);

    final doc = await docRef.get();

    if (!doc.exists) {
      throw Exception("Check-in not found");
    }

    final data = doc.data() as Map<String, dynamic>;

    final checkInTime = (data['checkIn'] as Timestamp).toDate();
    final now = DateTime.now();

    final hours = now.difference(checkInTime).inMinutes / 60;

    await docRef.update({
      'checkOut': Timestamp.now(),
      'totalHours': double.parse(hours.toStringAsFixed(2)),
    });

    /// 🔥 STOP TRACKING
    stopLiveTracking();

    /// 🔥 OPTIONAL: REMOVE FROM LIVE
    await FirebaseFirestore.instance
        .collection('live_locations')
        .doc(userId)
        .delete();
  }

  /// 🔥 TODAY ATTENDANCE
  Stream<DocumentSnapshot> getTodayAttendance(String userId) {
    final today = DateTime.now();
    final dateId = "${today.year}-${today.month}-${today.day}-$userId";

    return _db.collection('attendance').doc(dateId).snapshots();
  }
}