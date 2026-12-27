import 'package:flutter/material.dart';

/// Design system taken token-by-token from the owner's reference files
/// (DESIGN.md / theme.css / variables.css): warm-dark editorial canvas,
/// cream typography, bark elevated surface, cork hairlines, driftwood
/// muted tone, ember accent used rarely, no shadow elevation, radius
/// vocabulary 12 / 22.5 / 36 / 9999 / 0, weights 400-500 only.
abstract final class T {
  // Exact file tokens.
  static const cream = Color(0xFFFFEDD7); // --color-warm-cream
  static const walnut = Color(0xFF100904); // --color-walnut-shadow
  static const bark = Color(0xFF382416); // --color-bark-brown
  static const cork = Color(0xFF40372E); // --color-cork-border
  static const driftwood = Color(0xFF6C5F51); // --color-driftwood
  static const ember = Color(0xFFDC5000); // --color-ember-accent
  static const pureBlack = Color(0xFF000000); // icons/decor only

  // Semantic aliases so every screen speaks the same system.
  static const ink = cream; // primary text on walnut
  static const panel = walnut; // page canvas
  static const cardDark = bark; // elevated surface
  static const surface = bark;
  static const offWhite = walnut; // scaffold / dialog canvas
  static const backdrop = walnut;
  static const yellow = bark; // the one filled surface (CTA / active)
  static const mint = cream; // positive amounts in cream
  static const mintDeep = cream;
  static const mintMid = cream;
  static const mintPale = cream;
  static const pink = ember; // expenses / alerts accent text
  static const greyText = driftwood; // muted secondary text
  static const line = cork; // hairline borders
  static const paleBlue = bark;

  // Radius vocabulary from the files — nothing else.
  static const rCard = 12.0; // cards
  static const rPanel = 12.0;
  static const rShell = 12.0;
  static const rOutlined = 22.5; // ghost buttons
  static const rPill = 36.0; // filled pill CTA
  static const rFull = 9999.0;
  static const rInput = 0.0; // underline inputs

  // Spacing scale from the files.
  static const sp6 = 6.0, sp8 = 8.0, sp9 = 9.0, sp10 = 10.0, sp12 = 12.0;
  static const sp14 = 14.0, sp18 = 18.0, sp24 = 24.0, sp31 = 31.0;
  static const sp41 = 41.0, sp45 = 45.0, sp68 = 68.0;
  static const cardPadding = 24.0;
  static const elementGap = 18.0;

  // Type scale from the files.
  static const textDisplay = 51.0, leadingDisplay = 0.9;
  static const textHeading = 41.0, leadingHeading = 0.9;
  static const textBody = 29.0, leadingBody = 1.26;
  static const textHeadingSm = 24.0, leadingHeadingSm = 1.09;
  static const textSubheading = 18.0, leadingSubheading = 1.0;

  static bool arabic = true;
  static String logoVariant = 'base';

  /// Weights 400/500 only, letter-spacing normal (0) at every size.
  /// English: Manrope (closest bundled match to the file's display face);
  /// Arabic: Cairo, same weight discipline.
  static TextStyle s(double size, FontWeight w, Color c, {double h = 1.15}) =>
      TextStyle(
        inherit: false,
        fontFamily: arabic ? 'Cairo' : 'Manrope',
        fontFamilyFallback: const ['Manrope', 'Cairo'],
        fontSize: size,
        fontWeight: w.value >= 600 ? FontWeight.w500 : w,
        color: c,
        height: h,
        letterSpacing: 0,
        fontVariations:
            arabic ? null : [FontVariation('wght', (w.value >= 600 ? 500 : w.value).toDouble())],
      );
}
