import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';

/// FR-SUP-003. Everything SafarPlus offers, by category, saying whether each
/// is booked in the app or handled on request by the team.
class TravelServicesScreen extends StatefulWidget {
  const TravelServicesScreen({super.key});

  @override
  State<TravelServicesScreen> createState() => _TravelServicesScreenState();
}

class _Service {
  const _Service(this.category, this.nameKey, this.bodyKey, {this.inApp = false});
  final String category, nameKey, bodyKey;
  final bool inApp;
}

class _TravelServicesScreenState extends State<TravelServicesScreen> {
  static const _travel = 'services.catTravel';
  static const _support = 'services.catSupport';
  static const _cargo = 'services.catCargo';
  static const _extras = 'services.catExtras';

  static const _services = [
    _Service(_travel, 'services.flights', 'services.flightsBody', inApp: true),
    _Service(_travel, 'services.packages', 'services.packagesBody'),
    _Service(_travel, 'services.hajj', 'services.hajjBody'),
    _Service(_travel, 'services.hotels', 'services.hotelsBody'),
    _Service(_support, 'services.transfers', 'services.transfersBody'),
    _Service(_support, 'services.carRental', 'services.carRentalBody'),
    _Service(_support, 'services.lounges', 'services.loungesBody'),
    _Service(_support, 'services.visa', 'services.visaBody'),
    _Service(_support, 'services.insurance', 'services.insuranceBody'),
    _Service(_support, 'services.assistance', 'services.assistanceBody'),
    _Service(_cargo, 'services.cargo', 'services.cargoBody'),
    _Service(_extras, 'services.vouchers', 'services.vouchersBody'),
  ];

  String? _category;

  List<_Service> get _shown => _category == null
      ? _services
      : _services.where((s) => s.category == _category).toList();

  @override
  Widget build(BuildContext context) {
    final categories = <String>{for (final s in _services) s.category}.toList();
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(
              title: 'services.title'.tr,
              subtitle: '${_shown.length} ${'services.shown'.tr}',
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _chip('services.all'.tr, _category == null,
                      () => setState(() => _category = null)),
                  for (final c in categories)
                    _chip(c.tr, _category == c,
                        () => setState(() => _category = c)),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: SpCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      for (var i = 0; i < _shown.length; i++) ...[
                        if (i > 0) const Divider(height: 1, color: Sp.line),
                        _row(_shown[i]),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, bool on, VoidCallback onTap) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: on ? Sp.ink : Sp.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: on ? Sp.ink : Sp.line),
            ),
            child: Text(label,
                style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: on ? Colors.white : Sp.ink)),
          ),
        ),
      );

  Widget _row(_Service s) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.nameKey.tr, style: Sp.h3),
                  const SizedBox(height: 2),
                  Text(s.bodyKey.tr, style: Sp.small),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: s.inApp ? Sp.blueTint : Sp.canvas,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                s.inApp ? 'services.inApp'.tr : 'services.onRequest'.tr,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: s.inApp ? Sp.blue : Sp.muted),
              ),
            ),
          ],
        ),
      );
}
