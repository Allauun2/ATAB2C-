import '../../booking_history/view/manage_booking_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/data_controller.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../../auth/view/customer_register_screen.dart';
import '../bnb/bottom_nav_view.dart';
import '../model/booking_trip.dart';

/// FR-CNF. What the customer sees once the payment is approved: the SafarPlus
/// reference, the flights, who paid and how much. It replaces the whole funnel
/// on the stack, so back cannot return to a form already submitted.
// ignore: must_be_immutable
class BookingDetailsScreen extends StatelessWidget {
  BookingDetailsScreen({
    super.key,
    required this.parentPNR,
    required this.status,
    this.trip,
    this.passengerCount = 1,
    this.paidAmount,
    this.method,
  });

  String parentPNR;
  String status;

  /// What was booked, when the confirmation comes straight from the funnel.
  final BookingTrip? trip;
  final int passengerCount;
  final double? paidAmount;
  final String? method;

  static String _money(num v) => NumberFormat('#,##0.00').format(v);

  @override
  Widget build(BuildContext context) {
    final guest = !Get.put(DataController()).myLoggedIn.value;
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: Sp.canvas,
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 28, 16, 24),
            children: [
              Center(
                child: Container(
                  width: 76,
                  height: 76,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Sp.green,
                  ),
                  child: const Icon(Icons.check_rounded,
                      size: 42, color: Colors.white),
                ),
              ),
              const SizedBox(height: 18),
              Text('confirm.title'.tr,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 24, fontWeight: FontWeight.w800, color: Sp.ink)),
              const SizedBox(height: 8),
              Text(
                method == null
                    ? 'confirm.subtitle'.tr
                    : 'confirm.paidBy'.trParams({'method': method!}),
                textAlign: TextAlign.center,
                style: Sp.body,
              ),
              const SizedBox(height: 20),
              _bookingCard(context),
              const SizedBox(height: 18),
              SpButton(
                label: 'confirm.openBooking'.tr,
                style: SpButtonStyle.navy,
                icon: Icons.description_outlined,
                onPressed: () => Get.to(() => ManageBookingScreen(pnr: parentPNR)),
              ),
              const SizedBox(height: 10),
              SpButton(
                label: 'confirm.viewBookings'.tr,
                style: SpButtonStyle.outline,
                onPressed: () =>
                    Get.offAll(() => BottomNavScreen(fromDetails: true)),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Get.offAll(() => BottomNavScreen()),
                child: Text('confirm.home'.tr,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Sp.ink)),
              ),
              // FR-REG-008
              if (guest) ...[
                const SizedBox(height: 18),
                _keepItCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookingCard(BuildContext context) {
    final legs = trip?.legs ?? const [];
    return SpCard(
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
                    SelectableText(
                      parentPNR,
                      style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                        color: Sp.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SpTag(status),
                  IconButton(
                    tooltip: 'confirm.copy'.tr,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.copy_rounded,
                        size: 18, color: Sp.muted),
                    onPressed: () {
                      Clipboard.setData(ClipboardData(text: parentPNR));
                      Get.snackbar('', 'confirm.copied'.tr,
                          titleText: const SizedBox.shrink(),
                          snackPosition: SnackPosition.BOTTOM);
                    },
                  ),
                ],
              ),
            ],
          ),
          for (final leg in legs) ...[
            const Divider(height: 22, color: Sp.line),
            Row(
              children: [
                SpAirlineBadge(leg.airline, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(leg.airline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Sp.h3),
                      Text(
                          '${leg.flightNumber} · ${leg.fromCode} ${leg.fromTime} – ${leg.toCode} ${leg.toTime}',
                          style: Sp.small),
                    ],
                  ),
                ),
              ],
            ),
          ],
          const Divider(height: 22, color: Sp.line),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$passengerCount '
                  '${passengerCount == 1 ? 'results.passenger'.tr : 'results.passengers'.tr}'
                  '${method == null ? '' : ', ${'confirm.paidWith'.tr} ${method!}'}',
                  style: Sp.small,
                ),
              ),
              if (paidAmount != null)
                Text('\$${_money(paidAmount!)}',
                    style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        color: Sp.ink)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _keepItCard() => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('confirm.keepTitle'.tr, style: Sp.h2),
            const SizedBox(height: 6),
            Text('confirm.keepBody'.trParams({'pnr': parentPNR}),
                style: Sp.body),
            const SizedBox(height: 14),
            SizedBox(
              width: 200,
              child: SpButton(
                label: 'guestPrompt.create'.tr,
                height: 46,
                onPressed: () => Get.to(() => const CustomerRegisterScreen()),
              ),
            ),
          ],
        ),
      );
}
