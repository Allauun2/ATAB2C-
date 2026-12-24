import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/configs/sp.dart';
import '../../app/data/sp_api.dart';
import '../../app/utils/custom_widgets/sp_widgets.dart';

/// The customer's SafarPlus wallet: cashback, promotional and travel credit,
/// and what they spent on bookings. Credit is used at payment.
class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  /// Balance in USD, or 0 when it cannot be read (guests, offline).
  static Future<double> balance() async {
    try {
      final w = await SpApi.get('api/Wallet/me');
      return double.tryParse('${w['balance']}') ?? 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  Map? _wallet;
  String? _error;

  static String money(num v) => '\$${NumberFormat('#,##0.00').format(v)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final w = await SpApi.get('api/Wallet/me');
      if (mounted) setState(() => _wallet = w as Map);
    } catch (_) {
      if (mounted) setState(() => _error = 'common.error'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = (_wallet?['transactions'] as List?) ?? [];
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(title: 'wallet.title'.tr, subtitle: 'wallet.subtitle'.tr),
            Expanded(
              child: _wallet == null
                  ? Center(
                      child: _error != null
                          ? Text(_error!, style: Sp.body)
                          : const CircularProgressIndicator())
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: Sp.hero,
                              borderRadius: BorderRadius.circular(Sp.rLg),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('wallet.balance'.tr,
                                    style: const TextStyle(color: Colors.white70)),
                                const SizedBox(height: 4),
                                Text(money(double.tryParse('${_wallet!['balance']}') ?? 0),
                                    style: const TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                                const SizedBox(height: 8),
                                Text('wallet.howToUse'.tr,
                                    style: const TextStyle(color: Colors.white, fontSize: 13)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text('wallet.history'.tr, style: Sp.h2),
                          const SizedBox(height: 8),
                          if (rows.isEmpty)
                            SpCard(child: Text('wallet.empty'.tr, style: Sp.small))
                          else
                            SpCard(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Column(
                                children: [
                                  for (var i = 0; i < rows.length; i++) ...[
                                    if (i > 0) const Divider(height: 1, color: Sp.line),
                                    _row(rows[i] as Map),
                                  ],
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(Map t) {
    final amount = double.tryParse('${t['amount']}') ?? 0;
    final date = DateTime.tryParse('${t['createdDate']}');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          SpIconTile(amount >= 0 ? Icons.add_rounded : Icons.flight_takeoff_rounded, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('wallet.kind.${t['kind']}'.tr, style: Sp.h3),
                Text(
                    [
                      if (t['description'] != null) '${t['description']}',
                      if (date != null) DateFormat('d MMM yyyy').format(date.toLocal()),
                    ].join(' · '),
                    style: Sp.small),
              ],
            ),
          ),
          Text('${amount >= 0 ? '+' : '-'}${money(amount.abs())}',
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  color: amount >= 0 ? Sp.green : Sp.ink)),
        ],
      ),
    );
  }
}
