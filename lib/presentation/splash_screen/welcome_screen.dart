import '../booking_history/view/manage_booking_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/configs/sp.dart';
import '../../app/utils/custom_widgets/sp_widgets.dart';
import '../../app/utils/guest.dart';
import '../home_bottom_nav/bnb/bottom_nav_view.dart';

/// FR-OPN-002..005. What SafarPlus offers, then straight into the app as a
/// guest: no sign-in is required to search, book or pay.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  /// Shown once. Entering as a guest is what every customer does first
  /// (FR-ACC-001), so the choice is remembered from here.
  Future<void> _enter({Widget? then}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isOnboardedStatus', true);
    await Guest.enter();
    await Get.off(() => BottomNavScreen(), transition: Transition.fadeIn);
    if (then != null) Get.to(() => then);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: Sp.sky),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 16, 4),
                child: Row(
                  children: [
                    const SpLogo(height: 34),
                    const Spacer(),
                    SpSupportButton(message: 'support.whatsappIntro'.tr),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('welcome.headline'.tr, style: Sp.display),
                    const SizedBox(height: 12),
                    Text('welcome.body'.tr, style: Sp.body),
                  ],
                ),
              ),
              const Expanded(child: SpFlightArc()),
              _actions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _actions() => Container(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        decoration: const BoxDecoration(
          color: Sp.surface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
          boxShadow: Sp.lift,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                _feature(Icons.search_rounded, 'welcome.compare'.tr),
                _feature(Icons.credit_card_rounded, 'welcome.payOnline'.tr),
                _feature(Icons.description_outlined, 'welcome.eticket'.tr),
              ],
            ),
            const SizedBox(height: 20),
            SpButton(
              label: 'welcome.getStarted'.tr,
              style: SpButtonStyle.navy,
              onPressed: () => _enter(),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text('welcome.alreadyBooked'.tr, style: Sp.small),
                const SizedBox(width: 6),
                // FR-OPN-004
                GestureDetector(
                  onTap: () => _enter(then: const ManageBookingScreen()),
                  child: Text(
                    'welcome.manageBooking'.tr,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w700, color: Sp.blue),
                  ),
                ),
              ],
            ),
          ],
        ),
      );

  Widget _feature(IconData icon, String label) => Expanded(
        child: Column(
          children: [
            SpIconTile(icon, size: 44),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 12.5, fontWeight: FontWeight.w600, color: Sp.ink),
            ),
          ],
        ),
      );
}
