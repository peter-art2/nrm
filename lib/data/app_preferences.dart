import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._();

  static final AppPreferences instance = AppPreferences._();

  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  static const String _keyThemeMode = 'theme_mode';
  static const String _keyLyricFontSize = 'lyric_font_size';
  static const String _keySlideIncludeTitle = 'slide_include_title';
  static const String _keySlideIncludeAmen = 'slide_include_amen';

  static const double minLyricFontSize = 14.0;
  static const double maxLyricFontSize = 32.0;
  static const double defaultLyricFontSize = 19.0;

  Future<ThemeMode> loadThemeMode() async {
    final value = await _prefs.getString(_keyThemeMode);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _prefs.setString(_keyThemeMode, value);
  }

  Future<double> loadLyricFontSize() async {
    final value = await _prefs.getDouble(_keyLyricFontSize);
    if (value == null) return defaultLyricFontSize;
    return value.clamp(minLyricFontSize, maxLyricFontSize);
  }

  Future<void> saveLyricFontSize(double size) async {
    await _prefs.setDouble(
      _keyLyricFontSize,
      size.clamp(minLyricFontSize, maxLyricFontSize),
    );
  }

  Future<bool> loadSlideIncludeTitle() async {
    return (await _prefs.getBool(_keySlideIncludeTitle)) ?? true;
  }

  Future<void> saveSlideIncludeTitle(bool value) async {
    await _prefs.setBool(_keySlideIncludeTitle, value);
  }

  Future<bool> loadSlideIncludeAmen() async {
    return (await _prefs.getBool(_keySlideIncludeAmen)) ?? true;
  }

  Future<void> saveSlideIncludeAmen(bool value) async {
    await _prefs.setBool(_keySlideIncludeAmen, value);
  }
}
