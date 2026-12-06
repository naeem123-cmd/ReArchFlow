
// File generated and configured for Android and Web.
// ignore_for_file: type=lint

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;

      case TargetPlatform.iOS:
      case TargetPlatform.macOS:
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        throw UnsupportedError(
          'Firebase is not configured for this platform.',
        );

      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDK45sbC9na_coDEoT1AgoypcxxjHg6SaE',
    appId: '1:861557384742:android:8b4bd061f2d198349ee8e7',
    messagingSenderId: '861557384742',
    projectId: 'rearchflow-app',
    databaseURL:
    'https://rearchflow-app-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'rearchflow-app.firebasestorage.app',
  );

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBcgsyDL997FaraChAdjxssbFlKZtEejuw',
    appId: '1:861557384742:web:498cfeaf058e32169ee8e7',
    messagingSenderId: '861557384742',
    projectId: 'rearchflow-app',
    authDomain: 'rearchflow-app.firebaseapp.com',
    databaseURL:
    'https://rearchflow-app-default-rtdb.asia-southeast1.firebasedatabase.app',
    storageBucket: 'rearchflow-app.firebasestorage.app',
  );
}
