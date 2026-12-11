import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/strings.dart';

/// Language and appearance. Everything else that persists lives in SQLite;
/// these two are read before the database opens, so they sit in prefs.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _kLang = 'lang';
  static const _kTheme = 'theme_mode';

  AppLang lang = AppLang.en;
  ThemeMode themeMode = ThemeMode.system;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString(_kLang) == 'bn' ? AppLang.bn : AppLang.en;
    switch (p.getString(_kTheme)) {
      case 'light':
        themeMode = ThemeMode.light;
      case 'dark':
        themeMode = ThemeMode.dark;
      default:
        themeMode = ThemeMode.system;
    }
  }

  Future<void> setLang(AppLang value) async {
    if (lang == value) return;
    lang = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kLang, value == AppLang.bn ? 'bn' : 'en');
  }

  Future<void> setThemeMode(ThemeMode value) async {
    if (themeMode == value) return;
    themeMode = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(
      _kTheme,
      switch (value) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      },
    );
  }
}
