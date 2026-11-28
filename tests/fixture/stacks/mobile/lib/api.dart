import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  final storage = const FlutterSecureStorage();

  Future<void> saveSession(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('locale', 'pl');
    await storage.write(key: 'refresh_token', value: token);
  }

  HttpClient insecureClient() {
    final client = HttpClient();
    client.badCertificateCallback = (X509Certificate cert, String host, int port) => true;
    return client;
  }

  void trace(String token) {
    debugPrint('session token: $token');
    debugPrint('request finished');
  }
}
