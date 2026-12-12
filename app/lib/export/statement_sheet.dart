import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../l10n/strings.dart';
import '../ui/widgets/money.dart';

/// The report, painted a page at a time.
///
/// It is drawn with Flutter's own canvas rather than laid out as PDF text,
/// and the reason is Bengali. A PDF draws glyphs in the order the string
/// stores them; Bengali needs them reordered — the ি in হিসাব is stored
/// after হ and belongs to its left — and the pdf package shapes Arabic
/// but not Indic, so every other word came out scrambled (হসিাব). Flutter
/// shapes the text properly, so the page is painted here and the PDF
/// carries the picture.
///
/// The cost is that the text is a picture: it cannot be selected or
/// searched. For a one-page report in the user's own language, a page
/// that reads correctly is worth more than one that can be copied.
Future<Uint8List> paintStatement({
  required L l,
  required List<TxnView> entries,
  required DateTime from,
  required DateTime to,
  DateTime? madeOn,
  double scale = 2.4,
}) async {
  const w = 595.28;
  const h = 841.89;

  final recorder = ui.PictureRecorder();
  // The cull rect is in device pixels, which is what the image is
  // measured in — not the points everything below is drawn in. Given
  // the page's size in points, Skia quietly dropped most of the page.
  final canvas = Canvas(
    recorder,
    Rect.fromLTWH(0, 0, w * scale, h * scale),
  );
  canvas.scale(scale);
  canvas.drawRect(const Rect.fromLTWH(0, 0, w, h), Paint()..color = _paper);

  _draw(canvas, l, entries, from, to, madeOn ?? DateTime.now());

  final picture = recorder.endRecording();
  final image = await picture.toImage((w * scale).round(), (h * scale).round());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return data!.buffer.asUint8List();
}

const _paper = Color(0xFFFFFFFF);
const _ink = Color(0xFF17181C);
const _faint = Color(0xFF83868E);
const _rule = Color(0xFFE6E8ED);
const _track = Color(0xFFEFF1F4);
const _night = Color(0xFF101215);
const _sand = Color(0xFFD9BE7E);
const _jade = Color(0xFF2EA37B);
const _coral = Color(0xFFD4674F);

/// The colours slices are drawn in, in order — the app's accents, spaced
/// far enough apart to stay apart when the page is printed in grey.
const _wheel = <Color>[
  Color(0xFFD9BE7E),
  Color(0xFF2EA37B),
  Color(0xFF5B86D6),
  Color(0xFFA77BC4),
  Color(0xFFD4674F),
  Color(0xFF4FB8C4),
  Color(0xFFC9A227),
  Color(0xFF8A8F99),
];

const _margin = 44.0;
const _right = 595.28 - _margin;

TextPainter _tp(
  String text, {
  double size = 10,
  Color colour = _ink,
  double weight = 500,
  double max = double.infinity,
}) =>
    TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          // Named on every style: letting the engine fall back per glyph
          // is what splits a conjunct across two fonts.
          fontFamily: 'NotoSansBengali',
          fontVariations: [FontVariation('wght', weight)],
          fontSize: size,
          color: colour,
          height: 1.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: max);

/// Draws at [x]; returns the line's height.
double _at(Canvas c, TextPainter tp, double x, double y) {
  tp.paint(c, Offset(x, y));
  return tp.height;
}

/// Draws so the line ends at [edge].
void _endingAt(Canvas c, TextPainter tp, double edge, double y) =>
    tp.paint(c, Offset(edge - tp.width, y));

void _rounded(Canvas c, Rect r, double radius, Color colour) => c.drawRRect(
      RRect.fromRectAndRadius(r, Radius.circular(radius)),
      Paint()..color = colour,
    );

