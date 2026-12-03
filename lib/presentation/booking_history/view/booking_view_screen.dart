import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../controller/share_ticket_controller.dart';
import '../model/search_PNR_model.dart';
import 'eticket_screen.dart';

/// FR-TRP-003..008. One booking in full: the reference and its status, every
/// flight with the airline's own reference, what can be done with it, the
/// passengers, the contact and what was paid.
class BookingViewScreen extends StatelessWidget {
  const BookingViewScreen({
    required this.booking,
    this.openEticket = false,
    super.key,
  });

  final SearchPNRModel booking;
  final bool openEticket;

  bool get _cancelled => '${booking.status}'.toLowerCase().contains('cancel');

  static String _money(dynamic v) =>
      NumberFormat('#,##0.00').format(double.tryParse('$v') ?? 0);

  static String _date(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '' : DateFormat('EEE, dd MMM yyyy').format(d);
  }

  static String _time(String? value) {
    if (value == null || value.isEmpty) return '';
    final d = DateTime.tryParse(value);
    if (d != null) return DateFormat('HH:mm').format(d);
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  @override
  Widget build(BuildContext context) {
    if (openEticket) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_cancelled) {
          Get.to(() => EticketScreen(booking: booking));
        }
      });
    }
    final flights = booking.flights ?? <Flights>[];
    final passengers = [
      for (final f in flights) ...(f.passengers ?? <Passengers>[])
    ];
    final lead = passengers.isEmpty ? null : passengers.first;

    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(
              title: 'booking.title'.tr,
              subtitle: '${booking.parentPnr ?? ''}',
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                children: [
                  _headCard(context, flights),
                  const SizedBox(height: 14),
                  // FR-TRP-005, FR-TRP-008
                  if (!_cancelled) _actions(context),
                  if (_cancelled) ...[
                    _cancelledNote(),
                    const SizedBox(height: 14),
                    // FR-TRP-008: only the receipt stays open.
                    Center(
                      child: _action(Icons.receipt_long_outlined,
                          'booking.receipt'.tr,
                          () => showReceiptSheet(context, booking)),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (passengers.isNotEmpty) _passengers(passengers),
                  if (lead != null) ...[
                    const SizedBox(height: 12),
                    _contact(lead),
                  ],
                  const SizedBox(height: 12),
                  _price(),
                  if (!_cancelled) ...[
                    const SizedBox(height: 16),
                    SpButton(
                      label: 'booking.cancel'.tr,
                      style: SpButtonStyle.outline,
                      onPressed: () => _askSupport(context, 'booking.cancel'.tr),
                    ),
                    const SizedBox(height: 10),
                    Text('booking.rulesNote'.tr,
                        textAlign: TextAlign.center, style: Sp.small),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headCard(BuildContext context, List<Flights> flights) => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('confirm.reference'.tr, style: Sp.small),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          SelectableText('${booking.parentPnr ?? ''}',
                              style: const TextStyle(
                                  fontSize: 25,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2,
                                  color: Sp.ink)),
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.copy_rounded,
                                size: 17, color: Sp.muted),
                            tooltip: 'confirm.copy'.tr,
                            onPressed: () => Clipboard.setData(
                                ClipboardData(text: '${booking.parentPnr}')),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SpTag(
                  '${booking.status ?? ''}',
                  color: _cancelled ? Sp.red : Sp.green,
                  background:
                      _cancelled ? const Color(0xFFFDEDEA) : Sp.greenTint,
                ),
              ],
            ),
            for (final f in flights) ...[
              const Divider(height: 22, color: Sp.line),
              _flight(f, f.outBound),
              if (f.inBound != null) ...[
                const SizedBox(height: 12),
                _flight(f, f.inBound),
              ],
            ],
            const Divider(height: 22, color: Sp.line),
            Text(
              '${'booking.bookedOn'.tr} ${_date(booking.bookingDate)} '
              '${'booking.onTheApp'.tr}',
              style: Sp.small,
            ),
          ],
        ),
      );

  Widget _flight(Flights f, OutBound? b) {
    if (b == null) return const SizedBox.shrink();
    final seg = b.segments?.first;
    final stops = (b.segments?.length ?? 1) - 1;
    final bag = '${b.baggageAllowance ?? ''}'.trim();
    final cabin = '${seg?.cabinType ?? ''}'.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpAirlineBadge('${seg?.airlineName ?? ''}', size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      '${seg?.airlineName ?? ''} ${seg?.flightNumber ?? ''}'
                          .trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Sp.h3),
                  Text(
                    [
                      _date(b.departureDateTime),
                      if (cabin.isNotEmpty) cabin,
                      if (bag.isNotEmpty) bag,
                    ].where((s) => s.isNotEmpty).join(', '),
                    style: Sp.small,
                  ),
                ],
              ),
            ),
            if ('${f.bookingReference ?? ''}'.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('booking.airlineRef'.tr, style: Sp.small),
                  Text('${f.bookingReference}',
                      style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Sp.ink)),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _point(_time(b.departureTime ?? b.departureDateTime),
                '${b.departureAirport ?? ''} ${seg?.departure ?? b.departure ?? ''}'
                    .trim(),
                CrossAxisAlignment.start),
            Expanded(
              child: Center(
                child: SpHop(
                    duration: _duration(int.tryParse('${b.duration}') ?? 0),
                    width: 110),
              ),
            ),
            _point(_time(b.arrivalTime ?? b.arrivalDateTime),
                '${b.arrivalAirport ?? ''} ${b.segments?.last.arrival ?? b.arrival ?? ''}'
                    .trim(),
                CrossAxisAlignment.end),
          ],
        ),
        if (stops > 0) ...[
          const SizedBox(height: 8),
          Text(
              '$stops ${'results.stopIn'.tr} ${b.segments?.first.arrival ?? ''}',
              style: Sp.small),
        ],
      ],
    );
  }

  static String _duration(int minutes) {
    if (minutes <= 0) return '';
    final h = minutes ~/ 60, m = minutes % 60;
    return h == 0 ? '${m}m' : (m == 0 ? '${h}h' : '${h}h ${m}m');
  }

  Widget _point(String time, String place, CrossAxisAlignment a) => Column(
        crossAxisAlignment: a,
        children: [
          Text(time,
              style: const TextStyle(
                  fontSize: 19, fontWeight: FontWeight.w800, color: Sp.ink)),
          SizedBox(
            width: 92,
            child: Text(place,
                textAlign: a == CrossAxisAlignment.end
                    ? TextAlign.end
                    : TextAlign.start,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Sp.small),
          ),
        ],
      );

  // FR-TRP-005
  Widget _actions(BuildContext context) => Wrap(
        spacing: 10,
        runSpacing: 10,
        alignment: WrapAlignment.center,
        children: [
          _action(Icons.description_outlined, 'booking.eticket'.tr,
              () => Get.to(() => EticketScreen(booking: booking))),
          _action(Icons.calendar_today_outlined, 'booking.reschedule'.tr,
              () => _askSupport(context, 'booking.reschedule'.tr)),
          _action(Icons.receipt_long_outlined, 'booking.receipt'.tr,
              () => showReceiptSheet(context, booking)),
          _action(Icons.chat_bubble_outline_rounded, 'booking.whatsapp'.tr,
              () => SpSupport.whatsapp(message: _summary())),
          _action(Icons.mail_outline_rounded, 'booking.email'.tr,
              () => _emailDialog(context)),
        ],
      );

  Widget _action(IconData icon, String label, VoidCallback onTap) => SizedBox(
        width: 96,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(Sp.rMd),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: Sp.surface,
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  boxShadow: Sp.card,
                ),
                child: Icon(icon, size: 22, color: Sp.blue),
              ),
              const SizedBox(height: 6),
              Text(label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, fontWeight: FontWeight.w600, color: Sp.ink)),
            ],
          ),
        ),
      );

  Widget _cancelledNote() => SpCard(
        child: Row(
          children: [
            const SpIconTile(Icons.info_outline_rounded,
                color: Sp.red, background: Color(0xFFFDEDEA)),
            const SizedBox(width: 12),
            Expanded(child: Text('booking.cancelledNote'.tr, style: Sp.body)),
          ],
        ),
      );

  Widget _passengers(List<Passengers> passengers) => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('booking.passengers'.tr, style: Sp.h2),
            for (final p in passengers) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            '${p.title ?? ''} ${p.firstName ?? ''} ${p.lastName ?? ''}'
                                .trim(),
                            style: Sp.h3),
                        if ('${p.bookingReference ?? ''}'.isNotEmpty)
                          Text(
                              '${'booking.ticket'.tr} ${p.bookingReference}',
                              style: Sp.small),
                      ],
                    ),
                  ),
                  if ('${p.type ?? ''}'.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: Sp.canvas,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('${p.type}',
                          style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Sp.muted)),
                    ),
                ],
              ),
            ],
          ],
        ),
      );

  Widget _contact(Passengers lead) => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('booking.contact'.tr, style: Sp.h2),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                      '${lead.firstName ?? ''} ${lead.lastName ?? ''}'.trim(),
                      style: Sp.body),
                ),
                Text(
                    '${lead.phoneCountryCode ?? ''} ${lead.phone ?? ''}'.trim(),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600, color: Sp.ink)),
              ],
            ),
            if ('${lead.email ?? ''}'.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('${lead.email}', style: Sp.small),
            ],
          ],
        ),
      );

  Widget _price() {
    final fare = double.tryParse('${booking.ticketAmount}') ?? 0;
    final tax = double.tryParse('${booking.taxAmount}') ?? 0;
    final total = double.tryParse('${booking.totalAmount}') ?? 0;
    return SpCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('payment.breakdown'.tr, style: Sp.h2),
          const SizedBox(height: 10),
          _row('results.cabin'.tr, '\$${_money(fare)}'),
          _row('passenger.taxesAndFees'.tr, '\$${_money(tax)}'),
          const Divider(height: 20, color: Sp.line),
          _row('passenger.total'.tr, '\$${_money(total)}', strong: true),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {bool strong = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(label, style: strong ? Sp.h3 : Sp.body)),
            Text(value,
                style: TextStyle(
                    fontSize: strong ? 18 : 14.5,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                    color: Sp.ink)),
          ],
        ),
      );

  String _summary() {
    final f = (booking.flights ?? <Flights>[]).firstOrNull;
    final b = f?.outBound;
    return '${'booking.title'.tr}: ${booking.parentPnr}\n'
        '${b?.departure ?? ''} - ${b?.arrival ?? ''} '
        '${_date(b?.departureDateTime)} ${_time(b?.departureTime)}';
  }

  /// Sends the itinerary to an email address (FR-TKT-008).
  void _emailDialog(BuildContext context) {
    final controller = TextEditingController();
    final share = Get.put(ShareTicketController());
    Get.dialog(AlertDialog(
      title: Text('booking.emailTitle'.tr),
      content: TextField(
        controller: controller,
        keyboardType: TextInputType.emailAddress,
        autofocus: true,
        decoration: InputDecoration(labelText: 'register.email'.tr),
      ),
      actions: [
        TextButton(onPressed: Get.back, child: Text('common.cancel'.tr)),
        TextButton(
          onPressed: () {
            final email = controller.text.trim();
            if (email.isEmpty) return;
            share.shareTicket('${booking.parentPnr}', email);
          },
          child: Text('booking.send'.tr),
        ),
      ],
    ));
  }

  void _askSupport(BuildContext context, String what) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(what, style: Sp.h1),
            const SizedBox(height: 8),
            Text('booking.supportBody'.tr, style: Sp.body),
            const SizedBox(height: 18),
            SpButton(
              label: 'more.support'.tr,
              icon: Icons.chat_bubble_outline_rounded,
              style: SpButtonStyle.green,
              onPressed: () {
                Navigator.of(ctx).pop();
                SpSupport.whatsapp(
                    message: '$what - ${booking.parentPnr}');
              },
            ),
          ],
        ),
      ),
    );
  }
}
