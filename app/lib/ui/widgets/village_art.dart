import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../theme/palette.dart';

/// The empty state's drawing. It used to be two Material glyphs stacked
/// over a circle — a house icon and a boat icon — which read as icons
/// borrowed for a job they were not drawn for.
///
/// This is one picture instead: a river at dusk with a boat on it, a house
/// and a palm on the bank, drawn in the same thin line-work as the
/// background so the empty screen looks made rather than assembled.
class VillageArt extends StatelessWidget {
  const VillageArt({super.key, this.size = const Size(230, 158)});

  final Size size;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: size.width,
      height: size.height,
      child: CustomPaint(
        painter: _VillagePainter(
          sky: c.tintAmber,
          panel: c.panel,
          water: c.tintBlue,
          ink: c.inkAmber,
          inkWater: c.inkBlue,
          moon: c.villageSun,
          hair: c.hair,
        ),
      ),
    );
  }
}

class _VillagePainter extends CustomPainter {
  _VillagePainter({
    required this.sky,
    required this.panel,
    required this.water,
    required this.ink,
    required this.inkWater,
    required this.moon,
    required this.hair,
  });

  final Color sky;
  final Color panel;
  final Color water;
  final Color ink;
  final Color inkWater;
  final Color moon;
  final Color hair;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Everything is drawn inside one soft disc, so the picture has an edge
    // of its own instead of bleeding into the page.
    final centre = Offset(w / 2, h * 0.47);
    final radius = math.min(w, h * 1.12) / 2;
    final disc = Rect.fromCircle(center: centre, radius: radius);

    canvas.save();
    canvas.clipPath(Path()..addOval(disc));

