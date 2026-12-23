import 'dart:convert';

import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'sp_api.dart';

/// Display currency. Fares come from the API in USD and are always paid in USD
/// (EVC Plus); a customer can choose to see them in another currency while
/// browsing, at the rates set in the BackOffice (api/Currency).
class Money {
  static const _key = 'displayCurrency';

  static String code = 'USD';
  static String symbol = '\$';
  static double rate = 1;

  /// Currencies on offer besides USD: {code, name, symbol, ratePerUsd}.
  static List<Map> available = [];

  static bool get isUsd => code == 'USD';

  /// Restores the choice at once, then refreshes rates from the API.
  static Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    try {
      final saved = prefs.getString(_key);
      if (saved != null) _apply(json.decode(saved) as Map);
    } catch (_) {}
    try {
      available = List<Map>.from(await SpApi.get('api/Currency') as List);
      if (!isUsd) {
        final fresh = available.where((c) => c['code'] == code).toList();
        await use(fresh.isEmpty ? null : fresh.first);
      }
    } catch (_) {
      // Offline: keep the last rate.
    }
  }

  static void _apply(Map? c) {
    final r = double.tryParse('${c?['ratePerUsd']}') ?? 0;
    if (c == null || r <= 0) {
      code = 'USD';
      symbol = '\$';
      rate = 1;
    } else {
      code = '${c['code']}';
      symbol = '${c['symbol'] ?? c['code']}';
      rate = r;
    }
  }

  /// Picks a currency from [available]; null goes back to USD.
  static Future<void> use(Map? c) async {
    _apply(c);
    final prefs = await SharedPreferences.getInstance();
    if (isUsd) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, json.encode({'code': code, 'symbol': symbol, 'ratePerUsd': rate}));
    }
  }

  static String _format(num v, int decimals) =>
      NumberFormat(decimals > 0 ? '#,##0.${'0' * decimals}' : '#,##0').format(v);

  /// A USD amount in the chosen currency. Large-unit currencies drop the cents.
  static String show(num usd, {int decimals = 2}) {
    if (isUsd) return '\$${_format(usd, decimals)}';
    return '$symbol ${_format(usd * rate, rate >= 20 ? 0 : decimals)}';
  }

  /// Always in USD: what is actually charged.
  static String usd(num v) => '\$${_format(v, 2)}';
}
