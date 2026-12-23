import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;

import '../utils/api_utility/api_url.dart';
import 'data_controller.dart';

/// The API refused or could not be reached; [message] is its reason when it gave one.
class SpApiError implements Exception {
  SpApiError(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Small JSON helper for the SafarPlus feature endpoints (wallet, rewards,
/// alerts…): sends the signed-in token, decodes the answer, and turns an
/// error answer into [SpApiError] with the API's own text.
class SpApi {
  static Future<Map<String, String>> _headers() async {
    final dc = Get.put(DataController());
    if (dc.myToken.value.isEmpty) await dc.loadMyData();
    return {
      'Content-Type': 'application/json',
      if (dc.myToken.value.isNotEmpty) 'authorization': 'Bearer ${dc.myToken.value}',
    };
  }

  static Future<dynamic> get(String path) async =>
      _decode(await http.get(Uri.parse('$baseURL$path'), headers: await _headers()));

  static Future<dynamic> post(String path, [Object? body]) async => _decode(await http.post(
      Uri.parse('$baseURL$path'),
      headers: await _headers(),
      body: json.encode(body ?? {})));

  static Future<dynamic> delete(String path) async =>
      _decode(await http.delete(Uri.parse('$baseURL$path'), headers: await _headers()));

  static dynamic _decode(http.Response res) {
    dynamic data;
    try {
      data = res.body.isEmpty ? null : json.decode(res.body);
    } catch (_) {}
    if (res.statusCode >= 200 && res.statusCode < 300) return data;
    throw SpApiError(data is Map ? '${data['error'] ?? data['title'] ?? ''}' : '');
  }
}
