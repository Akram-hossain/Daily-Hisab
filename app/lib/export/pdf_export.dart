import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import 'file_out.dart';
import 'statement_sheet.dart';

/// A statement: one page, laid out to be read by a person rather than by
/// a spreadsheet — to print, to keep, or to send to someone who asked
/// where the month went.
///
/// The page itself is painted by [paintStatement]; this wraps it as a
/// PDF. See that function for why the report is a picture.
///
/// This builds bytes and nothing else: no file system, no share sheet, no
/// BuildContext. That is what lets a test run the whole thing and catch a
/// broken page before anyone taps the button.
Future<Uint8List> buildStatementPdf({
  required L l,
  required List<TxnView> entries,
  required DateTime from,
  required DateTime to,
  DateTime? madeOn,
}) async {
  final sheet = await paintStatement(
    l: l,
    entries: entries,
    from: from,
    to: to,
    madeOn: madeOn,
  );

  final doc = pw.Document(title: l.t('statement'));
  doc.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.a4,
      margin: pw.EdgeInsets.zero,
      build: (context) => pw.Image(
        pw.MemoryImage(sheet),
        fit: pw.BoxFit.fill,
      ),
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
  );

  await saveFile(
    bytes: bytes,
    name: 'daily-hisab-${ymd(from)}-to-${ymd(to)}.pdf',
    mimeType: 'application/pdf',
  );
}

