import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/configs/sp.dart';
import '../../../app/localization/language_service.dart';
import '../../../app/utils/custom_widgets/sp_widgets.dart';
import '../controller/login_controller.dart';

/// The two sheets that sit on the Sign in screen in the approved design:
/// choosing a language (FR-ACC-011) and asking for a password reset link
/// (FR-ACC-003).

void showLanguageSheet(BuildContext context, {VoidCallback? onChanged}) {
  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
    ),
    builder: (ctx) => SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('language.title'.tr, style: Sp.h1),
            const SizedBox(height: 6),
            _option(ctx, 'English', LanguageService.english, onChanged),
            const Divider(height: 1, color: Sp.line),
            _option(ctx, 'Soomaali', LanguageService.somali, onChanged),
          ],
        ),
      ),
    ),
  );
}

Widget _option(BuildContext ctx, String label, Locale locale,
        VoidCallback? onChanged) =>
    InkWell(
      onTap: () async {
        Navigator.of(ctx).pop();
        await LanguageService.use(locale);
        onChanged?.call();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Row(
          children: [
            Expanded(child: Text(label, style: Sp.h2)),
            if (Get.locale?.languageCode == locale.languageCode)
              const Icon(Icons.check_rounded, color: Sp.blue),
          ],
        ),
      ),
    );

/// FR-ACC-003. Asks for the account email and sends the reset link.
void showResetPasswordSheet(BuildContext context, {String? email}) {
  final controller = TextEditingController(text: email);
  final formKey = GlobalKey<FormState>();
  final login = Get.put(LoginController());

  showModalBottomSheet(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(Sp.rXl)),
    ),
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(
          20, 4, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('auth.resetTitle'.tr, style: Sp.h1),
            const SizedBox(height: 8),
            Text('auth.resetBody'.tr, style: Sp.body),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'auth.username'.tr,
                prefixIcon: const Icon(Icons.mail_outline_rounded,
                    size: 20, color: Sp.muted),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Sp.rMd)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  borderSide: const BorderSide(color: Sp.line, width: 1.4),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Sp.rMd),
                  borderSide: const BorderSide(color: Sp.blue, width: 1.8),
                ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'auth.enterUsername'.tr
                  : null,
            ),
            const SizedBox(height: 16),
            Obx(() => SpButton(
                  label: 'auth.sendResetLink'.tr,
                  busy: login.isLoading.value,
                  onPressed: () {
                    if (!formKey.currentState!.validate()) return;
                    FocusScope.of(ctx).unfocus();
                    Navigator.of(ctx).pop();
                    login.resetPassword(controller.text.trim());
                  },
                )),
          ],
        ),
      ),
    ),
  );
}
