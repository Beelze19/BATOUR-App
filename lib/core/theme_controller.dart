import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pilihan tampilan: Terang, Gelap, atau mengikuti sistem. Disimpan di perangkat.
class ThemeController extends ChangeNotifier {
  ThemeController._();
  static final instance = ThemeController._();

  static const _key = 'batour_theme';

  /// Bawaan: Terang.
  ThemeMode mode = ThemeMode.light;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      switch (prefs.getString(_key)) {
        case 'dark':
          mode = ThemeMode.dark;
        case 'system':
          mode = ThemeMode.system;
        default:
          mode = ThemeMode.light;
      }
    } catch (_) {}
  }

  Future<void> set(ThemeMode m) async {
    mode = m;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, m.name);
    } catch (_) {}
  }
}