void _draw(Canvas c, L l, List<TxnView> entries, DateTime from, DateTime to,
    DateTime madeOn) {
  var income = 0;
  var expense = 0;
  for (final e in entries) {
    if (e.txn.kind == TxnKind.income) {
      income += e.txn.amount.minor;
    } else {
      expense += e.txn.amount.minor;
    }
  }
  final out = _summarise(entries, TxnKind.expense, l);
  final inn = _summarise(entries, TxnKind.income, l);
  final period = '${l.shortDate(from)} – ${l.shortDate(to)}';

  // The masthead: the hero card off the app's home screen, which is where
  // these three numbers are already read.
  const head = Rect.fromLTRB(_margin, _margin, _right, 282);
  _rounded(c, head, 18, _night);

  _at(c, _tp(l.t('app'), size: 15, colour: const Color(0xFFF2F3F5), weight: 600),
      head.left + 26, head.top + 24);
  _at(c, _tp(l.t('statement'), size: 8, colour: _sand), head.left + 26,
      head.top + 47);

  final pill = _tp(period, size: 8, colour: const Color(0xFFCFD2D8));
  final pillBox = Rect.fromLTWH(
      head.right - 26 - pill.width - 22, head.top + 22, pill.width + 22, 24);
  _rounded(c, pillBox, 12, const Color(0xFF1B1E23));
  _at(c, pill, pillBox.left + 11, pillBox.top + 7);

  final kept = income - expense;
  _at(
    c,
    _tp(formatMoney(l, Money(kept), sign: true),
        size: 31, colour: kept < 0 ? _coral : _sand, weight: 600),
    head.left + 26,
    head.top + 86,
  );
  _at(c, _tp(l.t('kept'), size: 8, colour: const Color(0xFF8C9099)),
      head.left + 26, head.top + 126);

  c.drawRect(
    Rect.fromLTRB(head.left + 26, head.top + 152, head.right - 26,
        head.top + 152.6),
    Paint()..color = const Color(0xFF2A2E35),
  );

  final cols = [
    (l.t('moneyIn'), formatMoney(l, Money(income)), _jade),
    (l.t('moneyOut'), formatMoney(l, Money(expense)), _sand),
    (l.t('entriesWord'), l.digits('${entries.length}'),
        const Color(0xFFF2F3F5)),
  ];
  final span = (head.width - 52) / 3;
  for (var i = 0; i < cols.length; i++) {
    final x = head.left + 26 + span * i;
    _at(c, _tp(cols[i].$1, size: 7.5, colour: const Color(0xFF7C8089)), x,
        head.top + 170);
    _at(c, _tp(cols[i].$2, size: 13, colour: cols[i].$3, weight: 600), x,
        head.top + 185);
  }

  var y = head.bottom + 30.0;

  if (out.isNotEmpty) {
    y = _heading(c, l.t('byCategoryHeading'), y);
    _ring(c, l, out, expense);
    y = _slices(c, l, out, expense, 196, y, null);
    y += 26;
  }

  if (inn.isNotEmpty) {
    y = _heading(c, l.t('moneyIn'), y);
    y = _slices(c, l, inn, income, _margin, y, _jade);
    y += 26;
  }

  if (out.isEmpty && inn.isEmpty) {
    final none = _tp(l.t('noEntries'), size: 11, colour: _faint);
    _at(c, none, (595.28 - none.width) / 2, y + 60);
  }

  _at(c, _tp('${l.t('madeOn')} ${l.shortDate(madeOn)}', size: 7.5,
      colour: _faint), _margin, y);

  // The footer rule sits on the page, not under the content, so a short
  // month and a full one close the same way.
  c.drawRect(const Rect.fromLTRB(_margin, 784, _right, 784.5),
      Paint()..color = _rule);
  _at(c, _tp(l.t('keptOnDevice'), size: 7.5, colour: _faint), _margin, 794);
  _endingAt(c, _tp(l.digits('১ / ১'), size: 7.5, colour: _faint), _right, 794);
}

double _heading(Canvas c, String text, double y) {
  c.drawRect(Rect.fromLTWH(_margin, y + 1, 3, 13), Paint()..color = _sand);
  _at(c, _tp(text, size: 11.5, colour: _ink, weight: 600), _margin + 9, y);
  return y + 28;
}

