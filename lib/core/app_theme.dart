import 'package:flutter/material.dart';

import 'app_colors.dart';

const kTeal = Color(0xFF0B6E78);
const kCoral = Color(0xFFC2542D);
const kBg = Color(0xFFF6F3EC);
const kInk = Color(0xFF0F2A33);
const kMuted = Color(0xFF4A5F66);
const kLine = Color(0xFFD8D2C4);

// Warna khusus tampilan Beranda (mengikuti desain baru).
const kPage = Color(0xFFF6F1E7);
const kBtn = Color(0xFF0B6B78);
const kPill = Color(0xFFCFE5E9);
const kChipBg = Color(0xFFF3F9FA);
const kHomeLine = Color(0xFF9FB0B5);
const kGold = Color(0xFFF0B04B);
const kClay = Color(0xFFC4522A);

/// Huruf berkait (serif) untuk judul. Memakai Georgia bila tersedia di perangkat.
TextStyle serif(double size,
        {FontWeight weight = FontWeight.w700, Color color = kInk, double? height}) =>
    TextStyle(
      fontFamily: 'Georgia',
      fontFamilyFallback: const ['Times New Roman', 'Noto Serif', 'serif'],
      fontSize: size,
      fontWeight: weight,
      color: color,
      height: height,
    );

ThemeData buildTheme([Brightness brightness = Brightness.light]) {
  final dark = brightness == Brightness.dark;
  final c = dark ? AppColors.dark : AppColors.light;
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: dark ? c.line : const Color(0xFF9FB3B8)),
  );
  final bg = dark ? c.page : kBg;
  final ink = dark ? c.ink : kInk;
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: kTeal,
      brightness: brightness,
      primary: dark ? c.btn : kTeal,
      onPrimary: Colors.white,
      secondary: kCoral,
      surface: dark ? c.surface : null,
    ),
    extensions: [c],
    scaffoldBackgroundColor: bg,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: ink,
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.surface,
      border: border,
      enabledBorder: border,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: kCoral,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.teal,
        minimumSize: const Size.fromHeight(48),
        side: BorderSide(color: c.teal),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.surface,
      indicatorColor: dark ? c.pill : const Color(0xFFCFE5E8),
    ),
  );
}
