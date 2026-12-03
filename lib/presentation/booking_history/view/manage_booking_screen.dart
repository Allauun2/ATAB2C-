import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../controller/search_PNR_controller.dart';
import '../model/search_PNR_model.dart';
import 'booking_view_screen.dart';

/// FR-MNG. Any customer, with or without an account, finds a booking with
/// its reference and the last name of a passenger. Opened with a reference
/// already in hand (a trip saved on this phone, or the confirmation screen),
/// it looks the booking up straight away.
class ManageBookingScreen extends StatefulWidget {
  const ManageBookingScreen({
    super.key,
    this.pnr,
    this.eticket = false,
  });

  final String? pnr;

  /// FR-MNG-004: "Get e-ticket" uses the same lookup and opens the e-ticket.
  final bool eticket;

  @override
  State<ManageBookingScreen> createState() => _ManageBookingScreenState();
}

class _ManageBookingScreenState extends State<ManageBookingScreen> {
  final _controller = Get.put(SearchPNRController());
  final _reference = TextEditingController();
  final _lastName = TextEditingController();

  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final pnr = widget.pnr;
    if (pnr != null && pnr.isNotEmpty) {
      _reference.text = pnr;
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _find(checkName: false));
    }
  }

  @override
  void dispose() {
    _reference.dispose();
    _lastName.dispose();
    super.dispose();
  }

  /// FR-MNG-002: neither field is case sensitive.
  Future<void> _find({bool checkName = true}) async {
    final reference = _reference.text.trim().toUpperCase();
    final lastName = _lastName.text.trim();
    if (reference.isEmpty) {
      setState(() => _error = 'manage.errReference'.tr);
      return;
    }
    if (checkName && lastName.isEmpty) {
      setState(() => _error = 'manage.errLastName'.tr);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    await _controller.fetchPNR(reference);
    if (!mounted) return;
    final booking = _controller.searchPNRModel.value;
    final found = booking.flights != null && booking.flights!.isNotEmpty;
    // The API has no last-name check of its own, so the name is matched on
    // what comes back. It guards a mistyped reference, not the data: the
    // check belongs in the API before this is relied on.
    final matches = !checkName ||
        _passengerNames(booking)
            .any((n) => n.toLowerCase() == lastName.toLowerCase());
    setState(() => _busy = false);
    if (!found || !matches) {
      // FR-MNG-003
      setState(() => _error = 'manage.notFound'.tr);
      return;
    }
    await Get.off(() => BookingViewScreen(
          booking: booking,
          openEticket: widget.eticket,
        ));
  }

  List<String> _passengerNames(SearchPNRModel booking) => [
        for (final f in booking.flights ?? <Flights>[])
          for (final p in f.passengers ?? <Passengers>[]) '${p.lastName ?? ''}'
      ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(
              title: widget.eticket ? 'manage.eticketTitle'.tr : 'manage.title'.tr,
              subtitle: widget.eticket
                  ? 'manage.eticketSubtitle'.tr
                  : 'manage.subtitle'.tr,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  SpCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextField(
                          controller: _reference,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: _box('manage.reference'.tr),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _lastName,
                          textInputAction: TextInputAction.search,
                          decoration: _box('manage.lastName'.tr),
                          onChanged: (_) => setState(() => _error = null),
                          onSubmitted: (_) => _find(),
                        ),
                        if (_error != null) ...[
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              const Icon(Icons.error_outline_rounded,
                                  size: 16, color: Sp.red),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(_error!,
                                    style: const TextStyle(
                                        fontSize: 12.5, color: Sp.red)),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
                        SpButton(
                          label: 'manage.find'.tr,
                          style: SpButtonStyle.navy,
                          busy: _busy,
                          onPressed: _find,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Center(child: Text('manage.hint'.tr, style: Sp.small)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _box(String label) => InputDecoration(
        labelText: label,
        filled: true,
        fillColor: Sp.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Sp.rMd),
          borderSide: const BorderSide(color: Sp.line, width: 1.4),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Sp.rMd),
          borderSide: const BorderSide(color: Sp.line, width: 1.4),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(Sp.rMd),
          borderSide: const BorderSide(color: Sp.ink, width: 1.6),
        ),
      );
}
