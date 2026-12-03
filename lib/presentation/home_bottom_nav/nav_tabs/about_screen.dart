import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/configs/app_links.dart';
import '../../../app/configs/sp.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';

/// FR-SUP-004. What SafarPlus is and how paying for a booking works.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Sp.canvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SpHeader(title: 'about.title'.tr),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                children: [
                  SpCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SpLogo(height: 32),
                        const SizedBox(height: 14),
                        Text('about.body'.tr, style: Sp.body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SpCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('about.paymentTitle'.tr, style: Sp.h2),
                        const SizedBox(height: 8),
                        Text('about.paymentBody'.tr, style: Sp.body),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  SpCard(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        _link(Icons.language_rounded, 'about.website'.tr,
                            AppLinks.website),
                        const Divider(height: 1, color: Sp.line),
                        _link(Icons.mail_outline_rounded,
                            AppLinks.supportEmail, 'mailto:${AppLinks.supportEmail}'),
                        const Divider(height: 1, color: Sp.line),
                        _link(Icons.shield_outlined, 'about.privacy'.tr,
                            AppLinks.privacyPolicy),
                        const Divider(height: 1, color: Sp.line),
                        _link(Icons.description_outlined, 'about.terms'.tr,
                            AppLinks.terms),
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

  Widget _link(IconData icon, String label, String url) => InkWell(
        onTap: () =>
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              Icon(icon, size: 19, color: Sp.blue),
              const SizedBox(width: 12),
              Expanded(child: Text(label, style: Sp.h3)),
              const Icon(Icons.north_east_rounded, size: 16, color: Sp.muted),
            ],
          ),
        ),
      );
}
