import 'package:flutter/material.dart';

/// Every colour in the app. Colour only ever means a budget state or an
/// action — never decoration. Keep it that way when adding to this file.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.base,
    required this.panel,
    required this.sunken,
    required this.sunken2,
    required this.bar,
    required this.behind,
    required this.text,
    required this.textBright,
    required this.text2,
    required this.text3,
    required this.text4,
    required this.text5,
    required this.accent,
    required this.fill,
    required this.onFill,
    required this.jade,
    required this.amber,
    required this.coral,
    required this.hair,
    required this.faint,
    required this.tintAmber,
    required this.tintJade,
    required this.tintBlue,
    required this.tintLilac,
    required this.tintGrey,
    required this.inkAmber,
    required this.inkJade,
    required this.inkBlue,
    required this.inkLilac,
    required this.inkGrey,
    required this.villageInk,
    required this.villageWater,
    required this.villageSun,
    required this.villageOpacity,
    required this.glass,
    required this.panelShadow,
  });

  final Color base;
  final Color panel;
  final Color sunken;
  final Color sunken2;
  final Color bar;
  final Color behind;

  final Color text;
  final Color textBright;
  final Color text2;
  final Color text3;
  final Color text4;
  final Color text5;

  /// Small accents: active tab, section captions, links.
  final Color accent;

  /// Primary button fill, and the text colour that sits on it.
  final Color fill;
  final Color onFill;

  /// Budget states.
  final Color jade;
  final Color amber;
  final Color coral;

  final Color hair;
  final Color faint;

  final Color tintAmber;
  final Color tintJade;
  final Color tintBlue;
  final Color tintLilac;
  final Color tintGrey;

  final Color inkAmber;
  final Color inkJade;
  final Color inkBlue;
  final Color inkLilac;
  final Color inkGrey;

  final Color villageInk;
  final Color villageWater;
  final Color villageSun;
  final double villageOpacity;

  final Color glass;
  final List<BoxShadow> panelShadow;

  static const light = Palette(
    base: Color(0xFFF2F3F7),
    panel: Color(0xFFFFFFFF),
    sunken: Color(0xFFF6F7F9),
    sunken2: Color(0xFFEFF1F4),
    bar: Color(0xFFFFFFFF),
    behind: Color(0xFFD7DAE1),
    text: Color(0xFF0F1115),
    textBright: Color(0xFF2C333C),
    text2: Color(0xFF5E6672),
    text3: Color(0xFF8A919C),
    text4: Color(0xFF8A919C),
    text5: Color(0xFFA8AEB8),
    accent: Color(0xFF8A6A2A),
    fill: Color(0xFF14171C),
    onFill: Color(0xFFFFFFFF),
    jade: Color(0xFF0A6A50),
    amber: Color(0xFF8A5A05),
    coral: Color(0xFFA8261C),
    hair: Color(0xFFEDEFF3),
    faint: Color(0xFFE8EAEE),
    tintAmber: Color(0xFFFCE8CC),
    tintJade: Color(0xFFD4EFE3),
    tintBlue: Color(0xFFD9E6FD),
    tintLilac: Color(0xFFE8DEFC),
    tintGrey: Color(0xFFE9ECF2),
    inkAmber: Color(0xFF8A5A05),
    inkJade: Color(0xFF0A6A50),
    inkBlue: Color(0xFF1F4FD8),
    inkLilac: Color(0xFF5B2BA0),
    inkGrey: Color(0xFF5E6672),
    villageInk: Color(0xFF7A5F2A),
    villageWater: Color(0xFF0A6A50),
    villageSun: Color(0xFFE8A93C),
    villageOpacity: 0.95,
    glass: Color(0xB8FFFFFF),
    panelShadow: [
      BoxShadow(color: Color(0x0D0F1115), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x0A0F1115), blurRadius: 20, offset: Offset(0, 8)),
    ],
  );

  static const dark = Palette(
    base: Color(0xFF0A0B0D),
    panel: Color(0xFF14161A),
    sunken: Color(0xFF101215),
    sunken2: Color(0xFF121418),
    bar: Color(0xFF0F1114),
    behind: Color(0xFF000000),
    text: Color(0xFFF4F5F6),
    textBright: Color(0xFFC9CFD6),
    text2: Color(0xFF9AA0A9),
    text3: Color(0xFF868D96),
    text4: Color(0xFF6E747D),
    text5: Color(0xFF5A6069),
    accent: Color(0xFFD9BE7E),
    fill: Color(0xFFD9BE7E),
    onFill: Color(0xFF14161A),
    jade: Color(0xFF4FD8A6),
    amber: Color(0xFFE8B45C),
    coral: Color(0xFFF2766B),
    hair: Color(0x0FFFFFFF),
    faint: Color(0x17FFFFFF),
    tintAmber: Color(0x1FE8B45C),
    tintJade: Color(0x1F4FD8A6),
    tintBlue: Color(0x1F7FA8FF),
    tintLilac: Color(0x1FC39BFF),
    tintGrey: Color(0x12FFFFFF),
    inkAmber: Color(0xFFE8B45C),
    inkJade: Color(0xFF4FD8A6),
    inkBlue: Color(0xFF7FA8FF),
    inkLilac: Color(0xFFC39BFF),
    inkGrey: Color(0xFF9AA0A9),
    villageInk: Color(0xFFD9BE7E),
    villageWater: Color(0xFF4FD8A6),
    villageSun: Color(0xFFD9BE7E),
    villageOpacity: 0.52,
    glass: Color(0xB214161A),
    panelShadow: [],
  );

  /// Tint and ink for a category colour key stored in the database.
  /// A colour the user mixed, written as '#RRGGBB'. Named keys are
  /// still the common case; this is the escape hatch for the rest.
  static Color? customColour(String key) {
    if (key.length != 7 || !key.startsWith('#')) return null;
    final value = int.tryParse(key.substring(1), radix: 16);
    return value == null ? null : Color(0xFF000000 | value);
  }

  Color tintFor(String key) {
    final custom = customColour(key);
    if (custom != null) return custom.withValues(alpha: 0.2);
    switch (key) {
      case 'amber':
        return tintAmber;
      case 'jade':
        return tintJade;
      case 'blue':
        return tintBlue;
      case 'lilac':
        return tintLilac;
      default:
        return tintGrey;
    }
  }

  Color inkFor(String key) {
    final custom = customColour(key);
    if (custom != null) return custom;
    switch (key) {
      case 'amber':
        return inkAmber;
      case 'jade':
        return inkJade;
      case 'blue':
        return inkBlue;
      case 'lilac':
        return inkLilac;
      default:
        return inkGrey;
    }
  }
  /// Only the fields the accent moves are nameable. The rest of a
  /// palette is structure — surfaces, text ramps, hairlines — and nothing
  /// in the app has any business changing those one at a time.
  @override
  Palette copyWith({Color? accent, Color? fill, Color? villageSun}) =>
      Palette(
        base: base,
        panel: panel,
        sunken: sunken,
        sunken2: sunken2,
        bar: bar,
        behind: behind,
        text: text,
        textBright: textBright,
        text2: text2,
        text3: text3,
        text4: text4,
        text5: text5,
        accent: accent ?? this.accent,
        fill: fill ?? this.fill,
        onFill: onFill,
        jade: jade,
        amber: amber,
        coral: coral,
        hair: hair,
        faint: faint,
        tintAmber: tintAmber,
        tintJade: tintJade,
        tintBlue: tintBlue,
        tintLilac: tintLilac,
        tintGrey: tintGrey,
        inkAmber: inkAmber,
        inkJade: inkJade,
        inkBlue: inkBlue,
        inkLilac: inkLilac,
        inkGrey: inkGrey,
        villageInk: villageInk,
        villageWater: villageWater,
        villageSun: villageSun ?? this.villageSun,
        villageOpacity: villageOpacity,
        glass: glass,
        panelShadow: panelShadow,
      );

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    return t < 0.5 ? this : other;
  }
}

