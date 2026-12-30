import 'package:flutter/material.dart';

class C {
  static const red = Color(0xFFE0301E), redDeep = Color(0xFFB92013), maroon = Color(0xFF4B0D16), blush = Color(0xFFFFCFC8), butter = Color(0xFFFFF0D2), marigold = Color(0xFFFFB52E), mint = Color(0xFFCFE8DC), leaf = Color(0xFF13794A), rubber = Color(0xFF1A1614), cream = Color(0xFFFFE3AE), mute = Color(0xFF7A4A48), white = Color(0xFFFFFFFF), night = Color(0xFF182B3A);
  static Color ink(Color bg) => switch (bg) { red => white, maroon || rubber || night || leaf => butter, _ => maroon };
  static bool dark(Color bg) => bg == red || bg == maroon || bg == rubber || bg == night || bg == leaf;
  static Color soft(Color bg) => dark(bg) ? const Color(0xFFFFE1DA) : mute;
  static Color brand(String id) => switch (id) { 'ceat' => red, 'apollo' => marigold, 'mrf' => rubber, 'jk' => blush, _ => maroon };

  /// On small cards a black tyre needs a light ground.
  static Color card(String id) => id == 'mrf' ? mint : brand(id);
}

const _fall = ['AnekExt', 'AnekDeva'];

/// One text style for the whole app. [w] is weight 100–800, [wd] is the width axis 75–125.
TextStyle ts(double size, {double w = 500, Color? c, double? h, double ls = 0, double wd = 100, bool tab = false}) => TextStyle(
      fontFamily: 'Anek', fontFamilyFallback: _fall, fontSize: size, height: h ?? (size >= 26 ? 1.0 : 1.32), leadingDistribution: TextLeadingDistribution.even, color: c, letterSpacing: size * (ls != 0 ? ls : size >= 26 ? -.035 : size >= 19 ? -.018 : 0),
      fontWeight: w >= 700 ? FontWeight.w700 : w >= 600 ? FontWeight.w600 : FontWeight.w500, fontVariations: [FontVariation('wght', w), FontVariation('wdth', wd)], fontFeatures: tab ? const [FontFeature.tabularFigures()] : null);
TextStyle hand(double size, {Color? c}) => TextStyle(fontFamily: 'Kalam', fontFamilyFallback: const ['KalamDeva', 'AnekExt'], fontSize: size, height: 1.1, color: c, fontWeight: FontWeight.w700);

const rad = 28.0, gap = 6.0, pad = 14.0;
const wideAt = 900.0;
bool isWide(BuildContext c) => MediaQuery.sizeOf(c).width >= wideAt;

/// Side gutter: content never runs wider than 1160 on a computer.
double gutter(BuildContext c) {
  final w = MediaQuery.sizeOf(c).width;
  return w < wideAt ? pad : ((w - 1160) / 2).clamp(28.0, 2000.0);
}

ThemeData theme() => ThemeData(
      useMaterial3: true, scaffoldBackgroundColor: C.butter, fontFamily: 'Anek', splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent, hoverColor: Colors.transparent,
      colorScheme: ColorScheme.fromSeed(seedColor: C.red, primary: C.red, surface: C.butter, onSurface: C.maroon), textSelectionTheme: const TextSelectionThemeData(cursorColor: C.red, selectionColor: Color(0x55E0301E), selectionHandleColor: C.red));
