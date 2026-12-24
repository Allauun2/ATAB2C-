import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/configs/sp.dart';
import '../../app/data/sp_api.dart';
import '../../app/utils/custom_widgets/sp_widgets.dart';

/// Refer and earn: share your invite code, or enter a friend's before your
/// first booking. Both get wallet credit when the friend's first payment goes
/// through.
class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});

  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  Map? _data;
  String? _error;
  bool _busy = false;
  final _friendCode = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _friendCode.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final d = await SpApi.get('api/Referral/me');
      if (mounted) setState(() => _data = d as Map);
    } catch (_) {
      if (mounted) setState(() => _error = 'common.error'.tr);
    }
  }

  String _money(String key) {
    final v = num.tryParse('${_data?[key]}') ?? 0;
    return '\$${v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(2)}';
  }

  String get _code => '${_data?['code'] ?? ''}';

  String get _message => 'referral.shareText'.trParams({'code': _code, 'amount': _money('rewardForFriend')});

  void _snack(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _claim() async {
    final code = _friendCode.text.trim();
    if (code.isEmpty) return;
    setState(() => _busy = true);
    try {
      await SpApi.post('api/Referral/claim', {'code': code});
      _friendCode.text = '';
      _snack('referral.claimed'.tr);
      await _load();
    } on SpApiError catch (e) {
      _snack(e.message.isEmpty ? 'common.error'.tr : e.message);
    } catch (_) {
      _snack('common.error'.tr);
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
            SpHeader(title: 'referral.title'.tr, subtitle: 'referral.subtitle'.tr),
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
    final on = (num.tryParse('${_data!['rewardForYou']}') ?? 0) > 0 ||
        (num.tryParse('${_data!['rewardForFriend']}') ?? 0) > 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(gradient: Sp.hero, borderRadius: BorderRadius.circular(Sp.rLg)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                  on
                      ? 'referral.pitch'.trParams({
                          'you': _money('rewardForYou'),
                          'friend': _money('rewardForFriend'),
                        })
                      : 'referral.pitchOff'.tr,
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              Text('referral.yourCode'.tr, style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(_code,
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 2)),
                  const Spacer(),
                  IconButton(
                    tooltip: 'referral.copy'.tr,
                    icon: const Icon(Icons.copy_rounded, color: Colors.white),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: _code));
                      _snack('referral.copied'.tr);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Sp.ink),
                  icon: const Icon(Icons.chat_rounded),
                  label: Text('referral.shareWhatsapp'.tr),
                  onPressed: () => launchUrl(
                      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(_message)}'),
                      mode: LaunchMode.externalApplication),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SpCard(
          child: Row(
            children: [
              _stat('${_data!['invited']}', 'referral.invited'.tr),
              _stat('${_data!['rewarded']}', 'referral.booked'.tr),
              _stat(_money('earned'), 'referral.earned'.tr),
            ],
          ),
        ),
        if (_data!['canEnterCode'] == true) ...[
          const SizedBox(height: 12),
          SpCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('referral.haveCode'.tr, style: Sp.h3),
                const SizedBox(height: 4),
                Text('referral.haveCodeHint'.tr, style: Sp.small),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _friendCode,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          hintText: 'SP…',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(Sp.rMd)),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: _busy ? null : _claim,
                      child: Text(_busy ? '…' : 'promo.apply'.tr),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _stat(String value, String label) => Expanded(
        child: Column(
          children: [
            Text(value, style: Sp.h2),
            const SizedBox(height: 2),
            Text(label, style: Sp.small, textAlign: TextAlign.center),
          ],
        ),
      );
}
