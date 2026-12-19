import 'package:flutter/material.dart';

import 'data/app_preferences.dart';
import 'data/platform_init.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  initDesktopDatabase();

  final prefs = AppPreferences.instance;
  final initialTheme = await prefs.loadThemeMode();
  final initialFontSize = await prefs.loadLyricFontSize();
  final initialIncludeTitle = await prefs.loadSlideIncludeTitle();
  final initialIncludeAmen = await prefs.loadSlideIncludeAmen();

  runApp(
    NrmApp(
      initialThemeMode: initialTheme,
      initialLyricFontSize: initialFontSize,
      initialSlideIncludeTitle: initialIncludeTitle,
      initialSlideIncludeAmen: initialIncludeAmen,
    ),
  );
}

class NrmApp extends StatefulWidget {
  const NrmApp({
    super.key,
    required this.initialThemeMode,
    required this.initialLyricFontSize,
    required this.initialSlideIncludeTitle,
    required this.initialSlideIncludeAmen,
  });

  final ThemeMode initialThemeMode;
  final double initialLyricFontSize;
  final bool initialSlideIncludeTitle;
  final bool initialSlideIncludeAmen;

  @override
  State<NrmApp> createState() => _NrmAppState();
}

class _NrmAppState extends State<NrmApp> {
  final AppPreferences _prefs = AppPreferences.instance;

  late ThemeMode _themeMode = widget.initialThemeMode;
  late double _lyricFontSize = widget.initialLyricFontSize;
  late bool _slideIncludeTitle = widget.initialSlideIncludeTitle;
  late bool _slideIncludeAmen = widget.initialSlideIncludeAmen;

  void _setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    _prefs.saveThemeMode(mode);
  }

  void _setLyricFontSize(double size) {
    final clamped = size.clamp(
      AppPreferences.minLyricFontSize,
      AppPreferences.maxLyricFontSize,
    );
    setState(() => _lyricFontSize = clamped);
    _prefs.saveLyricFontSize(clamped);
  }

  void _setSlideIncludeTitle(bool value) {
    setState(() => _slideIncludeTitle = value);
    _prefs.saveSlideIncludeTitle(value);
  }

  void _setSlideIncludeAmen(bool value) {
    setState(() => _slideIncludeAmen = value);
    _prefs.saveSlideIncludeAmen(value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NRM',
      debugShowCheckedModeBanner: false,
      themeMode: _themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: HomeShell(
        themeMode: _themeMode,
        lyricFontSize: _lyricFontSize,
        slideIncludeTitle: _slideIncludeTitle,
        slideIncludeAmen: _slideIncludeAmen,
        onThemeModeChanged: _setThemeMode,
        onFontSizeChanged: _setLyricFontSize,
        onSlideIncludeTitleChanged: _setSlideIncludeTitle,
        onSlideIncludeAmenChanged: _setSlideIncludeAmen,
      ),
    );
  }
}
