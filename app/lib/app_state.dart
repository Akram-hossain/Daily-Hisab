import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/strings.dart';
import 'theme/palette.dart';
import 'ui/widgets/money.dart';

/// Language and appearance. Everything else that persists lives in SQLite;
/// these two are read before the database opens, so they sit in prefs.
class AppSettings extends ChangeNotifier {
  AppSettings._();

  static final AppSettings instance = AppSettings._();

  static const _kLang = 'lang';
  static const _kTheme = 'theme_mode';
  static const _kAccent = 'accent';
  static const _kCustomAccent = 'accent_custom';
  static const _kTextScale = 'text_scale';
  static const _kCurrency = 'currency';

  AppLang lang = AppLang.en;
  ThemeMode themeMode = ThemeMode.system;
  AccentChoice accent = AccentChoice.sand;

  /// A colour the user mixed. When this is set it wins over [accent];
  /// picking one of the five swatches clears it again.
  Color? customAccent;

  /// How big every word in the app is, as a multiple. 1 is the design
  /// size; the row in Settings allows 0.8 to 1.4, which is the range
  /// where the layouts still hold.
  double textScale = 1;

  /// Which symbol the figures carry.
  Currency currency = Currency.bdt;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    lang = p.getString(_kLang) == 'bn' ? AppLang.bn : AppLang.en;
    accent = AccentChoice.fromName(p.getString(_kAccent));
    final custom = p.getInt(_kCustomAccent);
    customAccent = custom == null ? null : Color(custom);
    textScale = (p.getDouble(_kTextScale) ?? 1).clamp(0.8, 1.4);
    currency = Currency.fromName(p.getString(_kCurrency));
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

  Future<void> setAccent(AccentChoice value) async {
    if (accent == value && customAccent == null) return;
    accent = value;
    customAccent = null;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kAccent, value.name);
    await p.remove(_kCustomAccent);
  }

  Future<void> setCustomAccent(Color value) async {
    customAccent = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kCustomAccent, value.toARGB32());
  }

  /// Back to how the app shipped. Only the keys this class owns are
  /// touched — the lock keeps its own, and clears them itself.
  Future<void> reset() async {
    lang = AppLang.en;
    themeMode = ThemeMode.system;
    accent = AccentChoice.sand;
    customAccent = null;
    textScale = 1;
    currency = Currency.bdt;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    for (final key in const [
      _kLang,
      _kTheme,
      _kAccent,
      _kCustomAccent,
      _kTextScale,
      _kCurrency,
    ]) {
      await p.remove(key);
    }
  }

  Future<void> setCurrency(Currency value) async {
    if (currency == value) return;
    currency = value;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kCurrency, value.name);
  }

  Future<void> setTextScale(double value) async {
    final next = value.clamp(0.8, 1.4);
    if (textScale == next) return;
    textScale = next;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble(_kTextScale, next);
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
