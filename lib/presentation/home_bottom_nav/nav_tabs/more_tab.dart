import '../../booking_history/view/manage_booking_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/currency.dart';
import '../../../app/data/data_controller.dart';
import '../../../app/data/push.dart';
import '../../../app/localization/language_service.dart';
import '../../../app/utils/auth_session.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../../../app/utils/guest.dart';
import '../../../app/utils/session_validator.dart';
import '../../auth/view/login_screen.dart';
import '../../profile/view/user_profile_screen.dart';
import '../../rewards/loyalty_screen.dart';
import '../../rewards/price_alerts.dart';
import '../../rewards/referral_screen.dart';
import '../../rewards/wallet_screen.dart';
import '../bnb/bottom_nav_view.dart';
import 'about_screen.dart';
import 'travel_services_screen.dart';

/// FR-SUP-001. Everything that is not a tab of its own: finding a booking,
/// the services SafarPlus offers, the account, and how to reach support.
class MoreTab extends StatelessWidget {
  const MoreTab({this.onOpenTab, super.key});

  final ValueChanged<int>? onOpenTab;

  @override
  Widget build(BuildContext context) {
    final data = Get.put(DataController());
    return Container(
      color: Sp.canvas,
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
              child: Row(
                children: [
                  Text('more.title'.tr, style: Sp.h1),
                  const Spacer(),
                  SpSupportButton(message: 'support.whatsappIntro'.tr),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  Obx(() => data.myLoggedIn.value
                      ? _account(context, data)
                      : _guest(context)),
                  const SizedBox(height: 12),
                  Obx(() => data.myLoggedIn.value
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _rewards(),
                        )
                      : const SizedBox.shrink()),
                  SpCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _row(Icons.description_outlined, 'more.eticket'.tr,
                            () => Get.to(() => const ManageBookingScreen())),
                        const Divider(height: 1, color: Sp.line),
                        _row(Icons.work_outline_rounded, 'more.manage'.tr,
                            () => Get.to(() => const ManageBookingScreen())),
                        const Divider(height: 1, color: Sp.line),
                        _row(Icons.schedule_rounded, 'more.flightStatus'.tr,
                            () => _soon(context, 'more.flightStatus'.tr),
                            soon: true),
                        const Divider(height: 1, color: Sp.line),
                        _row(Icons.inventory_2_outlined, 'more.trackCargo'.tr,
                            () => onOpenTab?.call(2),
                            soon: true),
                        const Divider(height: 1, color: Sp.line),
                        _row(Icons.info_outline_rounded, 'more.services'.tr,
                            () => Get.to(() => const TravelServicesScreen())),
                        const Divider(height: 1, color: Sp.line),
                        _row(Icons.home_outlined, 'more.about'.tr,
                            () => Get.to(() => const AboutScreen())),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SpCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _row(
                          Icons.translate_rounded,
                          'more.language'.tr,
                          () async => LanguageService.toggle(),
                          trailing: Text(
                            LanguageService.isSomali ? 'Soomaali' : 'English',
                            style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: Sp.blue),
                          ),
                        ),
                        const Divider(height: 1, color: Sp.line),
                        _row(
                          Icons.payments_outlined,
                          'currency.title'.tr,
                          () => _pickCurrency(context),
                          trailing: Text(Money.code,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: Sp.blue)),
                        ),
                        const Divider(height: 1, color: Sp.line),
                        _offers(),
                        Obx(() => data.myLoggedIn.value
                            ? Column(
                                children: [
                                  const Divider(height: 1, color: Sp.line),
                                  _row(
                                      Icons.manage_accounts_outlined,
                                      'more.accountSettings'.tr,
                                      () => Get.to(
                                          () => const UserProfileScreen())),
                                ],
                              )
                            : const SizedBox.shrink()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  _contact(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _account(BuildContext context, DataController data) => SpCard(
        onTap: () => Get.to(() => const UserProfileScreen()),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Sp.blueTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(_initials(data.myName.value),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w800, color: Sp.blue)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(data.myName.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Sp.h2),
                  Text(data.myEmail.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Sp.small),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // FR-ACC-009, FR-ACC-010
            TextButton(
              onPressed: () => _signOut(),
              style: TextButton.styleFrom(
                backgroundColor: Sp.canvas,
                foregroundColor: Sp.ink,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
              ),
              child: Text('more.signOut'.tr,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700, color: Sp.ink)),
            ),
          ],
        ),
      );

