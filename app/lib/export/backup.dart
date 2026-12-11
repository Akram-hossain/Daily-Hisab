import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';

import '../data/db.dart';
import '../data/repo.dart';

const _tables = ['categories', 'accounts', 'transactions', 'budgets', 'settings'];

/// A .hisab file is JSON: a manifest plus every row of every table.
/// Shipping the raw .db would tie a backup to one SQLite version; this
/// restores into any future schema the migrations can reach.
Future<({String name, String json})> buildBackup() async {
  final db = await Db.instance.database;
  final data = <String, Object?>{};
  for (final t in _tables) {
    data[t] = await db.query(t);
  }

  final payload = {
    'manifest': {
      'app': 'daily_hisab',
      'app_version': '1.0.0',
      'schema_version': schemaVersion,
      'created_at': DateTime.now().toIso8601String(),
      'counts': {for (final t in _tables) t: (data[t] as List).length},
    },
    'data': data,
  };

  final stamp = DateTime.now().toIso8601String().substring(0, 10);
  return (
    name: 'daily-hisab-$stamp.hisab',
    json: const JsonEncoder.withIndent('  ').convert(payload),
  );
}

Future<void> shareBackup() async {
  final backup = await buildBackup();
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          utf8.encode(backup.json),
          mimeType: 'application/json',
          name: backup.name,
        ),
      ],
      fileNameOverrides: [backup.name],
      subject: backup.name,
    ),
  );
}

class RestoreSummary {
  const RestoreSummary({required this.counts, required this.createdAt});

  final Map<String, int> counts;
  final String createdAt;

  int get entries => counts['transactions'] ?? 0;
}

/// Reads and validates a backup without touching the live database, so the
/// user can be shown what they are about to replace before anything moves.
Future<(RestoreSummary, Map<String, Object?>)?> readBackup() async {
  final picked = await FilePicker.pickFile();
  if (picked == null) return null;

  final raw = utf8.decode(await picked.readAsBytes());
  final json = jsonDecode(raw);
  if (json is! Map<String, Object?>) throw const FormatException('Not a backup');

  final manifest = json['manifest'];
  final data = json['data'];
  if (manifest is! Map || data is! Map || manifest['app'] != 'daily_hisab') {
    throw const FormatException('Not a Daily Hisab backup');
  }
  final version = manifest['schema_version'];
  if (version is! int || version > schemaVersion) {
    throw const FormatException('Made by a newer version of the app');
  }

  final counts = <String, int>{};
  for (final t in _tables) {
    counts[t] = (data[t] as List?)?.length ?? 0;
  }

  return (
    RestoreSummary(
      counts: counts,
      createdAt: manifest['created_at']?.toString() ?? '',
    ),
    Map<String, Object?>.from(data),
  );
}

/// Replaces everything, in one transaction: a half-restored database is
/// worse than a failed restore.
Future<void> applyRestore(Map<String, Object?> data) async {
  final db = await Db.instance.database;
  await db.transaction((txn) async {
    for (final t in _tables.reversed) {
      await txn.delete(t);
    }
    for (final t in _tables) {
      final rows = (data[t] as List?) ?? const [];
      final batch = txn.batch();
      for (final row in rows) {
        batch.insert(
          t,
          Map<String, Object?>.from(row as Map),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }
  });
  await Repo.instance.load();
  Repo.instance.bump();
}

Future<DateTime?> lastBackupAt() async {
  final value = await Repo.instance.getSetting('last_backup_at');
  if (value == null) return null;
  final ms = int.tryParse(value);
  return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
}

Future<void> markBackedUp() => Repo.instance.setSetting(
    'last_backup_at', DateTime.now().millisecondsSinceEpoch.toString());

Future<void> showRestoreDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirmLabel,
  required String cancelLabel,
  required VoidCallback onConfirm,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  if (ok == true) onConfirm();
}
