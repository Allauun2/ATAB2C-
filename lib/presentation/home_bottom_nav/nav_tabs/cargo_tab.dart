import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';

/// FR-CGO / FR-TRK. Cargo space on passenger flights, booked and tracked in
/// the app. Booking and tracking need the airlines' cargo systems behind
/// them, so until those are connected this tab explains what is coming and
/// hands the customer to the team, who book cargo today.
class CargoTab extends StatelessWidget {
  const CargoTab({super.key});

  @override
  Widget build(BuildContext context) {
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
                  Text('cargo.title'.tr, style: Sp.h1),
                  const Spacer(),
                  SpSupportButton(message: 'cargo.whatsappIntro'.tr),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                children: [
                  SpCard(
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                    child: Column(
                      children: [
                        const SpIconTile(Icons.inventory_2_outlined, size: 56),
                        const SizedBox(height: 14),
                        Text('cargo.soonTitle'.tr,
                            textAlign: TextAlign.center, style: Sp.h1),
                        const SizedBox(height: 8),
                        Text('cargo.soonBody'.tr,
                            textAlign: TextAlign.center, style: Sp.body),
                        const SizedBox(height: 18),
                        SpButton(
                          label: 'cargo.ask'.tr,
                          icon: Icons.chat_bubble_outline_rounded,
                          style: SpButtonStyle.green,
                          onPressed: () => SpSupport.sheet(context,
                              message: 'cargo.whatsappIntro'.tr),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SpCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('cargo.whatTitle'.tr, style: Sp.h2),
                        const SizedBox(height: 10),
                        _point(Icons.scale_outlined, 'cargo.point1'.tr),
                        _point(Icons.payments_outlined, 'cargo.point2'.tr),
                        _point(Icons.local_shipping_outlined, 'cargo.point3'.tr),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _point(IconData icon, String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SpIconTile(icon, size: 34),
            const SizedBox(width: 12),
            Expanded(child: Text(text, style: Sp.body)),
          ],
        ),
      );
}