  Widget _guest(BuildContext context) => SpCard(
        child: Row(
          children: [
            const SpIconTile(Icons.person_outline_rounded, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('more.guestTitle'.tr, style: Sp.h3),
                  Text('more.guestBody'.tr, style: Sp.small),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: () => Get.to(() => LoginScreen()),
              style: TextButton.styleFrom(
                backgroundColor: Sp.blue,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999)),
              ),
              child: Text('more.signIn'.tr,
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: Colors.white)),
            ),
          ],
        ),
      );

  Widget _contact(BuildContext context) => SpCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('more.contactTitle'.tr, style: Sp.h2),
            const SizedBox(height: 6),
            Text('more.contactBody'.tr, style: Sp.body),
            const SizedBox(height: 14),
            SpButton(
              label: 'more.support'.tr,
              icon: Icons.chat_bubble_outline_rounded,
              style: SpButtonStyle.green,
              onPressed: () => SpSupport.sheet(context),
            ),
          ],
        ),
      );

  /// Wallet and, later, loyalty and referral: signed-in customers only.
  Widget _rewards() => SpCard(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            _row(Icons.account_balance_wallet_outlined, 'wallet.title'.tr,
                () => Get.to(() => const WalletScreen())),
            const Divider(height: 1, color: Sp.line),
            _row(Icons.workspace_premium_outlined, 'loyalty.title'.tr,
                () => Get.to(() => const LoyaltyScreen())),
            const Divider(height: 1, color: Sp.line),
            _row(Icons.card_giftcard_rounded, 'referral.title'.tr,
                () => Get.to(() => const ReferralScreen())),
            const Divider(height: 1, color: Sp.line),
            _row(Icons.notifications_active_outlined, 'alerts.title'.tr,
                () => Get.to(() => const PriceAlertsScreen())),
          ],
        ),
      );

  Widget _row(IconData icon, String label, VoidCallback onTap,
          {Widget? trailing, bool soon = false}) =>
      InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            children: [
              SpIconTile(icon, size: 36),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: Sp.h3)),
              if (soon)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: Sp.amberTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('common.soon'.tr,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Sp.amberInk)),
                ),
              if (trailing != null) trailing,
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right_rounded, color: Sp.muted),
            ],
          ),
        ),
      );

  /// Consent for offers by push notification, off until turned on.
  Widget _offers() => Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            const SpIconTile(Icons.local_offer_outlined, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('offers.title'.tr, style: Sp.h3),
                  Text('offers.body'.tr, style: Sp.small),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Obx(() => Switch(
                  value: Push.offers.value,
                  activeColor: Sp.blue,
                  onChanged: (on) async {
                    final problem = await Push.setOffers(on);
                    if (problem != null) {
                      Get.snackbar('offers.title'.tr, problem.tr,
                          snackPosition: SnackPosition.BOTTOM,
                          margin: const EdgeInsets.all(12),
                          backgroundColor: Colors.white);
                    }
                  },
                )),
          ],
        ),
      );

  /// Display currency; payment stays in USD.
  void _pickCurrency(BuildContext context) {
    Widget option(Map? c) {
      final code = c == null ? 'USD' : '${c['code']}';
      return ListTile(
        title: Text(c == null ? 'US dollar' : '${c['name']}'),
        subtitle: c == null ? null : Text('1 USD = ${c['ratePerUsd']} $code'),
        leading: Text(code, style: Sp.h3),
        trailing: Money.code == code ? const Icon(Icons.check_rounded, color: Sp.blue) : null,
        onTap: () async {
          await Money.use(c);
          if (context.mounted) Navigator.pop(context);
          Get.forceAppUpdate();
        },
      );
    }

    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('currency.hint'.tr, style: Sp.small),
            ),
            option(null),
            for (final c in Money.available) option(c),
          ],
        ),
      ),
    );
  }

  void _soon(BuildContext context, String what) {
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
            Text('common.soonBody'.tr, style: Sp.body),
            const SizedBox(height: 18),
            SpButton(
              label: 'more.support'.tr,
              icon: Icons.chat_bubble_outline_rounded,
              style: SpButtonStyle.green,
              onPressed: () {
                Navigator.of(ctx).pop();
                SpSupport.sheet(context);
              },
            ),
          ],
        ),
      ),
    );
  }

  /// FR-ACC-010. Signing out leaves the customer on the home screen, as a guest.
  Future<void> _signOut() async {
    SessionValidator.stop();
    await AuthSession.clear();
    await Guest.enter();
    await Get.put(DataController()).loadMyData();
    Get.offAll(() => BottomNavScreen());
  }

  String _initials(String name) {
    final words =
        name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    return (words.first[0] + (words.length > 1 ? words.last[0] : ''))
        .toUpperCase();
  }
}
