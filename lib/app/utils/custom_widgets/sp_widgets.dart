import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../configs/app_links.dart';
import '../../configs/sp.dart';

/// Shared pieces of the SafarPlus prototype: a white card, the three button
/// shapes, the logo lockup and the customer-support button. Screens are built
/// from these so they stay in step with each other.

/// White panel with the prototype's corner radius and soft shadow.
class SpCard extends StatelessWidget {
  const SpCard({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin,
    this.radius = Sp.rLg,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final body = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Sp.surface,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: Sp.card,
      ),
      child: child,
    );
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: onTap == null
          ? body
          : InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(radius),
              child: body,
            ),
    );
  }
}

enum SpButtonStyle { blue, navy, outline, green }

/// Full-width action button. Height and radius follow the prototype.
class SpButton extends StatelessWidget {
  const SpButton({
    required this.label,
    required this.onPressed,
    this.style = SpButtonStyle.blue,
    this.icon,
    this.busy = false,
    this.height = 54,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final SpButtonStyle style;
  final IconData? icon;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    final outline = style == SpButtonStyle.outline;
    final bg = switch (style) {
      SpButtonStyle.blue => Sp.blue,
      SpButtonStyle.navy => Sp.ink,
      SpButtonStyle.green => Sp.green,
      SpButtonStyle.outline => Sp.surface,
    };
    final fg = outline ? Sp.ink : Colors.white;
    final disabled = onPressed == null || busy;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: ElevatedButton(
        onPressed: disabled ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          disabledBackgroundColor: outline ? Sp.surface : bg.withOpacity(0.45),
          disabledForegroundColor: fg.withOpacity(0.8),
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Sp.rMd),
            side: outline
                ? const BorderSide(color: Sp.line, width: 1.4)
                : BorderSide.none,
          ),
        ),
        child: busy
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: fg),
                    const SizedBox(width: 9),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.w700, color: fg),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// Rounded tile holding an icon — used for quick actions and list rows.
class SpIconTile extends StatelessWidget {
  const SpIconTile(this.icon,
      {this.size = 40, this.color = Sp.blue, this.background = Sp.blueTint, super.key});

  final IconData icon;
  final double size;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, size: size * 0.5, color: color),
      );
}

/// The SafarPlus lockup (mark, wordmark and tagline) as supplied by the brand.
class SpLogo extends StatelessWidget {
  const SpLogo({this.height = 30, super.key});

  final double height;

  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/1000.png', height: height);
}

/// Customer support, in Somali and English (FR-SUP-002).
class SpSupport {
  static Future<void> whatsapp({String? message}) async {
    final text = message == null ? '' : '?text=${Uri.encodeComponent(message)}';
    await launchUrl(Uri.parse('${AppLinks.whatsapp}$text'),
        mode: LaunchMode.externalApplication);
  }

  static Future<void> call() async =>
      launchUrl(Uri.parse('tel:${AppLinks.supportPhoneDial}'));

  /// The support sheet: chat, or call the help line.
  static void sheet(BuildContext context, {String? message}) {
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
            Text('support.title'.tr, style: Sp.h1),
            const SizedBox(height: 8),
            Text('support.body'.tr, style: Sp.body),
            const SizedBox(height: 18),
            SpButton(
              label: 'support.chat'.tr,
              icon: FontAwesomeIcons.whatsapp.data,
              style: SpButtonStyle.green,
              onPressed: () {
                Navigator.of(ctx).pop();
                whatsapp(message: message);
              },
            ),
            const SizedBox(height: 10),
            SpButton(
              label: 'support.call'.tr,
              icon: Icons.call_outlined,
              style: SpButtonStyle.outline,
              onPressed: () {
                Navigator.of(ctx).pop();
                call();
              },
            ),
            const SizedBox(height: 12),
            Center(child: Text(AppLinks.supportPhone, style: Sp.small)),
          ],
        ),
      ),
    );
  }
}

