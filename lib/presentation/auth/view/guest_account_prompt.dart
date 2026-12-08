import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/data/data_controller.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import 'customer_register_screen.dart';
import 'login_screen.dart';

/// FR-REG. Advice, never a wall: after a guest picks a flight and before
/// passenger details, SafarPlus offers an account and lists what it gives.
/// Whatever the guest chooses, the flight they picked is kept.
Future<void> showGuestAccountPrompt(BuildContext context) async {
  final data = Get.put(DataController());
  // FR-REG-007: a signed-in customer never sees it.
  if (data.myLoggedIn.value) return;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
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
            Text('guestPrompt.title'.tr, style: Sp.h1),
            const SizedBox(height: 8),
            Text('guestPrompt.body'.tr, style: Sp.body),
            const SizedBox(height: 14),
            _benefit(Icons.work_outline_rounded, 'guestPrompt.tripsTitle'.tr,
                'guestPrompt.tripsBody'.tr),
            const Divider(height: 1, color: Sp.line),
            _benefit(Icons.person_outline_rounded, 'guestPrompt.fasterTitle'.tr,
                'guestPrompt.fasterBody'.tr),
            const Divider(height: 1, color: Sp.line),
            _benefit(Icons.sync_alt_rounded, 'guestPrompt.changesTitle'.tr,
                'guestPrompt.changesBody'.tr),
            const SizedBox(height: 18),
            // FR-REG-003
            SpButton(
              label: 'guestPrompt.create'.tr,
              onPressed: () async {
                Navigator.of(ctx).pop();
                await Get.to(() => const CustomerRegisterScreen());
              },
            ),
            const SizedBox(height: 10),
            SpButton(
              label: 'guestPrompt.haveAccount'.tr,
              style: SpButtonStyle.outline,
              onPressed: () async {
                Navigator.of(ctx).pop();
                await Get.to(() => const LoginScreen());
              },
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('guestPrompt.continueAsGuest'.tr,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.w700, color: Sp.ink)),
            ),
            const SizedBox(height: 4),
            // FR-REG-004
            Center(child: Text('guestPrompt.kept'.tr, style: Sp.small)),
          ],
        ),
      ),
    ),
  );

  // Signing in on the way back changes what the next screen pre-fills.
  await data.loadMyData();
}

Widget _benefit(IconData icon, String title, String body) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SpIconTile(icon, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Sp.h3),
                const SizedBox(height: 1),
                Text(body, style: Sp.small),
              ],
            ),
          ),
        ],
      ),
    );