/// The donut. Flutter has a real arc, so each slice is one call.
void _ring(Canvas c, L l, List<_Line> rows, int total) {
  const size = 132.0;
  const thickness = 17.0;
  final box =
      const Rect.fromLTWH(_margin, 340, size, size).deflate(thickness / 2 + 1);

  final pen = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = thickness
    ..color = _track;
  c.drawArc(box, 0, math.pi * 2, false, pen);

  if (total > 0) {
    var start = -math.pi / 2;
    for (var i = 0; i < rows.length && i < _wheel.length; i++) {
      final sweep = rows[i].minor / total * math.pi * 2;
      if (sweep <= 0) continue;
      c.drawArc(box, start, sweep, false,
          pen..color = _wheel[i % _wheel.length]);
      start += sweep;
    }
  }

  final centre = box.center;
  final amount = _tp(formatMoney(l, Money(total)), size: 12, weight: 600);
  final caption = _tp(l.t('moneyOut'), size: 7.5, colour: _faint);
  _at(c, amount, centre.dx - amount.width / 2, centre.dy - 11);
  _at(c, caption, centre.dx - caption.width / 2, centre.dy + 3);
}

/// The slices as a list: a colour chip, the name, a share bar, the amount.
double _slices(Canvas c, L l, List<_Line> rows, int total, double left,
    double y, Color? tone) {
  final top = rows.isEmpty || rows.first.minor == 0 ? 1 : rows.first.minor;

  for (var i = 0; i < rows.length; i++) {
    if (i > 0) {
      c.drawRect(Rect.fromLTRB(left, y - 7, _right, y - 6.5),
          Paint()..color = _rule);
    }
    final colour = tone ?? _wheel[i % _wheel.length];
    c.drawCircle(Offset(left + 3.5, y + 6), 3.5, Paint()..color = colour);

    final amount = _tp(formatMoney(l, Money(rows[i].minor)),
        size: 9.5, weight: 600);
    final share = _tp(
      total <= 0 ? '—' : l.digits('${(rows[i].minor * 100 / total).round()}%'),
      size: 7.5,
      colour: _faint,
    );
    final count = _tp(l.digits('${rows[i].count}'), size: 7.5, colour: _faint);

    _endingAt(c, amount, _right, y + 1);
    _endingAt(c, share, _right - amount.width - 14, y + 2);
    _endingAt(c, count, _right - amount.width - share.width - 28, y + 2);

    _at(
      c,
      _tp(rows[i].name,
          size: 9.5,
          max: _right - left - 22 - amount.width - share.width - count.width -
              42),
      left + 13,
      y + 1,
    );

    // Measured against the biggest line, not the total, so a month
    // carried by one category still shows the shape of what is under it.
    final barY = y + 18;
    final fill = (rows[i].minor / top).clamp(0.02, 1.0);
    _rounded(c, Rect.fromLTWH(left, barY, _right - left, 2.5), 1.25, _track);
    _rounded(c, Rect.fromLTWH(left, barY, (_right - left) * fill, 2.5), 1.25,
        colour);
    y += 31;
  }

  c.drawRect(Rect.fromLTRB(left, y - 5, _right, y - 4.3),
      Paint()..color = _rule);
  _at(c, _tp(l.t('colTotal'), size: 8.5, colour: _faint), left, y + 3);
  _endingAt(
      c, _tp(formatMoney(l, Money(total)), size: 11, weight: 600), _right,
      y + 1);
  return y + 20;
}

/// One line of the breakdown: a category, how many entries it had, and
/// what they came to.
typedef _Line = ({String name, int count, int minor});

/// Totals [entries] of one kind by category, biggest first — which is the
/// order "where did it go" is actually asked in. Past the eighth the tail
/// is gathered into one line, so the ring keeps its colours and the page
/// keeps its shape.
List<_Line> _summarise(List<TxnView> entries, TxnKind kind, L l) {
  final byName = <String, (int, int)>{};
  for (final e in entries) {
    if (e.txn.kind != kind) continue;
    final name = l.isBn ? e.category.nameBn : e.category.nameEn;
    final (count, minor) = byName[name] ?? (0, 0);
    byName[name] = (count + 1, minor + e.txn.amount.minor);
  }

  final lines = [
    for (final entry in byName.entries)
      (name: entry.key, count: entry.value.$1, minor: entry.value.$2),
  ]..sort((a, b) => b.minor.compareTo(a.minor));

  if (lines.length <= 8) return lines;
  final rest = lines.sublist(7);
  return [
    ...lines.take(7),
    (
      name: l.t('otherCategories'),
      count: rest.fold(0, (n, r) => n + r.count),
      minor: rest.fold(0, (n, r) => n + r.minor),
    ),
  ];
}