extension PaletteOf on BuildContext {
  Palette get c => Theme.of(this).extension<Palette>()!;
}

/// The one colour the user gets to choose.
///
/// In the dark theme it is the solid fill as well as the accent — the add
/// button, the primary buttons, the active tab — so picking one changes
/// the character of the whole app. In the light theme the fill stays near
/// black on purpose: it is what gives that theme its contrast, and a pale
/// accent behind white text would not survive it. There the choice shows
/// in the accent and in the sun over the village.
enum AccentChoice {
  sand(Color(0xFFD9BE7E), Color(0xFF8A6A2A), Color(0xFFE8A93C)),
  jade(Color(0xFF4FD8A6), Color(0xFF0A6A50), Color(0xFF3FBF8F)),
  sky(Color(0xFF7FC4F5), Color(0xFF1D5E8C), Color(0xFF4FA8E0)),
  rose(Color(0xFFF2A3A3), Color(0xFF9C3B46), Color(0xFFE07A7A)),
  violet(Color(0xFFC2ABF0), Color(0xFF5B3FA0), Color(0xFF9B7FE0));

  const AccentChoice(this.dark, this.light, this.sun);

  /// Light enough to carry dark text on it: used as both fill and accent
  /// in the dark theme.
  final Color dark;

  /// Dark enough to read as text and hairlines on a pale page.
  final Color light;

  /// The sun in the village drawing, in the light theme.
  final Color sun;

  static AccentChoice fromName(String? name) => values.firstWhere(
        (a) => a.name == name,
        orElse: () => AccentChoice.sand,
      );
}

extension PaletteAccent on Palette {
  /// A colour the user mixed themselves, worked into the palette the
  /// same way one of the five is.
  ///
  /// The picked colour is used as given for the moon and the light
  /// theme's text accent, but the dark theme's [fill] is the background
  /// of a button with dark text on it, so it is pushed into a band where
  /// that text still reads. Somebody will pick near-black, and the app
  /// should bend rather than hand them an unreadable button.
  Palette withCustomAccent(Color seed, Brightness brightness) {
    final hsl = HSLColor.fromColor(seed);
    if (brightness == Brightness.dark) {
      final lit = hsl
          .withLightness(hsl.lightness.clamp(0.52, 0.86))
          .withSaturation(hsl.saturation.clamp(0.18, 1))
          .toColor();
      return copyWith(accent: lit, fill: lit, villageSun: lit);
    }
    final deep =
        hsl.withLightness(hsl.lightness.clamp(0.18, 0.42)).toColor();
    return copyWith(accent: deep, villageSun: seed);
  }

  /// This palette recoloured around [accent]. Only the handful of fields
  /// that carry the accent move; everything structural stays put.
  Palette withAccent(AccentChoice accent, Brightness brightness) {
    if (brightness == Brightness.dark) {
      return copyWith(
        accent: accent.dark,
        fill: accent.dark,
        villageSun: accent.dark,
      );
    }
    return copyWith(accent: accent.light, villageSun: accent.sun);
  }
}
