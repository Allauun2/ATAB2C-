import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/configs/sp.dart';
import '../../app/data/sp_api.dart';
import '../../app/utils/custom_widgets/sp_widgets.dart';

/// SafarPlus Rewards: points, tier and its benefits, and turning points into
/// wallet credit.
class LoyaltyScreen extends StatefulWidget {
  const LoyaltyScreen({super.key});

  @override
  State<LoyaltyScreen> createState() => _LoyaltyScreenState();
}

class _LoyaltyScreenState extends State<LoyaltyScreen> {
  Map? _data;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await SpApi.get('api/Loyalty/me');
      if (mounted) setState(() => _data = d as Map);
    } catch (_) {
      if (mounted) setState(() => _error = 'common.error'.tr);
    }
  }

  num _n(String key) => num.tryParse('${_data?[key]}') ?? 0;

  Future<void> _redeem() async {
    final points = _n('points').toInt();
    final value = _n('pointValueUsd');
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('loyalty.redeemTitle'.tr),
        content: Text('loyalty.redeemConfirm'.trParams({
          'points': '$points',
          'amount': '\$${(points * value).toStringAsFixed(2)}',
        })),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text('common.cancel'.tr)),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text('loyalty.redeem'.tr)),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _busy = true);
    try {
      final d = await SpApi.post('api/Loyalty/redeem', {'points': points});
      if (!mounted) return;
      setState(() => _data = d as Map);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('loyalty.redeemed'.tr)));
    } on SpApiError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message.isEmpty ? 'common.error'.tr : e.message)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(title: 'loyalty.title'.tr, subtitle: 'loyalty.subtitle'.tr),
            Expanded(
              child: _data == null
                  ? Center(
                      child: _error != null
                          ? Text(_error!, style: Sp.body)
                          : const CircularProgressIndicator())
                  : RefreshIndicator(onRefresh: _load, child: _body()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final tier = '${_data!['tier']}';
    final points = _n('points').toInt();
    final perUsd = _n('pointsPerUsd');
    final value = _n('pointValueUsd');
    final min = _n('minRedeem').toInt();
    final next = _data!['nextTier'];
    final history = (_data!['history'] as List?) ?? [];
    final canRedeem = value > 0 && points > 0 && points >= min;

    if (perUsd <= 0 && points == 0) {
      return ListView(padding: const EdgeInsets.all(16), children: [
        SpCard(child: Text('loyalty.off'.tr, style: Sp.body)),
      ]);
    }

    return ListView(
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
              Row(
                children: [
                  Text('loyalty.points'.tr, style: const TextStyle(color: Colors.white70)),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('loyalty.tier.$tier'.tr,
                        style: const TextStyle(fontWeight: FontWeight.w800, color: Sp.ink, fontSize: 12)),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(NumberFormat('#,##0').format(points),
                  style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white)),
              if (value > 0)
                Text('loyalty.worth'.trParams({'amount': '\$${(points * value).toStringAsFixed(2)}'}),
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              if (next != null) ...[
                const SizedBox(height: 10),
                Text(
                    'loyalty.toNext'.trParams({
                      'points': '${_data!['pointsToNextTier']}',
                      'tier': 'loyalty.tier.$next'.tr,
                    }),
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        SpCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('loyalty.how'.tr, style: Sp.h3),
              const SizedBox(height: 6),
              if (perUsd > 0)
                Text('loyalty.earnRule'.trParams({'points': perUsd.toString()}), style: Sp.small),
              Text('loyalty.tierRule'.tr, style: Sp.small),
              if (value > 0)
                Text('loyalty.redeemRule'.trParams({'min': '$min'}), style: Sp.small),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: canRedeem && !_busy ? _redeem : null,
                  child: Text(_busy ? '…' : 'loyalty.redeemAll'.tr),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('wallet.history'.tr, style: Sp.h2),
        const SizedBox(height: 8),
        SpCard(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: history.isEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text('loyalty.empty'.tr, style: Sp.small))
              : Column(
                  children: [
                    for (var i = 0; i < history.length; i++) ...[
                      if (i > 0) const Divider(height: 1, color: Sp.line),
                      _row(history[i] as Map),
                    ],
                  ],
                ),
        ),
      ],
    );
  }

  Widget _row(Map h) {
    final p = int.tryParse('${h['points']}') ?? 0;
    final date = DateTime.tryParse('${h['createdDate']}');
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('loyalty.kind.${h['kind']}'.tr, style: Sp.h3),
                Text(
                    [
                      if (h['description'] != null) '${h['description']}',
                      if (date != null) DateFormat('d MMM yyyy').format(date.toLocal()),
                    ].join(' · '),
                    style: Sp.small),
              ],
            ),
          ),
          Text('${p >= 0 ? '+' : ''}$p',
              style: TextStyle(fontWeight: FontWeight.w800, color: p >= 0 ? Sp.green : Sp.ink)),
        ],
      ),
    );
  }
}
