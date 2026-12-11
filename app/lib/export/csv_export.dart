import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';

String _escape(String? value) {
  final v = value ?? '';
  if (v.contains(',') || v.contains('"') || v.contains('\n')) {
    return '"${v.replaceAll('"', '""')}"';
  }
  return v;
}

/// Builds a CSV and hands it to the system share sheet — which is how
/// WhatsApp, Drive and email all receive a file without this app ever
/// holding an account or touching the network itself.
///
/// The bytes are shared directly rather than written to a temporary file:
/// there is no file system in a browser, and this way one code path serves
/// the phone and the web.
Future<void> exportCsv(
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

  final rows = StringBuffer()
    ..writeln('Date,Kind,Category,Account,Note,Amount');
  for (final e in entries) {
    rows.writeln([
      e.txn.occurredOn,
      kindToDb(e.txn.kind),
      _escape(e.category.nameEn),
      _escape(e.accountName),
      _escape(e.txn.note),
      (e.txn.amount.minor / 100).toStringAsFixed(2),
    ].join(','));
  }

  final name = 'daily-hisab-${ymd(from)}-to-${ymd(to)}.csv';
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(rows.toString()),
          mimeType: 'text/csv',
          name: name,
        ),
      ],
      // XFile's own name is ignored on most platforms; this is what the
      // share sheet actually shows and saves.
      fileNameOverrides: [name],
      subject: name,
    ),
  );
}
