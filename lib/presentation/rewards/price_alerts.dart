import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../app/configs/sp.dart';
import '../../app/data/data_controller.dart';
import '../../app/data/sp_api.dart';
import '../../app/utils/custom_widgets/sp_widgets.dart';
import '../auth/view/login_screen.dart';

final _api = DateFormat('yyyy-MM-dd');

/// Bell on the results screen: track this trip's fare.
class TrackPriceButton extends StatefulWidget {
  const TrackPriceButton({
    required this.from,
    required this.to,
    required this.departDate,
    this.returnDate,
    this.adults = 1,
    super.key,
  });

  final String from, to;
  final DateTime departDate;
  final DateTime? returnDate;
  final int adults;

  @override
  State<TrackPriceButton> createState() => _TrackPriceButtonState();
}

class _TrackPriceButtonState extends State<TrackPriceButton> {
  bool _on = false, _busy = false;

  @override
  void didUpdateWidget(TrackPriceButton old) {
    super.didUpdateWidget(old);
    if (old.departDate != widget.departDate) _on = false;
  }

  Future<void> _track() async {
    final messenger = ScaffoldMessenger.of(context);
    if (!Get.put(DataController()).myLoggedIn.value) {
      messenger.showSnackBar(SnackBar(
        content: Text('alerts.signIn'.tr),
        action: SnackBarAction(label: 'alerts.signInAction'.tr, onPressed: () => Get.to(() => LoginScreen())),
      ));
      return;
    }
    setState(() => _busy = true);
    try {
      await SpApi.post('api/PriceAlert', {
        'fromAirport': widget.from,
        'toAirport': widget.to,
        'departDate': _api.format(widget.departDate),
        if (widget.returnDate != null) 'returnDate': _api.format(widget.returnDate!),
        'adults': widget.adults,
      });
      setState(() => _on = true);
      messenger.showSnackBar(SnackBar(content: Text('alerts.tracking'.tr)));
    } on SpApiError catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message.isEmpty ? 'common.error'.tr : e.message)));
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text('common.error'.tr)));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Material(
        color: _on ? Sp.blue : Sp.surface,
        shape: const CircleBorder(side: BorderSide(color: Sp.line)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _busy || _on ? null : _track,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Tooltip(
              message: 'alerts.track'.tr,
              child: Icon(_on ? Icons.notifications_active_rounded : Icons.notifications_none_rounded,
                  color: _on ? Colors.white : Sp.ink, size: 20),
            ),
          ),
        ),
      );
}

/// The trips the customer is watching, under More.
class PriceAlertsScreen extends StatefulWidget {
  const PriceAlertsScreen({super.key});

  @override
  State<PriceAlertsScreen> createState() => _PriceAlertsScreenState();
}

class _PriceAlertsScreenState extends State<PriceAlertsScreen> {
  List? _alerts;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final a = await SpApi.get('api/PriceAlert/me');
      if (mounted) setState(() => _alerts = a as List);
    } catch (_) {
      if (mounted) setState(() => _error = 'common.error'.tr);
    }
  }

  Future<void> _remove(Map a) async {
    try {
      await SpApi.delete('api/PriceAlert/${a['id']}');
      setState(() => _alerts!.remove(a));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('common.error'.tr)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Sp.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SpHeader(title: 'alerts.title'.tr, subtitle: 'alerts.subtitle'.tr),
              Expanded(
                child: _alerts == null
                    ? Center(
                        child: _error != null ? Text(_error!, style: Sp.body) : const CircularProgressIndicator())
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                          children: [
                            if (_alerts!.isEmpty)
                              SpCard(child: Text('alerts.empty'.tr, style: Sp.body))
                            else
                              SpCard(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Column(children: [
                                  for (var i = 0; i < _alerts!.length; i++) ...[
                                    if (i > 0) const Divider(height: 1, color: Sp.line),
                                    _row(_alerts![i] as Map),
                                  ],
                                ]),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          ),
        ),
      );

  Widget _row(Map a) {
    final depart = DateTime.tryParse('${a['departDate']}');
    final back = DateTime.tryParse('${a['returnDate']}');
    final drop = num.tryParse('${a['dropPercent']}');
    final f = DateFormat('d MMM');
    String status;
    Color color = Sp.muted;
    if (drop == null) {
      status = 'alerts.watching'.tr;
    } else if (drop > 0) {
      status = 'alerts.down'.trParams({'percent': '${drop.round()}'});
      color = Sp.green;
    } else if (drop < 0) {
      status = 'alerts.up'.trParams({'percent': '${(-drop).round()}'});
    } else {
      status = 'alerts.same'.tr;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          const SpIconTile(Icons.notifications_active_outlined, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${a['fromAirport']} → ${a['toAirport']}', style: Sp.h3),
                Text(
                    [
                      if (depart != null) f.format(depart),
                      if (back != null) f.format(back),
                    ].join(' – '),
                    style: Sp.small),
                Text(status, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'alerts.remove'.tr,
            icon: const Icon(Icons.close_rounded, color: Sp.muted),
            onPressed: () => _remove(a),
          ),
        ],
      ),
    );
  }
}
