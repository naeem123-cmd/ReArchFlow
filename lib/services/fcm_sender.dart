import 'dart:convert';
import 'package:http/http.dart' as http;

class FCMSender {
  static const String _serverKey =
      'PASTE_YOUR_FIREBASE_SERVER_KEY_HERE';

  static Future<void> send({
    required String token,
    required String title,
    required String body,
  }) async {
    await http.post(
      Uri.parse('https://fcm.googleapis.com/fcm/send'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'key=$_serverKey',
      },
      body: jsonEncode({
        'to': token,
        'notification': {
          'title': title,
          'body': body,
        },
      }),
    );
  }
}
