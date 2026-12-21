import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/api_utility/api_url.dart';

/// A banner, pop-up, offer or featured destination managed in the BackOffice
/// (GET api/AppContent/live), so marketing changes need no app release.
class AppContentItem {
  const AppContentItem({
    required this.id,
    required this.placement,
    required this.title,
    this.body,
    this.imageUrl,
    this.badge,
    this.fromAirport,
    this.toAirport,
    this.linkUrl,
  });

  final int id;
  final String placement; // banner | popup | offer | destination
  final String title;
  final String? body, imageUrl, badge, fromAirport, toAirport, linkUrl;

  factory AppContentItem.fromJson(Map<String, dynamic> j) => AppContentItem(
        id: (j['id'] as num?)?.toInt() ?? 0,
        placement: j['placement'] ?? '',
        title: j['title'] ?? '',
        body: j['body'],
        imageUrl: j['imageUrl'],
        badge: j['badge'],
        fromAirport: j['fromAirport'],
        toAirport: j['toAirport'],
        linkUrl: j['linkUrl'],
      );
}

/// Loads the live content once per app start. The last answer is kept so the
/// home screen fills instantly next time and still has content offline.
/// Failures are silent: the home screen falls back to its built-in content.
class AppContentController extends GetxController {
  static const _cacheKey = 'appContentCache';
  static const _seenPopupsKey = 'seenPopups';

  final items = <AppContentItem>[].obs;

  /// Something outside the home screen (a push tap) asks it to open an item.
  final pending = Rxn<AppContentItem>();

  void open(AppContentItem item) => pending.value = item;

  List<AppContentItem> of(String placement) =>
      items.where((i) => i.placement == placement).toList();

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    _apply(prefs.getString(_cacheKey));
    try {
      final response = await http
          .get(Uri.parse('${baseURL}api/AppContent/live'))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode == 200 && _apply(response.body)) {
        await prefs.setString(_cacheKey, response.body);
      }
    } catch (_) {
      // Keep whatever the cache gave us.
    }
  }

  bool _apply(String? body) {
    if (body == null) return false;
    try {
      items.value = (json.decode(body) as List)
          .map((e) => AppContentItem.fromJson(e))
          .toList();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// The first live pop-up this device has not shown yet, marked as shown.
  Future<AppContentItem?> takeUnseenPopup() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = prefs.getStringList(_seenPopupsKey) ?? [];
    for (final p in of('popup')) {
      if (!seen.contains('${p.id}')) {
        await prefs.setStringList(_seenPopupsKey, [...seen, '${p.id}']);
        return p;
      }
    }
    return null;
  }
}
