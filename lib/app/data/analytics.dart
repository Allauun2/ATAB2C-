import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../utils/api_utility/api_url.dart';
import 'data_controller.dart';

/// Tells the BackOffice dashboard how the app is used: app_open, search and
/// select_fare, with a route as detail. Each install has a random id; nothing
/// personal is sent beyond the signed-in account the API already knows.
/// Fire and forget: analytics never slows or breaks the app.
class Analytics {
  static String? _install;

  static Future<String> _installId() async {
    if (_install != null) return _install!;
    final prefs = await SharedPreferences.getInstance();
    _install = prefs.getString('installId');
    if (_install == null) {
      _install = const Uuid().v4();
      await prefs.setString('installId', _install!);
    }
    return _install!;
  }

  static Future<void> track(String name, [String? detail]) async {
    try {
      final dc = Get.put(DataController());
      await http.post(
        Uri.parse('${baseURL}api/Analytics/events'),
        headers: {
          'Content-Type': 'application/json',
          if (dc.myLoggedIn.value && dc.myToken.value.isNotEmpty) 'authorization': 'Bearer ${dc.myToken.value}',
        },
        body: json.encode({
          'installId': await _installId(),
          'platform': kIsWeb ? 'web' : defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
          'events': [
            {'name': name, if (detail != null) 'detail': detail}
          ],
        }),
      );
    } catch (_) {}
  }
}
