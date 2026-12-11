import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../ui/widgets/money.dart';
import 'file_out.dart';

/// A statement: the same entries as the CSV, but laid out to be read by a
/// person rather than by a spreadsheet — to print, to keep, or to send to
/// someone who asked where the month went.
///
/// This builds bytes and nothing else: no file system, no share sheet, no
/// BuildContext. That is what lets a test run the whole layout, fonts and
/// all, and catch a broken page before anyone taps the button.
Future<Uint8List> buildStatementPdf({
  required L l,
  required List<TxnView> entries,
  required DateTime from,
  required DateTime to,
  required ByteData fontData,
  DateTime? madeOn,
}) async {
  // One font for both languages. Noto Sans Bengali carries Latin letters
  // and the taka sign as well, so a mixed line — a Bangla category next to
  // an English note — comes out in one typeface instead of two.
  final font = pw.Font.ttf(fontData);
  final theme = pw.ThemeData.withFont(base: font, bold: font);

  var income = 0;
  var expense = 0;
  for (final e in entries) {
    if (e.txn.kind == TxnKind.income) {
      income += e.txn.amount.minor;
    } else {
      expense += e.txn.amount.minor;
    }
  }

  const ink = PdfColor.fromInt(0xFF17181C);
  const faint = PdfColor.fromInt(0xFF6E7179);
  const rule = PdfColor.fromInt(0xFFE2E4E9);

  pw.Widget cell(String text, {bool right = false, bool dim = false}) =>
      pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 5, horizontal: 4),
        child: pw.Text(
          text,
          textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
          style: pw.TextStyle(fontSize: 9, color: dim ? faint : ink),
        ),
      );

  pw.Widget figure(String label, String value) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(label.toUpperCase(),
              style: const pw.TextStyle(fontSize: 7, color: faint, letterSpacing: 1)),
          pw.SizedBox(height: 3),
          pw.Text(value, style: const pw.TextStyle(fontSize: 14, color: ink)),
        ],
      );

  final doc = pw.Document(theme: theme, title: l.t('statement'));
  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(36, 40, 36, 40),
      header: (context) => context.pageNumber == 1
          ? pw.SizedBox()
          : pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 12),
              child: pw.Text(l.t('app'),
                  style: const pw.TextStyle(fontSize: 9, color: faint)),
            ),
      footer: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 12),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(l.t('keptOnDevice'),
                style: const pw.TextStyle(fontSize: 7, color: faint)),
            pw.Text(
              l.digits('${context.pageNumber} / ${context.pagesCount}'),
              style: const pw.TextStyle(fontSize: 7, color: faint),
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.Text(l.t('app'),
            style: const pw.TextStyle(fontSize: 20, color: ink)),
        pw.SizedBox(height: 2),
        pw.Text(
          '${l.t('statement')} · ${l.shortDate(from)} – ${l.shortDate(to)}',
          style: const pw.TextStyle(fontSize: 10, color: faint),
        ),
        pw.SizedBox(height: 18),
        pw.Row(
          children: [
            pw.Expanded(
                child: figure(l.t('moneyIn'),
                    formatMoney(l, Money(income), sign: true))),
            pw.Expanded(
                child: figure(l.t('moneyOut'),
                    formatMoney(l, Money(-expense), sign: true))),
            pw.Expanded(
                child: figure(l.t('kept'),
                    formatMoney(l, Money(income - expense), sign: true))),
          ],
        ),
        pw.SizedBox(height: 18),
        pw.Divider(color: rule, height: 1),
        pw.SizedBox(height: 10),
        pw.Text(l.t('byCategoryHeading'),
            style: const pw.TextStyle(fontSize: 10, color: ink)),
        pw.SizedBox(height: 6),
        // A report, not a ledger. The entry-by-entry table that used to
        // sit here is what the CSV is for; printed, it ran to pages
        // nobody read. What a month is actually asked of it is: where did
        // it go, and how much of the total was that.
        _breakdown(
          l: l,
          heading: l.t('moneyOut'),
          rows: _summarise(entries, TxnKind.expense, l),
          total: expense,
          cell: cell,
          rule: rule,
        ),
        pw.SizedBox(height: 14),
        _breakdown(
          l: l,
          heading: l.t('moneyIn'),
          rows: _summarise(entries, TxnKind.income, l),
          total: income,
          cell: cell,
          rule: rule,
        ),
        pw.SizedBox(height: 14),
        pw.Text(
          '${l.t('madeOn')} ${l.shortDate(madeOn ?? DateTime.now())}',
          style: const pw.TextStyle(fontSize: 8, color: faint),
        ),
      ],
    ),
  );
  return doc.save();
}

/// Builds the statement and hands it to the system share sheet, the same
/// road the CSV and the backup take.
Future<void> exportPdf(
  BuildContext context, {
  required DateTime from,
  required DateTime to,
}) async {
  final l = context.l;
  final messenger = ScaffoldMessenger.of(context);
  final entries = await Repo.instance.entries(from: from, to: to, limit: 100000);

  if (entries.isEmpty) {
    messenger.showSnackBar(SnackBar(content: Text(l.t('nothingToExport'))));
    return;
  }

  final bytes = await buildStatementPdf(
    l: l,
    entries: entries,
    from: from,
    to: to,
    fontData: await rootBundle.load('fonts/NotoSansBengali.ttf'),
  );

  await saveFile(
    bytes: bytes,
    name: 'daily-hisab-${ymd(from)}-to-${ymd(to)}.pdf',
    mimeType: 'application/pdf',
  );
}

/// One line of the breakdown: a category, how many entries it had, and
/// what they came to.
typedef _Line = ({String name, int count, int minor});

/// Totals [entries] of one kind by category, biggest first — which is the
/// order the question "where did it go" is actually asked in.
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
  return lines;
}

pw.Widget _breakdown({
  required L l,
  required String heading,
  required List<_Line> rows,
  required int total,
  required pw.Widget Function(String, {bool right, bool dim}) cell,
  required PdfColor rule,
}) {
  if (rows.isEmpty) return pw.SizedBox();
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(heading,
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600)),
      pw.SizedBox(height: 4),
      pw.Table(
        border: pw.TableBorder(
          horizontalInside: pw.BorderSide(color: rule, width: 0.5),
          bottom: pw.BorderSide(color: rule, width: 0.5),
        ),
        columnWidths: const {
          0: pw.FlexColumnWidth(4),
          1: pw.FlexColumnWidth(1.4),
          2: pw.FlexColumnWidth(1.6),
          3: pw.FlexColumnWidth(2.2),
        },
        children: [
          pw.TableRow(
            decoration: const pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF4F5F8),
            ),
            children: [
              cell(l.t('colCategory'), dim: true),
              cell(l.t('colCount'), right: true, dim: true),
              cell(l.t('colShare'), right: true, dim: true),
              cell(l.t('colAmount'), right: true, dim: true),
            ],
          ),
          for (final row in rows)
            pw.TableRow(
              children: [
                cell(row.name),
                cell(l.digits('${row.count}'), right: true),
                cell(
                  total == 0
                      ? '—'
                      : l.digits('${(row.minor * 100 / total).round()}%'),
                  right: true,
                  dim: true,
                ),
                cell(formatMoney(l, Money(row.minor)), right: true),
              ],
            ),
          pw.TableRow(
            children: [
              cell(l.t('colTotal')),
              cell(''),
              cell(''),
              cell(formatMoney(l, Money(total)), right: true),
            ],
          ),
        ],
      ),
    ],
  );
}
