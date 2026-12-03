import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/configs/app_links.dart';
import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../model/search_PNR_model.dart';

/// FR-TKT. The e-ticket as a document: who is travelling, on what, what was
/// paid, and a QR code of the booking reference. Only confirmed bookings
/// have one (FR-TKT-006).
class EticketScreen extends StatelessWidget {
  const EticketScreen({required this.booking, super.key});

  final SearchPNRModel booking;

  bool get _cancelled => '${booking.status}'.toLowerCase().contains('cancel');

  static String money(dynamic v) =>
      NumberFormat('#,##0.00').format(double.tryParse('$v') ?? 0);

  static String date(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '' : DateFormat('EEE, dd MMM yyyy').format(d);
  }

  static String shortDate(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '' : DateFormat('EEE d MMM').format(d);
  }

  static String time(String? value) {
    if (value == null || value.isEmpty) return '';
    final d = DateTime.tryParse(value);
    if (d != null) return DateFormat('HH:mm').format(d);
    return value.length >= 5 ? value.substring(0, 5) : value;
  }

  @override
  Widget build(BuildContext context) {
    final flights = booking.flights ?? <Flights>[];
    final passengers = [
      for (final f in flights) ...(f.passengers ?? <Passengers>[])
    ];

    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(
              title: 'eticket.title'.tr,
              subtitle: '${booking.parentPnr ?? ''}',
            ),
            Expanded(
              child: _cancelled
                  // FR-MNG-004, FR-TKT-006
                  ? _noTicket()
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                      children: [
                        SpCard(
                          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _brandRow(),
                              const SizedBox(height: 16),
                              _referenceRow(),
                              const SizedBox(height: 18),
                              _section('eticket.passengers'.tr),
                              _passengerTable(passengers),
                              const SizedBox(height: 16),
                              _section('eticket.itinerary'.tr),
                              for (final f in flights) ...[
                                _itinerary(f, f.outBound),
                                if (f.inBound != null) _itinerary(f, f.inBound),
                              ],
                              const SizedBox(height: 16),
                              _section('eticket.fareAndPayment'.tr),
                              _money('eticket.fare'.tr, booking.ticketAmount),
                              _money('passenger.taxesAndFees'.tr,
                                  booking.taxAmount),
                              _money('eticket.totalPaid'.tr,
                                  booking.totalAmount,
                                  strong: true),
                              const SizedBox(height: 14),
                              const Divider(height: 1, color: Sp.line),
                              const SizedBox(height: 12),
                              Text(
                                  '${'eticket.contact'.tr} ${AppLinks.supportPhone}. '
                                  '${'eticket.issuedBy'.tr}',
                                  style: Sp.small),
                              const SizedBox(height: 10),
                              Text('eticket.terms'.tr, style: Sp.small),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        SpButton(
                          label: 'booking.receipt'.tr,
                          style: SpButtonStyle.outline,
                          icon: Icons.receipt_long_outlined,
                          onPressed: () => showReceiptSheet(context, booking),
                        ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noTicket() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.block_rounded, size: 44, color: Sp.muted),
              const SizedBox(height: 14),
              Text('eticket.cancelledTitle'.tr,
                  textAlign: TextAlign.center, style: Sp.h2),
              const SizedBox(height: 6),
              Text('eticket.cancelledBody'.tr,
                  textAlign: TextAlign.center, style: Sp.body),
            ],
          ),
        ),
      );

