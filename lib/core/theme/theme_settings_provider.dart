import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preferensi tampilan Liquid Glass Biru Laut yang tersimpan secara lokal.
@immutable
class ThemeSettingsState {
  const ThemeSettingsState({
    this.darkMode = false,
    this.glassClarity = 0.5,
    this.powerSaving = false,
  });

  final bool darkMode;
  final double glassClarity; // 0.0 (bening) - 1.0 (pekat)
  final bool powerSaving;

  ThemeSettingsState copyWith({
    bool? darkMode,
    double? glassClarity,
    bool? powerSaving,
  }) {
    return ThemeSettingsState(
      darkMode: darkMode ?? this.darkMode,
      glassClarity: (glassClarity ?? this.glassClarity).clamp(0.0, 1.0),
      powerSaving: powerSaving ?? this.powerSaving,
    );
  }
}

class ThemeSettingsNotifier extends StateNotifier<ThemeSettingsState> {
  ThemeSettingsNotifier() : super(const ThemeSettingsState()) {
    _load();
  }

  static const _kDarkMode = 'lg_dark_mode';
  static const _kClarity = 'lg_glass_clarity';
  static const _kPowerSaving = 'lg_power_saving';

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      state = ThemeSettingsState(
        darkMode: prefs.getBool(_kDarkMode) ?? false,
        glassClarity: (prefs.getDouble(_kClarity) ?? 0.5).clamp(0.0, 1.0),
        powerSaving: prefs.getBool(_kPowerSaving) ?? false,
      );
    } catch (_) {}
  }

  Future<void> setDarkMode(bool value) async {
    state = state.copyWith(darkMode: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kDarkMode, value);
    } catch (_) {}
  }

  Future<void> setGlassClarity(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    state = state.copyWith(glassClarity: clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_kClarity, clamped);
    } catch (_) {}
  }

  Future<void> setPowerSaving(bool value) async {
    state = state.copyWith(powerSaving: value);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kPowerSaving, value);
    } catch (_) {}
  }
}

final themeSettingsProvider =
    StateNotifierProvider<ThemeSettingsNotifier, ThemeSettingsState>(
  (ref) => ThemeSettingsNotifier(),
);
