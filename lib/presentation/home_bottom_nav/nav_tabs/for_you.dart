import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/sp_api.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';

/// A search the customer ran, kept on this phone (last five).
class RecentSearch {
  const RecentSearch({
    required this.from,
    required this.fromName,
    required this.to,
    required this.toName,
    required this.depart,
    this.back,
    this.adults = 1,
    this.children = 0,
    this.infants = 0,
  });

  final String from, fromName, to, toName;
  final DateTime depart;
  final DateTime? back;
  final int adults, children, infants;

  static const _key = 'recentSearches';

  Map<String, dynamic> toJson() => {
        'from': from, 'fromName': fromName, 'to': to, 'toName': toName,
        'depart': depart.toIso8601String(), 'back': back?.toIso8601String(),
        'adults': adults, 'children': children, 'infants': infants,
      };

  factory RecentSearch.fromJson(Map<String, dynamic> j) => RecentSearch(
        from: '${j['from']}', fromName: '${j['fromName']}', to: '${j['to']}', toName: '${j['toName']}',
        depart: DateTime.parse('${j['depart']}'),
        back: j['back'] == null ? null : DateTime.tryParse('${j['back']}'),
        adults: j['adults'] ?? 1, children: j['children'] ?? 0, infants: j['infants'] ?? 0,
      );

  String get _id => '$from-$to-${depart.toIso8601String()}-${back?.toIso8601String()}';

  /// Newest first; searches for dates that have passed are dropped.
  static Future<List<RecentSearch>> load() async {
    final today = DateTime.now();
    final raw = (await SharedPreferences.getInstance()).getStringList(_key) ?? const [];
    final list = <RecentSearch>[];
    for (final s in raw) {
      try {
        final r = RecentSearch.fromJson(json.decode(s) as Map<String, dynamic>);
        if (!r.depart.isBefore(DateTime(today.year, today.month, today.day))) list.add(r);
      } catch (_) {}
    }
    return list;
  }

  static Future<void> save(RecentSearch search) async {
    final kept = (await load()).where((r) => r._id != search._id).take(4);
    await (await SharedPreferences.getInstance())
        .setStringList(_key, [for (final r in [search, ...kept]) json.encode(r.toJson())]);
  }
}

/// Home screen "For you": recent searches, routes picked for this customer, and
/// the promo codes they can use.
class ForYouSection extends StatefulWidget {
  const ForYouSection({required this.onRoute, required this.onRecent, super.key});

  final void Function(String from, String to) onRoute;
  final void Function(RecentSearch search) onRecent;

  @override
  State<ForYouSection> createState() => _ForYouSectionState();
}

class _ForYouSectionState extends State<ForYouSection> {
  List<RecentSearch> _recent = const [];
  List _routes = const [], _offers = const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final recent = await RecentSearch.load();
    if (mounted) setState(() => _recent = recent);
    try {
      final d = await SpApi.get('api/Personalization') as Map;
      if (mounted) {
        setState(() {
          _routes = (d['routes'] as List?) ?? const [];
          _offers = (d['offers'] as List?) ?? const [];
        });
      }
    } catch (_) {
      // Offline or older API: the section just shows less.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_recent.isEmpty && _routes.isEmpty && _offers.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Text('forYou.title'.tr, style: Sp.h1),
          ),
          if (_recent.isNotEmpty) ...[
            _label('forYou.recent'.tr),
            _row([for (final r in _recent) _recentChip(r)]),
          ],
          if (_routes.isNotEmpty) ...[
            _label('forYou.routes'.tr),
            _row([for (final r in _routes) _routeChip(r as Map)]),
          ],
          if (_offers.isNotEmpty) ...[
            _label('forYou.offers'.tr),
            SizedBox(
              height: 118,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 18),
                itemCount: _offers.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, i) => _offerCard(_offers[i] as Map),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
        child: Text(text, style: Sp.small),
      );

  Widget _row(List<Widget> chips) => SizedBox(
        height: 44,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          itemCount: chips.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => chips[i],
        ),
      );

  Widget _chip(IconData icon, String text, String? note, VoidCallback onTap) => Material(
        color: Sp.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999), side: const BorderSide(color: Sp.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                Icon(icon, size: 16, color: Sp.blue),
                const SizedBox(width: 6),
                Text(text, style: const TextStyle(fontWeight: FontWeight.w700, color: Sp.ink)),
                if (note != null) ...[
                  const SizedBox(width: 6),
                  Text(note, style: const TextStyle(fontSize: 12, color: Sp.muted)),
                ],
              ],
            ),
          ),
        ),
      );

  Widget _recentChip(RecentSearch r) {
    final f = DateFormat('d MMM');
    return _chip(Icons.history_rounded, '${r.from} → ${r.to}',
        [f.format(r.depart), if (r.back != null) f.format(r.back!)].join(' – '), () => widget.onRecent(r));
  }

  Widget _routeChip(Map r) => _chip(
        r['reason'] == 'again'
            ? Icons.replay_rounded
            : r['reason'] == 'watching'
                ? Icons.notifications_active_outlined
                : Icons.trending_up_rounded,
        '${r['from']} → ${r['to']}',
        'forYou.reason.${r['reason']}'.tr,
        () => widget.onRoute('${r['from']}', '${r['to']}'),
      );

  String _discount(Map o) {
    final v = num.tryParse('${o['discountValue']}') ?? 0;
    final value = v == v.roundToDouble() ? '${v.toInt()}' : v.toStringAsFixed(2);
    return o['discountType'] == 'Fixed'
        ? 'forYou.offFixed'.trParams({'amount': '\$$value'})
        : 'forYou.offPercent'.trParams({'percent': value});
  }

  Widget _offerCard(Map o) {
    final ends = DateTime.tryParse('${o['endDate']}');
    final route = o['toAirport'] != null ? '${o['fromAirport'] ?? '…'} → ${o['toAirport']}' : null;
    return SizedBox(
      width: 230,
      child: SpCard(
        onTap: () async {
          await Clipboard.setData(ClipboardData(text: '${o['code']}'));
          if (!mounted) return;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('forYou.copied'.trParams({'code': '${o['code']}'}))));
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                SpTag(_discount(o)),
                const Spacer(),
                const Icon(Icons.copy_rounded, size: 16, color: Sp.muted),
              ],
            ),
            const SizedBox(height: 6),
            Text('${o['code']}', style: Sp.h3),
            Text(
              [
                if (o['description'] != null) '${o['description']}',
                if (route != null) route,
                if (ends != null) 'forYou.until'.trParams({'date': DateFormat('d MMM').format(ends.toLocal())}),
              ].join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Sp.small,
            ),
          ],
        ),
      ),
    );
  }
}