  Widget _brandRow() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('SafarPlus',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Sp.ink)),
                Text('splash.tagline'.tr, style: Sp.small),
              ],
            ),
          ),
          // FR-TKT-005
          QrImageView(
            data: '${booking.parentPnr ?? ''}',
            size: 78,
            padding: EdgeInsets.zero,
            backgroundColor: Colors.white,
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(left: 10),
              child: Text('eticket.documentName'.tr,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      fontSize: 13,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: Sp.ink)),
            ),
          ),
        ],
      );

  // FR-TKT-001
  Widget _referenceRow() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 4,
            child: _cell('confirm.reference'.tr, '${booking.parentPnr ?? ''}',
                big: true),
          ),
          Expanded(
            flex: 3,
            child: _cell('common.status'.tr, '${booking.status ?? ''}'),
          ),
          Expanded(
            flex: 4,
            child: _cell('eticket.issued'.tr, date(booking.bookingDate)),
          ),
        ],
      );

  Widget _cell(String label, String value, {bool big = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Sp.small),
          const SizedBox(height: 2),
          Text(value,
              style: TextStyle(
                  fontSize: big ? 18 : 14,
                  fontWeight: big ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: big ? 1.2 : 0,
                  color: Sp.ink)),
        ],
      );

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Sp.h3),
            const SizedBox(height: 6),
            const Divider(height: 1, color: Sp.ink),
          ],
        ),
      );

  // FR-TKT-002
  Widget _passengerTable(List<Passengers> passengers) => Column(
        children: [
          for (var i = 0; i < passengers.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(width: 22, child: Text('${i + 1}', style: Sp.small)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${passengers[i].lastName ?? ''} / '
                                  '${passengers[i].firstName ?? ''} '
                                  '${passengers[i].title ?? ''}'
                              .toUpperCase()
                              .trim(),
                          style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Sp.ink),
                        ),
                        if ('${passengers[i].bookingReference ?? ''}'.isNotEmpty)
                          Text('${passengers[i].bookingReference}',
                              style: Sp.small),
                      ],
                    ),
                  ),
                  Text('${passengers[i].type ?? ''}', style: Sp.small),
                ],
              ),
            ),
        ],
      );

  // FR-TKT-003
  Widget _itinerary(Flights f, OutBound? b) {
    if (b == null) return const SizedBox.shrink();
    final seg = b.segments?.first;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${seg?.airlineName ?? ''}',
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: Sp.ink)),
                Text(
                    '${seg?.flightNumber ?? ''}, ${shortDate(b.departureDateTime)}',
                    style: Sp.small),
                if ('${f.bookingReference ?? ''}'.isNotEmpty)
                  Text('${'booking.airlineRef'.tr} ${f.bookingReference}',
                      style: Sp.small),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    '${b.departureAirport ?? b.departure ?? ''}'.isEmpty
                        ? '${b.departure ?? ''}'
                        : '${b.departureAirport ?? b.departure}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Sp.ink)),
                Text(time(b.departureTime ?? b.departureDateTime),
                    style: Sp.small),
              ],
            ),
          ),
          Expanded(
            flex: 4,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${b.arrivalAirport ?? b.arrival ?? ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Sp.ink)),
                Text(time(b.arrivalTime ?? b.arrivalDateTime), style: Sp.small),
              ],
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
                [
                  '${seg?.cabinType ?? ''}'.trim(),
                  '${b.baggageAllowance ?? ''}'.trim(),
                ].where((s) => s.isNotEmpty).join('\n'),
                textAlign: TextAlign.end,
                style: Sp.small),
          ),
        ],
      ),
    );
  }

  Widget _money(String label, dynamic value, {bool strong = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
                child: Text(label,
                    style: strong
                        ? const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: Sp.ink)
                        : Sp.body)),
            Text('\$${money(value)}',
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                    color: Sp.ink)),
          ],
        ),
      );
}

/// FR-TKT-007. What was paid, to whom and against which booking.
void showReceiptSheet(BuildContext context, SearchPNRModel booking) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('receipt.title'.tr, style: Sp.h1),
            const SizedBox(height: 14),
            _receiptRow('receipt.paidTo'.tr, 'SafarPlus'),
            _receiptRow('receipt.booking'.tr, '${booking.parentPnr ?? ''}'),
            _receiptRow('receipt.date'.tr,
                EticketScreen.date(booking.bookingDate)),
            _receiptRow('common.status'.tr, '${booking.paymentStatus ?? booking.status ?? ''}'),
            const Divider(height: 22, color: Sp.line),
            Row(
              children: [
                Expanded(child: Text('receipt.amount'.tr, style: Sp.h3)),
                Text('\$${EticketScreen.money(booking.totalAmount)}',
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Sp.ink)),
              ],
            ),
            const SizedBox(height: 18),
            SpButton(
              label: 'common.close'.tr,
              style: SpButtonStyle.outline,
              onPressed: () => Navigator.of(ctx).pop(),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _receiptRow(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(child: Text(label, style: Sp.body)),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w700, color: Sp.ink)),
          ),
        ],
      ),
    );
