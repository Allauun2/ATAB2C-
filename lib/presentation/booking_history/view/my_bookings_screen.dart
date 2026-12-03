import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/data_controller.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../controller/booking_history_controller.dart';
import '../model/booking_history_model.dart';
import 'guest_trips_view.dart';
import 'manage_booking_screen.dart';

/// FR-TRP-001, FR-TRP-002. The customer's bookings: route, airline, date and
/// time, reference, status and total — and a way to find a booking that is
/// not on this account.
class BookingScreen extends StatefulWidget {
  const BookingScreen({super.key});

  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  final DataController dataController = Get.put(DataController());
  final BookingHistoryController bookings = Get.put(BookingHistoryController());

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    await dataController.loadMyData();
    if (dataController.myLoggedIn.value) await bookings.fetchBookings();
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
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 4),
              child: Row(
                children: [
                  Text('nav.myTrips'.tr, style: Sp.h1),
                  const Spacer(),
                  SpSupportButton(message: 'support.whatsappIntro'.tr),
                ],
              ),
            ),
            Expanded(
              child: Obx(() => dataController.myLoggedIn.value
                  ? _list()
                  : const GuestTripsView()),
            ),
          ],
        ),
      ),
    );
  }

  Widget _list() => Obx(() {
        if (bookings.isLoading.value) {
          return const Center(child: CircularProgressIndicator(color: Sp.blue));
        }
        final list = bookings.bookingHistoryList;
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (list.isEmpty)
                _empty()
              else
                for (final b in list) _TripCard(booking: b),
              const SizedBox(height: 6),
              // FR-TRP-002
              SpButton(
                label: 'trips.findBooking'.tr,
                style: SpButtonStyle.outline,
                onPressed: () => Get.to(() => const ManageBookingScreen()),
              ),
            ],
          ),
        );
      });

  Widget _empty() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          children: [
            const Icon(Icons.airplane_ticket_outlined,
                size: 46, color: Sp.muted),
            const SizedBox(height: 12),
            Text('booking.noBookings'.tr, style: Sp.h3),
            const SizedBox(height: 4),
            Text('trips.emptyHint'.tr,
                textAlign: TextAlign.center, style: Sp.small),
            const SizedBox(height: 18),
          ],
        ),
      );
}

/// One booking in the list, as drawn in the design.
class _TripCard extends StatelessWidget {
  const _TripCard({required this.booking});

  final BookingHistoryModel booking;

  bool get _cancelled => '${booking.status}'.toLowerCase().contains('cancel');

  static String _money(dynamic v) =>
      NumberFormat('#,##0.00').format(double.tryParse('$v') ?? 0);

  static String _when(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '' : DateFormat('EEE d MMM, HH:mm').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SpCard(
        onTap: () => Get.to(
            () => ManageBookingScreen(pnr: '${booking.parentPnr ?? ''}')),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text('${booking.departure ?? ''}',
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Sp.ink)),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.arrow_forward_rounded,
                            size: 16, color: Sp.blue),
                      ),
                      Text('${booking.arrival ?? ''}',
                          style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Sp.ink)),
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
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        [
                          '${booking.airlineName ?? ''}'.trim(),
                          _when(booking.departureDateTime),
                        ].where((s) => s.isNotEmpty).join(', '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Sp.small,
                      ),
                      const SizedBox(height: 2),
                      Text('${booking.parentPnr ?? ''}',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: Sp.muted)),
                    ],
                  ),
                ),
                Text('\$${_money(booking.totalAmount)}',
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Sp.ink)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
