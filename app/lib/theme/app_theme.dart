import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'palette.dart';

/// Type scale lifted straight from the approved design.
/// Titles are heavy (w700) and tightly tracked; small labels stay quiet at
/// w600 with wide tracking, which is what makes the titles read as titles.
///
/// Two Bengali families, each doing what it is good at. Hind Siliguri sets
/// the display type — titles, the big figures, the small uppercase labels
/// on buttons — where its tighter, more even forms hold a tracked line
/// together. Noto Sans Bengali sets everything meant to be read rather
/// than scanned, where its wider counters are easier at small sizes.
///
/// Both are named outright on every style instead of being left to font
/// fallback. Fallback picks a family glyph by glyph, which is how a
/// conjunct ends up split across two fonts and drawn wrong.
class AppText {
  static const _display = 'HindSiliguri';
  static const _text = 'NotoSansBengali';

  /// Small labels are tracked wide in English, which is what makes them
  /// read as labels. Bengali cannot take it: a letter and the sign that
  /// belongs to it are separate glyphs, and tracking pushes them apart,
  /// so a perfectly spelled word comes out looking broken. Bengali gets
  /// its labels at normal spacing, and so do the tighter display sizes.
  static TextStyle tracked(TextStyle style, bool bn) =>
      bn ? style.copyWith(letterSpacing: 0) : style;

  /// Same reasoning for the headline sizes, where the design tracks the
  /// Latin in rather than out.
  static TextStyle display(TextStyle style, bool bn) =>
      bn ? style.copyWith(letterSpacing: 0) : style;

  /// Noto is a variable font: it ignores `fontWeight` and follows its
  /// weight axis, so a heavier cut has to be asked for like this.
  static const _semiText = [FontVariation('wght', 600)];
  static const _boldText = [FontVariation('wght', 700)];

  /// **Anything that can contain a Bengali digit is set in Noto.**
  ///
  /// Hind Siliguri draws ১ (one) as a stray tick in its Regular, Medium
  /// and SemiBold files — the glyph is there but malformed, so a date or
  /// an amount loses a digit outright. Only its Bold file draws ১
  /// properly. Rather than depend on the one weight that works, every
  /// style that can hold a number uses Noto, whose digits are correct at
  /// every weight, and asks the weight axis for the presence that was
  /// missing at 400. Hind is left to the headline words, which have no
  /// digits in them.
  ///
  /// Checked against both files directly, not assumed: see the font
  /// comparison in tool/fonttest.html.
  static const figures = _semiText;

  static const title = TextStyle(
    fontFamily: _display,
    fontSize: 33,
    fontWeight: FontWeight.w700,
    letterSpacing: -1.15,
    height: 1.1,
  );

  static const sheetTitle = TextStyle(
    fontFamily: _display,
    fontSize: 21,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.63,
  );

  static const bigMoney = TextStyle(
    fontFamily: _text,
    fontVariations: _boldText,
    fontSize: 48,
    fontWeight: FontWeight.w700,
    letterSpacing: -2.4,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const keypadMoney = TextStyle(
    fontFamily: _text,
    fontVariations: _boldText,
    fontSize: 58,
    fontWeight: FontWeight.w700,
    letterSpacing: -3.2,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const money = TextStyle(
    fontFamily: _text,
    fontVariations: _semiText,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const caption = TextStyle(
    fontFamily: _text,
    fontVariations: _semiText,
    fontSize: 10,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.6,
  );

  static const captionSmall = TextStyle(
    fontFamily: _text,
    fontVariations: _semiText,
    fontSize: 9.5,
    fontWeight: FontWeight.w600,
    letterSpacing: 1.5,
  );

  static const rowTitle =
      TextStyle(fontFamily: _text, fontSize: 14, fontWeight: FontWeight.w500);
  static const rowSub = TextStyle(fontFamily: _text, fontSize: 10.5);

  /// Dates, counts, anything small and numeric. Same size as [rowSub] and
  /// meant to sit beside it, but drawn by the family that gives the
  /// Bengali digits enough weight to read at this size.
  static const rowFigure = TextStyle(
    fontFamily: _text,
    fontVariations: _semiText,
    fontSize: 10.5,
  );

  /// One key of the amount keypad. The digit is the whole control, so it
  /// is set in the display family at a weight that carries.
  static const keypadKey = TextStyle(
    fontFamily: _text,
    fontVariations: _semiText,
    fontSize: 25,
  );
  static const body = TextStyle(fontFamily: _text, fontSize: 12.5);
}

/// How every bottom sheet rises and falls. It matches the page
/// transition, so a sheet and a pushed page feel like the same gesture.
const kSheetMotion = AnimationStyle(
  duration: Duration(milliseconds: 380),
  reverseDuration: Duration(milliseconds: 260),
  curve: Curves.easeOutCubic,
  reverseCurve: Curves.easeInCubic,
);

class AppTheme {
  static ThemeData build(
    Brightness brightness,
    AccentChoice accent, {
    Color? custom,
  }) {
    final root = brightness == Brightness.dark ? Palette.dark : Palette.light;
    final p = custom == null
        ? root.withAccent(accent, brightness)
        : root.withCustomAccent(custom, brightness);
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      // Everything not given a family of its own reads as body text, and
      // the display family stands behind it for the few glyphs Noto has
      // no drawing for. Neither is ever fetched: both ship in the build,
      // which is what keeps the app identical with no network.
      fontFamily: 'NotoSansBengali',
      fontFamilyFallback: const ['HindSiliguri'],
      // iOS page motion everywhere, browsers included: the new page slides
      // in from the right while the old one eases back under it. The
      // default on the web is a fade that makes every push feel the same.
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {
          for (final platform in TargetPlatform.values)
            platform: const CupertinoPageTransitionsBuilder(),
        },
      ),
      scaffoldBackgroundColor: p.base,
      colorScheme: ColorScheme.fromSeed(
        seedColor: p.accent,
        brightness: brightness,
      ).copyWith(surface: p.panel),
      splashFactory: InkSparkle.splashFactory,
    );

    return base.copyWith(
      extensions: <ThemeExtension<dynamic>>[p],
      textTheme: base.textTheme.apply(
        bodyColor: p.text,
        displayColor: p.text,
      ),
      iconTheme: IconThemeData(color: p.text2, size: 20),
      dividerTheme: DividerThemeData(color: p.hair, thickness: 1, space: 1),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.base,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(34)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.fill,
        contentTextStyle: TextStyle(color: p.onFill, fontSize: 13),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
