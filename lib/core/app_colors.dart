import 'package:flutter/material.dart';

/// Warna yang berubah mengikuti mode Terang / Gelap.
/// Pakai lewat context: `context.c.muted`, `context.c.surface`, dst.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.isDark,
    required this.page,
    required this.surface,
    required this.ink,
    required this.muted,
    required this.mutedSoft,
    required this.line,
    required this.pill,
    required this.chipBg,
    required this.btn,
    required this.teal,
    required this.danger,
    required this.placeholder,
  });

  final bool isDark;

  /// Latar halaman.
  final Color page;

  /// Latar kartu, panel, dan kolom isian.
  final Color surface;

  /// Teks utama.
  final Color ink;

  /// Teks keterangan.
  final Color muted;

  /// Teks yang lebih samar (misalnya tanggal yang sudah lewat).
  final Color mutedSoft;

  /// Garis tepi.
  final Color line;

  /// Latar pilihan aktif (chip, menu bawah, rentang tanggal).
  final Color pill;
  final Color chipBg;

  /// Tombol utama.
  final Color btn;

  /// Teal untuk teks, ikon, dan garis.
  final Color teal;

  /// Merah untuk aksi berbahaya (hapus, tolak).
  final Color danger;

  /// Latar kotak foto kosong.
  final Color placeholder;

  static const light = AppColors(
    isDark: false,
    page: Color(0xFFF6F1E7),
    surface: Colors.white,
    ink: Color(0xFF0F2A33),
    muted: Color(0xFF4A5F66),
    mutedSoft: Color(0xFF9AA7AB),
    line: Color(0xFF9FB0B5),
    pill: Color(0xFFCFE5E9),
    chipBg: Color(0xFFF3F9FA),
    btn: Color(0xFF0B6B78),
    teal: Color(0xFF0B6E78),
    danger: Color(0xFFB3361B),
    placeholder: Color(0xFFE3DED2),
  );

  static const dark = AppColors(
    isDark: true,
    page: Color(0xFF131B1E),
    surface: Color(0xFF1B2629),
    ink: Color(0xFFEEF3F3),
    muted: Color(0xFFA3B2B5),
    mutedSoft: Color(0xFF6F8387),
    line: Color(0xFF475A5F),
    pill: Color(0xFF24464C),
    chipBg: Color(0xFF1B2629),
    btn: Color(0xFF0F7F8D),
    teal: Color(0xFF5FC0CD),
    danger: Color(0xFFFF8A75),
    placeholder: Color(0xFF2A373B),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      isDark: t < 0.5 ? isDark : other.isDark,
      page: l(page, other.page),
      surface: l(surface, other.surface),
      ink: l(ink, other.ink),
      muted: l(muted, other.muted),
      mutedSoft: l(mutedSoft, other.mutedSoft),
      line: l(line, other.line),
      pill: l(pill, other.pill),
      chipBg: l(chipBg, other.chipBg),
      btn: l(btn, other.btn),
      teal: l(teal, other.teal),
      danger: l(danger, other.danger),
      placeholder: l(placeholder, other.placeholder),
    );
  }
}

extension AppColorsContext on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>() ?? AppColors.light;
}
