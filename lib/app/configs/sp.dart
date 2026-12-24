import 'package:flutter/material.dart';

/// SafarPlus design tokens, taken from the approved prototype in the
/// Functional Requirements Document (Draft 1.0, 1 December 2026).
///
/// [AppColors] stays for the screens inherited from the ATA agency app; new
/// SafarPlus screens use these.
class Sp {
  // Ink and surfaces ------------------------------------------------------
  static const ink = Color(0xFF0B1B3F); // headings, navy shell
  static const inkBody = Color(0xFF334155); // body copy
  static const muted = Color(0xFF64748B); // secondary text
  static const canvas = Color(0xFFF2F5FA); // screen background
  static const surface = Color(0xFFFFFFFF); // cards
  static const line = Color(0xFFE6EBF4); // hairlines, field borders

  // Brand -----------------------------------------------------------------
  static const blue = Color(0xFF1565FF);
  static const blueDeep = Color(0xFF0B4FD8);
  static const blueTint = Color(0xFFE8F0FF); // icon tiles, selected pills
  static const cyan = Color(0xFF2BD4FF);

  // Status ----------------------------------------------------------------
  static const green = Color(0xFF15803D); // support, selected fare
  static const greenTint = Color(0xFFDCFCE7);
  static const amberInk = Color(0xFF92400E);
  static const amberTint = Color(0xFFFEF3C7);
  static const red = Color(0xFFC2392E);

  // Shape -----------------------------------------------------------------
  static const rSm = 10.0;
  static const rMd = 14.0;
  static const rLg = 18.0;
  static const rXl = 26.0;

  static const List<BoxShadow> card = [
    BoxShadow(color: Color(0x0F0B1B3F), blurRadius: 18, offset: Offset(0, 6)),
  ];
  static const List<BoxShadow> lift = [
    BoxShadow(color: Color(0x1A0B1B3F), blurRadius: 28, offset: Offset(0, 10)),
  ];

  // Type ------------------------------------------------------------------
  static const display =
      TextStyle(fontSize: 29, height: 1.18, fontWeight: FontWeight.w800, color: ink);
  static const h1 =
      TextStyle(fontSize: 22, height: 1.25, fontWeight: FontWeight.w800, color: ink);
  static const h2 = TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink);
  static const h3 = TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: ink);
  static const body = TextStyle(fontSize: 14.5, height: 1.45, color: inkBody);
  static const small = TextStyle(fontSize: 12.5, height: 1.4, color: muted);
  static const label =
      TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: muted);

  /// Navy to blue: the home hero and any card with white text on it.
  static const hero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [ink, Color(0xFF1550C8)],
  );

  /// Soft daylight ground used by the splash and welcome screens. Too pale for
  /// white text: use [hero] there.
  static const sky = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFBFCFE), Color(0xFFE6EDF9)],
  );
}
