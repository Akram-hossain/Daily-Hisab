import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

import 'palette.dart';

/// Type scale lifted straight from the approved design.
/// Titles are heavy (w700) and tightly tracked; small labels stay quiet at
/// w600 with wide tracking, which is what makes the titles read as titles.
class AppText {
  /// Weight for the bundled variable font, which does not follow
  /// `fontWeight` on its own.
  static const _bold = [FontVariation('wght', 700)];
  static const _semi = [FontVariation('wght', 600)];

  static const title = TextStyle(
    fontSize: 33,
    fontWeight: FontWeight.w700,
    fontVariations: _bold,
    letterSpacing: -1.15,
    height: 1.1,
  );

  static const sheetTitle = TextStyle(
    fontSize: 21,
    fontWeight: FontWeight.w700,
    fontVariations: _bold,
    letterSpacing: -0.63,
  );

  static const bigMoney = TextStyle(
    fontSize: 48,
    fontWeight: FontWeight.w700,
    fontVariations: _bold,
    letterSpacing: -2.4,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const keypadMoney = TextStyle(
    fontSize: 58,
    fontWeight: FontWeight.w700,
    fontVariations: _bold,
    letterSpacing: -3.2,
    height: 1,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const money = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w500,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static const caption = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w600,
    fontVariations: _semi,
    letterSpacing: 1.6,
  );

  static const captionSmall = TextStyle(
    fontSize: 9.5,
    fontWeight: FontWeight.w600,
    fontVariations: _semi,
    letterSpacing: 1.5,
  );

  static const rowTitle = TextStyle(fontSize: 14, fontWeight: FontWeight.w500);
  static const rowSub = TextStyle(fontSize: 10.5);
  static const body = TextStyle(fontSize: 12.5);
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
  static ThemeData build(Brightness brightness) {
    final p = brightness == Brightness.dark ? Palette.dark : Palette.light;
    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      // Latin keeps the platform's own font; anything it has no glyph for
      // — every Bengali letter, and ৳ — comes from the bundled Noto. The
      // fallback is what keeps the app readable with no network.
      fontFamilyFallback: const ['NotoSansBengali'],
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
