import 'package:flutter/material.dart';

import 'mk_colors.dart';

/// Text styles ported from mk-frontend's globals.css heading rules
/// (h1: 32/800, h2: 22/700, h3: 17/600) plus this app's own price style.
///
/// Font: Work Sans everywhere, matching the web app's --font-work-sans.
/// The web app also loads IBM Plex Mono and Poppins, but neither is wired
/// into any actual CSS rule there (Poppins is dashboard-only — see
/// home_screen.dart's `.dash` extension) — so only Work Sans is the
/// default here.
///
/// Bundled as a local asset (pubspec.yaml's fonts: section), not fetched
/// from Google's CDN at runtime via the google_fonts package — matches
/// web's own next/font setup, which self-hosts this same family too. The
/// google_fonts package's runtime fetch is a real reliability risk: on a
/// fresh install (no cached font yet) it needs a successful network
/// round-trip before the custom font applies, and silently falls back to
/// the system font if that fetch is slow/fails — exactly the kind of
/// intermittent "fonts look different" symptom this was causing.
class MkText {
  MkText._();

  static const TextStyle _base = TextStyle(fontFamily: 'WorkSans');

  static TextStyle get h1 => _base.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.015 * 32,
        color: MkColors.charcoal,
      );

  static TextStyle get h2 => _base.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.015 * 22,
        color: MkColors.charcoal,
      );

  static TextStyle get h3 => _base.copyWith(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.005 * 17,
        color: MkColors.charcoal,
      );

  static TextStyle get body => _base.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
        color: MkColors.charcoal,
      );

  static TextStyle get bodySmall => _base.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: MkColors.darkGray,
      );

  static TextStyle get caption => _base.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: MkColors.mutedGray,
      );

  /// Small uppercase section labels ("Recent order", "Your membership") —
  /// matches globals.css's .eyebrow class exactly. Callers are
  /// responsible for uppercasing the string themselves (CSS
  /// text-transform has no direct Dart equivalent on a TextStyle).
  static TextStyle get eyebrow => _base.copyWith(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.08 * 11.5,
        color: MkColors.teal700,
      );

  /// Prices, cart totals, quantities, THC/CBD percentages — every numeric
  /// value that needs digits to line up in a column. Matches the web app's
  /// `font-variant-numeric: tabular-nums` rule, applied everywhere a price
  /// or metric is shown (see ProductCard.js, cart.js, admin/executive.js).
  static TextStyle price({double fontSize = 17}) => _base.copyWith(
        fontSize: fontSize,
        fontWeight: FontWeight.w800,
        color: MkColors.charcoal,
        fontFeatures: const [FontFeature.tabularFigures()],
      );
}