/// Round WhatsApp button shown in the top bar of the main screens.
class SpSupportButton extends StatelessWidget {
  const SpSupportButton({this.message, this.size = 40, super.key});

  final String? message;
  final double size;

  @override
  Widget build(BuildContext context) => Material(
        color: Sp.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(size * 0.3),
          side: const BorderSide(color: Sp.line),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(size * 0.3),
          onTap: () => SpSupport.sheet(context, message: message),
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(FontAwesomeIcons.whatsapp.data, size: 19, color: Sp.green),
          ),
        ),
      );
}

/// The dotted flight path from the welcome screen: two faint horizon arcs, a
/// dotted route and a plane most of the way along it.
class SpFlightArc extends StatelessWidget {
  const SpFlightArc({super.key});

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _ArcPainter(),
        child: const SizedBox.expand(),
      );
}

class _ArcPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final faint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Sp.ink.withOpacity(0.08);

    for (final drop in [0.62, 0.78]) {
      final path = Path()
        ..moveTo(-w * 0.1, h * (drop + 0.25))
        ..quadraticBezierTo(w * 0.5, h * (drop - 0.22), w * 1.1, h * (drop + 0.25));
      canvas.drawPath(path, faint);
    }

    // Dotted route: sampled along the curve so the dots stay evenly spaced.
    final route = Path()
      ..moveTo(-w * 0.05, h * 0.78)
      ..quadraticBezierTo(w * 0.52, h * 0.02, w * 1.05, h * 0.52);
    final metric = route.computeMetrics().first;
    final dot = Paint()..color = Sp.blue.withOpacity(0.55);
    for (double d = 0; d < metric.length; d += 11) {
      final p = metric.getTangentForOffset(d)!.position;
      canvas.drawCircle(p, 1.7, dot);
    }

    // Origin: a cyan ring on the left of the route.
    final start = metric.getTangentForOffset(metric.length * 0.12)!.position;
    canvas.drawCircle(start, 7, Paint()..color = Sp.cyan.withOpacity(0.18));
    canvas.drawCircle(start, 4.5, Paint()..color = Sp.cyan);
    canvas.drawCircle(
        start,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..color = Sp.cyan);

    // Destination dot near the end.
    final end = metric.getTangentForOffset(metric.length * 0.88)!.position;
    canvas.drawCircle(end, 4, Paint()..color = Sp.ink);

    // Plane, nose along the route, a little past the top of the arc.
    final at = metric.getTangentForOffset(metric.length * 0.56)!;
    canvas.save();
    canvas.translate(at.position.dx, at.position.dy - 11);
    canvas.rotate(math.atan2(at.vector.dy, at.vector.dx));
    _plane(canvas, 26, Sp.ink);
    canvas.restore();
  }

  /// A simple top-down airliner, nose pointing right, drawn around (0,0).
  void _plane(Canvas canvas, double s, Color color) {
    final p = Path()
      ..moveTo(s * 0.52, 0) // nose
      ..lineTo(s * 0.10, s * 0.10)
      ..lineTo(s * -0.18, s * 0.42) // right wing tip
      ..lineTo(s * -0.30, s * 0.40)
      ..lineTo(s * -0.18, s * 0.08)
      ..lineTo(s * -0.40, s * 0.10)
      ..lineTo(s * -0.50, s * 0.22) // tail plane
      ..lineTo(s * -0.54, s * 0.20)
      ..lineTo(s * -0.50, 0)
      ..lineTo(s * -0.54, s * -0.20)
      ..lineTo(s * -0.50, s * -0.22)
      ..lineTo(s * -0.40, s * -0.10)
      ..lineTo(s * -0.18, s * -0.08)
      ..lineTo(s * -0.30, s * -0.40)
      ..lineTo(s * -0.18, s * -0.42)
      ..lineTo(s * 0.10, s * -0.10)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Screen header of the prototype: a round back button, the title and an
/// optional second line, on the page ground (no app bar).
class SpHeader extends StatelessWidget {
  const SpHeader({required this.title, this.subtitle, this.trailing, this.onBack, super.key});

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
        child: Row(
          children: [
            Material(
              color: Sp.surface,
              shape: const CircleBorder(side: BorderSide(color: Sp.line)),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack ?? () => Get.back(),
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(Icons.chevron_left_rounded, color: Sp.ink),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Sp.h1, maxLines: 1, overflow: TextOverflow.ellipsis),
                  if (subtitle != null)
                    Text(subtitle!, style: Sp.small, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

/// The thin three-bar progress of the booking funnel: choose a flight,
/// passenger details, payment.
class SpSteps extends StatelessWidget {
  const SpSteps({required this.current, this.of = 3, super.key});

  final int current; // 0-based
  final int of;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          for (var i = 0; i < of; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: i <= current ? Sp.blue : const Color(0xFFD9E2F1),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      );
}

/// Small coloured label such as "Cheapest" or "Fastest".
class SpTag extends StatelessWidget {
  const SpTag(this.label, {this.color = Sp.green, this.background = Sp.greenTint, super.key});

  final String label;
  final Color color, background;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(label,
            style: TextStyle(
                fontSize: 11.5, fontWeight: FontWeight.w700, color: color)),
      );
}

/// Airline initials in a tinted tile, standing in for a logo.
class SpAirlineBadge extends StatelessWidget {
  const SpAirlineBadge(this.name, {this.size = 36, this.logoUrl, super.key});

  final String name;
  final double size;
  final String? logoUrl;

  static const _tints = [
    (Color(0xFFE6F7F1), Color(0xFF0F7A54)),
    (Color(0xFFE8F0FF), Color(0xFF1565FF)),
    (Color(0xFFF1ECFB), Color(0xFF6D4AC4)),
    (Color(0xFFFDEDEA), Color(0xFFC2392E)),
    (Color(0xFFFEF3C7), Color(0xFF92400E)),
  ];

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final initials = words.isEmpty
        ? '??'
        : (words.first[0] + (words.length > 1 ? words[1][0] : '')).toUpperCase();
    final tint = _tints[name.hashCode.abs() % _tints.length];
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tint.$1,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      child: Text(initials,
          style: TextStyle(
              fontSize: size * 0.33,
              fontWeight: FontWeight.w800,
              color: tint.$2)),
    );
  }
}

/// The dotted hop between two times on a flight card.
class SpHop extends StatelessWidget {
  const SpHop({required this.duration, this.width = 120, super.key});

  final String duration;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(
              size: Size(width, 18),
              painter: _HopPainter(),
            ),
            const SizedBox(height: 2),
            Text(duration, style: Sp.small),
          ],
        ),
      );
}

class _HopPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(6, h)
      ..quadraticBezierTo(w / 2, -h * 0.5, w - 6, h);
    final metric = path.computeMetrics().first;
    final dot = Paint()..color = Sp.muted.withOpacity(0.55);
    for (double d = 0; d < metric.length; d += 7) {
      canvas.drawCircle(metric.getTangentForOffset(d)!.position, 1.1, dot);
    }
    canvas.drawCircle(Offset(6, h), 2.6, Paint()..color = Sp.muted);
    canvas.drawCircle(Offset(w - 6, h), 2.6, Paint()..color = Sp.muted);
    // plane at the top of the arc
    final at = metric.getTangentForOffset(metric.length * 0.5)!;
    canvas.save();
    canvas.translate(at.position.dx, at.position.dy);
    canvas.rotate(math.atan2(at.vector.dy, at.vector.dx));
    final p = Path()
      ..moveTo(7, 0)
      ..lineTo(-2, 5)
      ..lineTo(-6, 5)
      ..lineTo(-3, 0)
      ..lineTo(-6, -5)
      ..lineTo(-2, -5)
      ..close();
    canvas.drawPath(p, Paint()..color = Sp.blue);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
