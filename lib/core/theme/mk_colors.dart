import 'package:flutter/material.dart';

/// MontKailash brand palette, ported 1:1 from mk-frontend's
/// styles/globals.css (:root custom properties). Keep these two files in
/// sync if the web app's tokens ever change — this is not an independent
/// design decision, it's a port.
class MkColors {
  MkColors._();

  // Primary
  static const teal = Color(0xFF0F9B8E);
  static const teal600 = Color(0xFF0C8478);
  static const teal700 = Color(0xFF0A6B61);
  static const tealTint = Color(0xFFE3F6F4);

  static const deepNavy = Color(0xFF0B3D4A);
  static const navy700 = Color(0xFF082E38);

  // Neutrals
  static const cream = Color(0xFFF7F8F4);
  static const charcoal = Color(0xFF19231D);
  static const darkGray = Color(0xFF536057);
  static const mutedGray = Color(0xFF6B736C);
  static const lightGray = Color(0xFFE5EAE6);
  static const hairline = Color(0xFFEDF1ED);

  // Semantic
  static const amber = Color(0xFFC88718);
  static const amberBg = Color(0xFFFFF4D9);
  static const red = Color(0xFFB23A3A);
  static const redBg = Color(0xFFFCE8E8);
  static const blue = Color(0xFF2C6596);
  static const blueBg = Color(0xFFE8F1F9);
  static const routeBlue = Color(0xFF1B4F8C);
  static const purple = Color(0xFF6A4B8A);
  static const purpleBg = Color(0xFFF1EAF7);

  // Gradients (loyalty hero card, etc.)
  static const gradientNavy = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [deepNavy, Color(0xFF103F4C), teal],
    stops: [0.0, 0.4, 1.0],
  );

  static const gradientTeal = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF12A89A), teal600],
  );
}
