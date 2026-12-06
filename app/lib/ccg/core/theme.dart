import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// CCG design tokens: white & blue, IBM Plex Sans body, Space Grotesk display.
class C {
  static const blue = Color(0xFF1F5BFF);
  static const blueDark = Color(0xFF1846CC);
  static const blueSoft = Color(0xFFEAF0FF);
  static const ink = Color(0xFF0B1324);
  static const slate = Color(0xFF5B6478);
  static const mute = Color(0xFF98A0B3);
  static const line = Color(0xFFE6E9F0);
  static const canvas = Color(0xFFF6F8FC);
  static const white = Colors.white;
  static const green = Color(0xFF12B76A);
  static const greenSoft = Color(0xFFE7F8EF);
  static const amber = Color(0xFFF5A524);
  static const amberSoft = Color(0xFFFFF5E1);
  static const red = Color(0xFFE5484D);
  static const redSoft = Color(0xFFFDECEC);

  /// Colour for a 1–10 grade.
  static Color grade(double g) {
    if (g >= 9.5) return green;
    if (g >= 8.5) return blue;
    if (g >= 7) return amber;
    return red;
  }

  static Color gradeSoft(double g) {
    if (g >= 9.5) return greenSoft;
    if (g >= 8.5) return blueSoft;
    if (g >= 7) return amberSoft;
    return redSoft;
  }
}

class T {
  static const _display = 'SpaceGrotesk';
  static const _body = 'IBMPlexSans';
  static const _mono = 'JetBrainsMono';

  static TextStyle display(double size, {Color color = C.ink, FontWeight w = FontWeight.w700}) =>
      TextStyle(fontFamily: _display, fontSize: size, fontWeight: w, color: color, height: 1.12, letterSpacing: -0.4);
  static TextStyle body(double size, {Color color = C.ink, FontWeight w = FontWeight.w400, double height = 1.4}) =>
      TextStyle(fontFamily: _body, fontSize: size, fontWeight: w, color: color, height: height);
  static TextStyle mono(double size, {Color color = C.ink, FontWeight w = FontWeight.w600}) =>
      TextStyle(fontFamily: _mono, fontSize: size, fontWeight: w, color: color);
  static TextStyle label({Color color = C.slate}) =>
      TextStyle(fontFamily: _body, fontSize: 12, fontWeight: FontWeight.w600, color: color, letterSpacing: 0.6);
}

ThemeData ccgTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'IBMPlexSans',
    scaffoldBackgroundColor: C.canvas,
    colorScheme: ColorScheme.fromSeed(seedColor: C.blue, primary: C.blue, surface: C.white, brightness: Brightness.light),
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: C.canvas,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: C.ink,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: T.body(15, color: C.mute),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.line)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.blue, width: 1.6)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: C.red)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      contentTextStyle: T.body(14, color: C.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: CupertinoPageTransitionsBuilder(),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
    }),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: C.white, surfaceTintColor: Colors.transparent),
    dialogTheme: DialogThemeData(backgroundColor: C.white, surfaceTintColor: Colors.transparent, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
  );
}
