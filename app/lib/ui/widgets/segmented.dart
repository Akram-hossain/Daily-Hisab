import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../../theme/palette.dart';

/// A row of choices with one lit.
///
/// The lit pill slides from the old choice to the new one and the labels
/// cross-fade with it, so switching reads as the same control changing
/// its mind rather than one box going out and another coming on. Every
/// segmented control in the app is this widget: the settings panes, the
/// report's period, the ledger's kind, language, theme.
///
/// Segments are equal width, measured from the longest label, so the
/// pill can be positioned by index alone — and so the control does not
/// jump about when a label changes with the language.
class Segmented extends StatelessWidget {
  const Segmented({
    super.key,
    required this.labels,
    required this.index,
    required this.onSelect,
    this.expand = true,
    this.height = 40,
    this.fontSize = 11.5,
    this.gutter = 4,
    this.hPad = 12,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelect;

  /// Fills the width it is given. False measures the labels instead, for
  /// a control that sits inline beside something else.
  final bool expand;

  final double height;
  final double fontSize;

  /// The gap between the pill and the trough around it.
  final double gutter;

  /// Breathing room either side of a label, when measuring.
  final double hPad;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final scaler = MediaQuery.textScalerOf(context);
    final lit = index >= 0 && index < labels.length;

    final style = TextStyle(
      fontFamily: 'HindSiliguri',
      fontSize: fontSize,
      fontWeight: FontWeight.w600,
    );

    double widest = 0;
    if (!expand) {
      for (final label in labels) {
        final tp = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: TextDirection.ltr,
          textScaler: scaler,
        )..layout();
        widest = widest > tp.width ? widest : tp.width;
      }
    }

    return Container(
      height: height,
      width: expand ? null : (widest + hPad * 2) * labels.length + gutter * 2,
      padding: EdgeInsets.all(gutter),
      decoration: ShapeDecoration(
        color: c.sunken2,
        shape: const StadiumBorder(),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / labels.length;
          return Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                // Overshoots a hair and settles, which is what makes it
                // read as a thing that moved rather than a thing that
                // was redrawn somewhere else.
                curve: Curves.easeOutBack,
                left: w * (lit ? index : 0),
                top: 0,
                bottom: 0,
                width: w,
                child: AnimatedOpacity(
                  // An index outside the row means none of these is the
                  // answer — the choice came from somewhere else — so
                  // the pill goes out rather than lying about it.
                  opacity: lit ? 1 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: c.fill,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          if (i == index) return;
                          HapticFeedback.selectionClick();
                          onSelect(i);
                        },
                        child: Center(
                          child: AnimatedDefaultTextStyle(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            style: style.copyWith(
                              color:
                                  lit && i == index ? c.onFill : c.text3,
                            ),
                            child: Text(
                              labels[i],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