    canvas.drawRect(
      disc,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [sky, Color.lerp(sky, panel, 0.75)!, panel],
          stops: const [0, 0.55, 1],
        ).createShader(disc),
    );

    final waterline = centre.dy + radius * 0.3;

    // The moon, with the haze around it that a warm evening gives it.
    final moonAt = Offset(centre.dx + radius * 0.46, centre.dy - radius * 0.52);
    canvas.drawCircle(
      moonAt,
      radius * 0.3,
      Paint()
        ..shader = RadialGradient(
          colors: [moon.withValues(alpha: 0.33), moon.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: moonAt, radius: radius * 0.3)),
    );
    canvas.drawCircle(
      moonAt,
      radius * 0.125,
      Paint()..color = moon.withValues(alpha: 0.75),
    );

    // Water: a flat band, then the long reflection under the moon.
    canvas.drawRect(
      Rect.fromLTRB(disc.left, waterline, disc.right, disc.bottom),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(water, Colors.white, 0.2)!,
            water.withValues(alpha: 0.72),
          ],
        ).createShader(
            Rect.fromLTRB(disc.left, waterline, disc.right, disc.bottom)),
    );
    for (var i = 0; i < 3; i++) {
      final y = waterline + radius * (0.12 + i * 0.17);
      final half = radius * (0.1 - i * 0.022);
      canvas.drawLine(
        Offset(moonAt.dx - half, y),
        Offset(moonAt.dx + half, y),
        Paint()
          ..color = moon.withValues(alpha: 0.4 - i * 0.1)
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
    }

    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = ink.withValues(alpha: 0.9);

    // The far bank, so the house and the palm have ground to stand on.
    canvas.drawLine(
      Offset(disc.left, waterline),
      Offset(disc.right, waterline),
      Paint()
        ..color = ink.withValues(alpha: 0.4)
        ..strokeWidth = 1.2,
    );

    _house(canvas, Offset(centre.dx - radius * 0.26, waterline), radius, line);
    _palm(canvas, Offset(centre.dx + radius * 0.4, waterline), radius, line);
    _boat(
      canvas,
      Offset(centre.dx - radius * 0.1, waterline + radius * 0.44),
      radius,
      line..color = inkWater.withValues(alpha: 0.95),
    );

    canvas.restore();

    // A hairline around the disc, the way the panels are edged.
    canvas.drawCircle(
      centre,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = hair,
    );

    _birds(canvas, Offset(centre.dx - radius * 0.62, centre.dy - radius * 0.72),
        radius, ink);
  }

  /// A gable house: body, roof, door, one lit window.
  void _house(Canvas canvas, Offset base, double r, Paint line) {
    final w = r * 0.42;
    final bodyH = r * 0.3;
    final roofH = r * 0.22;
    final left = base.dx - w / 2;
    final right = base.dx + w / 2;
    final top = base.dy - bodyH;

    canvas.drawPath(
      Path()
        ..moveTo(left, base.dy)
        ..lineTo(left, top)
        ..lineTo(right, top)
        ..lineTo(right, base.dy),
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(left - r * 0.055, top)
        ..lineTo(base.dx, top - roofH)
        ..lineTo(right + r * 0.055, top)
        ..close(),
      line,
    );

    final doorW = w * 0.3;
    canvas.drawPath(
      Path()
        ..moveTo(base.dx - doorW / 2, base.dy)
        ..lineTo(base.dx - doorW / 2, base.dy - bodyH * 0.58)
        ..arcToPoint(
          Offset(base.dx + doorW / 2, base.dy - bodyH * 0.58),
          radius: Radius.circular(doorW / 2),
        )
        ..lineTo(base.dx + doorW / 2, base.dy),
      line,
    );
    canvas.drawCircle(
      Offset(base.dx - w * 0.3, top - roofH * 0.34),
      r * 0.026,
      Paint()..color = line.color.withValues(alpha: 0.7),
    );
  }

  /// A palm: a trunk that leans, and fronds that fall away from the crown.
  void _palm(Canvas canvas, Offset base, double r, Paint line) {
    final crown = Offset(base.dx + r * 0.1, base.dy - r * 0.56);
    canvas.drawPath(
      Path()
        ..moveTo(base.dx, base.dy)
        ..quadraticBezierTo(
          base.dx - r * 0.03,
          base.dy - r * 0.3,
          crown.dx,
          crown.dy,
        ),
      line,
    );

    const sweeps = [
      [-1.0, -0.26, -1.42, 0.1],
      [-0.72, -0.5, -1.06, -0.34],
      [0.74, -0.46, 1.08, -0.28],
      [1.0, -0.2, 1.4, 0.14],
      [0.06, -0.62, 0.12, -0.44],
    ];
    for (final s in sweeps) {
      canvas.drawPath(
        Path()
          ..moveTo(crown.dx, crown.dy)
          ..quadraticBezierTo(
            crown.dx + r * 0.2 * s[0],
            crown.dy + r * 0.2 * s[1],
            crown.dx + r * 0.21 * s[2],
            crown.dy + r * 0.21 * s[3],
          ),
        line,
      );
    }
  }

  /// A country boat: a long curved hull and one triangular sail.
  void _boat(Canvas canvas, Offset centre, double r, Paint line) {
    final half = r * 0.26;
    canvas.drawPath(
      Path()
        ..moveTo(centre.dx - half, centre.dy)
        ..quadraticBezierTo(
          centre.dx,
          centre.dy + r * 0.17,
          centre.dx + half,
          centre.dy,
        ),
      line,
    );

    final mastTop = Offset(centre.dx - r * 0.03, centre.dy - r * 0.33);
    canvas.drawLine(
      Offset(mastTop.dx, centre.dy),
      mastTop,
      line,
    );
    canvas.drawPath(
      Path()
        ..moveTo(mastTop.dx + r * 0.012, mastTop.dy)
        ..lineTo(mastTop.dx + r * 0.2, centre.dy - r * 0.02)
        ..lineTo(mastTop.dx + r * 0.012, centre.dy - r * 0.02)
        ..close(),
      line,
    );
  }

  void _birds(Canvas canvas, Offset at, double r, Color colour) {
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3
      ..strokeCap = StrokeCap.round
      ..color = colour.withValues(alpha: 0.5);
    for (final o in const [Offset(0, 0), Offset(16, -9), Offset(31, 1)]) {
      final c = at + o;
      final s = r * 0.05;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - s, c.dy)
          ..quadraticBezierTo(c.dx - s / 2, c.dy - s * 0.7, c.dx, c.dy)
          ..quadraticBezierTo(c.dx + s / 2, c.dy - s * 0.7, c.dx + s, c.dy),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(_VillagePainter old) =>
      old.sky != sky || old.water != water || old.ink != ink;
}
