import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// The গ্রামীণ watermark: palms, a tin-roof hut, a horizon, a boat on the
/// river and a sunrise wash. It sits behind every screen at low opacity —
/// a watermark on good letterhead, never a wallpaper.
class VillageBackground extends StatelessWidget {
  const VillageBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Positioned.fill(
      child: IgnorePointer(
        child: Opacity(
          opacity: c.villageOpacity,
          child: CustomPaint(painter: _VillagePainter(c)),
        ),
      ),
    );
  }
}

class _VillagePainter extends CustomPainter {
  _VillagePainter(this.c);

  final Palette c;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    // The art is drawn for a 390pt-wide screen and scaled to whatever
    // phone it lands on, so the hut never drifts away from the title.
    final s = w / 390.0;

    final sun = Offset(296 * s, 32 * s);
    canvas.drawCircle(
      sun,
      200 * s,
      Paint()
        ..shader = RadialGradient(
          colors: [c.villageSun.withValues(alpha: 0.48), c.villageSun.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: sun, radius: 200 * s)),
    );

    final field = Offset(40 * s, size.height - 20 * s);
    canvas.drawCircle(
      field,
      230 * s,
      Paint()
        ..shader = RadialGradient(
          colors: [
            c.villageWater.withValues(alpha: 0.28),
            c.villageWater.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: field, radius: 230 * s)),
    );

    canvas.drawCircle(
      sun,
      14 * s,
      Paint()..color = c.villageSun.withValues(alpha: 0.34),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 92 * s, w, 70 * s),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            c.villageWater.withValues(alpha: 0.20),
            c.villageWater.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromLTWH(0, 92 * s, w, 70 * s)),
    );

    final ink = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = c.villageInk.withValues(alpha: 0.34);

    Path p(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx * s, pts.first.dy * s);
      for (final o in pts.skip(1)) {
        path.lineTo(o.dx * s, o.dy * s);
      }
      return path;
    }

    // horizon
    canvas.drawPath(p([const Offset(128, 92), const Offset(390, 92)]), ink);

    // two palms: a curved trunk and fronds fanning from its top
    void palm(double baseX, double baseY, double topX, double topY, bool flip) {
      final trunk = Path()
        ..moveTo(baseX * s, baseY * s)
        ..quadraticBezierTo(
            (baseX - 2) * s, (baseY + topY) / 2 * s, topX * s, topY * s);
      canvas.drawPath(trunk, ink);
      for (var i = 0; i < 4; i++) {
        final a = (flip ? 1 : -1) * (0.5 + i * 0.55) + math.pi;
        final end = Offset(
          (topX + math.cos(a) * 22) * s,
          (topY + math.sin(a) * 13).abs() * s,
        );
        final ctrl = Offset(
          (topX + math.cos(a) * 11) * s,
          (topY - 7) * s,
        );
        canvas.drawPath(
          Path()
            ..moveTo(topX * s, topY * s)
            ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy),
          ink,
        );
      }
    }

    palm(228, 92, 222, 52, false);
    palm(346, 92, 353, 59, true);

    // hut: roof, walls, a door
    canvas.drawPath(
      p([const Offset(270, 86), const Offset(293, 63), const Offset(316, 86)]),
      ink,
    );
    canvas.drawPath(p([const Offset(276, 86), const Offset(276, 92)]), ink);
    canvas.drawPath(p([const Offset(310, 86), const Offset(310, 92)]), ink);
    canvas.drawPath(p([const Offset(276, 92), const Offset(310, 92)]), ink);
    canvas.drawPath(
      p([
        const Offset(289, 92),
        const Offset(289, 86),
        const Offset(296, 86),
        const Offset(296, 92),
      ]),
      ink,
    );

    // a small boat on the water
    canvas.drawPath(
      Path()
        ..moveTo(96 * s, 122 * s)
        ..quadraticBezierTo(112 * s, 130 * s, 128 * s, 122 * s),
      ink,
    );
    canvas.drawPath(p([const Offset(112, 122), const Offset(112, 106)]), ink);
    canvas.drawPath(
      p([
        const Offset(112, 109),
        const Offset(124, 119),
        const Offset(112, 119),
      ]),
      ink,
    );

    // two birds
    for (final b in const [Offset(168, 30), Offset(182, 22)]) {
      canvas.drawPath(
        Path()
          ..moveTo(b.dx * s, b.dy * s)
          ..quadraticBezierTo(
              (b.dx + 2.5) * s, (b.dy - 4) * s, (b.dx + 5) * s, b.dy * s),
        ink,
      );
    }

    // ripples
    final water = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * s
      ..strokeCap = StrokeCap.round
      ..color = c.villageWater.withValues(alpha: 0.26);
    for (final r in const [
      [44.0, 140.0, 26.0],
      [228.0, 132.0, 32.0],
      [312.0, 150.0, 32.0],
      [158.0, 160.0, 22.0],
    ]) {
      canvas.drawLine(
        Offset(r[0] * s, r[1] * s),
        Offset((r[0] + r[2]) * s, r[1] * s),
        water,
      );
    }
  }

  @override
  bool shouldRepaint(_VillagePainter old) => old.c != c;
}
