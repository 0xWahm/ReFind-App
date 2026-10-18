import 'package:flutter/material.dart';

/// Colour palette sampled from the ReFind design.
class C {
  static const bg = Color(0xFFF9F7F3);
  static const primary = Color(0xFF6E453A);
  static const tan = Color(0xFFDFD2C1);
  static const tanSoft = Color(0xFFF2EBE4);
  static const splash = Color(0xFFE1D4C2);
  static const ink = Color(0xFF2B1D18);
  static const muted = Color(0xFF7D726C);
  static const hint = Color(0xFF9A8F88);
  static const border = Color(0xFFE6DDD1);
  static const note = Color(0xFFEFE7DC);
  static const danger = Color(0xFFB3261E);
  static const avatar = Color(0xFFE7DCCB);
}

/// Body font (bundled in assets/fonts, works offline).
TextStyle sans(
  double size, {
  FontWeight weight = FontWeight.w400,
  Color color = C.ink,
  double? height,
  double? spacing,
}) =>
    TextStyle(
      fontFamily: 'Inter',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
      letterSpacing: spacing,
    );

/// Heading font (bundled in assets/fonts, works offline).
TextStyle serif(
  double size, {
  FontWeight weight = FontWeight.w500,
  Color color = C.ink,
  double? height,
}) =>
    TextStyle(
      fontFamily: 'Lora',
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

ThemeData buildTheme() {
  final base = ThemeData(
    useMaterial3: true,
    fontFamily: 'Inter',
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.primary,
      primary: C.primary,
      surface: C.bg,
    ),
    scaffoldBackgroundColor: C.bg,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(bodyColor: C.ink, displayColor: C.ink),
    splashFactory: InkRipple.splashFactory,
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: C.primary,
      foregroundColor: Colors.white,
      extendedTextStyle: sans(15, weight: FontWeight.w600, color: Colors.white),
      shape: const StadiumBorder(),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.ink,
      behavior: SnackBarBehavior.floating,
      contentTextStyle: sans(14, color: Colors.white),
    ),
  );
}
