import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// Hand-drawn so the app carries no charting dependency: two painters is
/// less code than keeping a library's API in step across versions.
class DonutChart extends StatelessWidget {
  const DonutChart({
    super.key,
    required this.values,
    required this.colors,
    this.size = 112,
    this.stroke = 11,
    this.center,
  });

  final List<int> values;
  final List<Color> colors;
  final double size;
  final double stroke;
  final Widget? center;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _DonutPainter(
              values: values,
              colors: colors,
              stroke: stroke,
              track: context.c.faint,
            ),
          ),
          if (center != null) center!,
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({
    required this.values,
    required this.colors,
    required this.stroke,
    required this.track,
  });

  final List<int> values;
  final List<Color> colors;
  final double stroke;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.width - stroke) / 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawCircle(size.center(Offset.zero), r, base);

    final total = values.fold<int>(0, (a, b) => a + b);
    if (total <= 0) return;

    // A hairline gap between slices keeps neighbouring colours readable.
    const gap = 0.018;
    var start = -math.pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = (values[i] / total) * math.pi * 2;
      if (sweep <= 0) continue;
      canvas.drawArc(
        rect,
        start + gap / 2,
        math.max(sweep - gap, 0.004),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = colors[i % colors.length],
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter old) =>
      !listEquals(old.values, values) || old.track != track;
}

/// One bar per day of the month. Today is picked out; days still to come
/// are drawn faint so the month reads as unfinished rather than empty.
class DayBars extends StatelessWidget {
  const DayBars({
    super.key,
    required this.values,
    required this.todayIndex,
    this.height = 104,
  });

  final List<int> values;
  final int todayIndex;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final max = values.isEmpty ? 1 : values.reduce(math.max);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < values.length; i++) ...[
            Expanded(
              child: Container(
                height: max <= 0
                    ? 3
                    : math.max(3, (values[i] / max) * height),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: i == todayIndex
                      ? c.fill
                      : i > todayIndex
                          ? c.hair
                          : HSLColor.fromAHSL(
                              1,
                              (192 + i * 3.4) % 360,
                              0.58,
                              Theme.of(context).brightness == Brightness.dark
                                  ? 0.52
                                  : 0.60,
                            ).toColor(),
                ),
              ),
            ),
            if (i != values.length - 1) const SizedBox(width: 3),
          ],
        ],
      ),
    );
  }
}
