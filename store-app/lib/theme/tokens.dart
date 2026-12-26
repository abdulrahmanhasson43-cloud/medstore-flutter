import 'package:flutter/material.dart';

abstract final class T {
  static const ink = Color(0xFF161B28);
  static const panel = Color(0xFF0A0E1A);
  static const cardDark = Color(0xFF171B27);
  static const yellow = Color(0xFFF4ED5C);
  static const mint = Color(0xFF3EF2C8);
  static const mintDeep = Color(0xFF14BE96);
  static const mintMid = Color(0xFF2AD9B0);
  static const mintPale = Color(0xFF8FF5DC);
  static const offWhite = Color(0xFFFCF8F4);
  static const backdrop = Color(0xFFC9CDD0);
  static const pink = Color(0xFFF43F5E);
  static const greyText = Color(0xFF8A8F9C);
  static const line = Color(0xFFDDD8D2);
  static const paleBlue = Color(0xFFDCE9FB);

  static const rShell = 36.0;
  static const rPanel = 28.0;
  static const rCard = 24.0;

  // Manrope bundled as asset (same family google_fonts would fetch) so the
  // sample renders identically offline and in golden tests.
  static TextStyle s(double size, FontWeight w, Color c, {double h = 1.15}) =>
      TextStyle(
        fontFamily: 'Manrope',
        fontSize: size,
        fontWeight: w,
        color: c,
        height: h,
        letterSpacing: -0.2,
        fontVariations: [FontVariation('wght', (w.index + 1) * 100.0)],
      );
}
