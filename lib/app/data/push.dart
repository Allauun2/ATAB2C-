import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../presentation/booking_history/view/manage_booking_screen.dart';
import '../localization/language_service.dart';
import '../utils/api_utility/api_url.dart';
import 'app_content.dart';
import 'data_controller.dart';
import 'firebase_config.dart';

/// Push notifications. Does nothing until [FirebaseConfig] is filled in.
/// The install's token is sent to the API at start and again after every
/// sign-in or sign-out, so personal messages reach only the signed-in
/// customer. A tap opens what the message points at: a route search, a link,
/// or the booking.
class Push {
  static bool _ready = false;
  static String? _token;
  static const _offersKey = 'pushOffers';

  /// Whether the customer agreed to receive offers. Off until they turn it on;
  /// booking updates and price alerts are sent either way.
  static final RxBool offers = false.obs;

  /// Saves the offers choice here and on the server. Returns the translation
  /// key of the problem, or null when saved; on a problem nothing changes.
  static Future<String?> setOffers(bool on) async {
    if (!_ready) return 'offers.failed';
    if (on) {
      try {
        final p = await FirebaseMessaging.instance.requestPermission();
        if (p.authorizationStatus == AuthorizationStatus.denied) return 'offers.blocked';
      } catch (_) {
        return 'offers.failed';
      }
    }
    final before = offers.value;
    offers.value = on;
    if (!await register()) {
      offers.value = before;
      return 'offers.failed';
    }
    await (await SharedPreferences.getInstance()).setBool(_offersKey, on);
    return null;
  }

  static Future<void> init() async {
    offers.value = (await SharedPreferences.getInstance()).getBool(_offersKey) ?? false;
    final options = FirebaseConfig.current;
    if (options == null || _ready) return;
    try {
      await Firebase.initializeApp(options: options);
      final fm = FirebaseMessaging.instance;
      await fm.requestPermission();
      _ready = true;
      fm.onTokenRefresh.listen((t) {
        _token = t;
        register();
      });
      FirebaseMessaging.onMessageOpenedApp.listen(_open);
      FirebaseMessaging.onMessage.listen(_showInApp);
      final first = await fm.getInitialMessage();
      if (first != null) Future.delayed(const Duration(seconds: 2), () => _open(first));
      await register();
    } catch (e) {
      debugPrint('Push not available: $e');
    }
  }

  /// Links this install to whoever is signed in now (or to nobody).
  /// True when the server has saved it.
  static Future<bool> register() async {
    if (!_ready) return false;
    try {
      _token ??= await FirebaseMessaging.instance.getToken();
      if (_token == null) return false;
      final dc = Get.put(DataController());
      final res = await http.post(
        Uri.parse('${baseURL}api/Push/register'),
        headers: {
          'Content-Type': 'application/json',
          if (dc.myLoggedIn.value && dc.myToken.value.isNotEmpty) 'authorization': 'Bearer ${dc.myToken.value}',
        },
        body: json.encode({
          'token': _token,
          'platform': defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android',
          'language': LanguageService.isSomali ? 'so' : 'en',
          'offers': offers.value,
        }),
      );
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('Push register failed: $e');
      return false;
    }
  }

  static void _showInApp(RemoteMessage m) {
    final n = m.notification;
    if (n == null) return;
    Get.snackbar(n.title ?? '', n.body ?? '',
        snackPosition: SnackPosition.TOP,
        duration: const Duration(seconds: 5),
        margin: const EdgeInsets.all(12),
        backgroundColor: Colors.white,
        onTap: (_) => _open(m));
  }

  static void _open(RemoteMessage m) {
    final d = m.data;
    switch (d['type']) {
      case 'booking':
        Get.to(() => ManageBookingScreen(pnr: d['pnr']));
      case 'route':
      case 'url':
        Get.until((r) => r.isFirst);
        Get.put(AppContentController()).open(AppContentItem(
          id: 0,
          placement: 'push',
          title: '${d['to'] ?? ''}',
          fromAirport: d['from'],
          toAirport: d['to'],
          linkUrl: d['url'],
        ));
    }
  }
}
