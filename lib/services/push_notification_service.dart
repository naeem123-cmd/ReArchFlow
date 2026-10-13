import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PushNotificationService {

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  /// 🔥 INIT
  Future<void> init() async {

    /// Permission
    NotificationSettings settings = await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    print("Permission: ${settings.authorizationStatus}");

    /// 🔥 GET TOKEN
    String? token = await _fcm.getToken();
    print("FCM TOKEN: $token");

    /// 🔥 SAVE TOKEN TO FIRESTORE
    final user = FirebaseAuth.instance.currentUser;

    if (user != null && token != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'fcmToken': token,
      });
    }

    /// 🔥 FOREGROUND LISTENER
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print("Foreground Notification:");
      print("Title: ${message.notification?.title}");
      print("Body: ${message.notification?.body}");
    });

    /// 🔥 CLICK NOTIFICATION
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      print("Notification Clicked");
    });
  }

  /// 🔥 BACKGROUND HANDLER
  static Future<void> backgroundHandler(RemoteMessage message) async {
    print("Background Notification: ${message.notification?.title}");
  }
}