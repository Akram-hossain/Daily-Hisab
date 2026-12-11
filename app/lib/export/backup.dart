import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

import '../data/db.dart';
import '../app_state.dart';
import '../data/repo.dart';
import '../security/lock.dart';
import 'file_out.dart';

const _tables = [
  'categories',
  'accounts',
  'transactions',
  'budgets',
  'debts',
  'notes',
  'settings',
];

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

/// AES-GCM, with the key derived from the passcode and a salt written
/// into the file. GCM rather than plain AES because it authenticates as
/// well as hides: a file altered on its way between two phones fails to
/// open rather than restoring something it should not.
final _cipher = AesGcm.with256bits();

/// Whether backups made now will be locked. Follows the passcode: there
/// is no separate switch, because a second switch is a second thing to
/// get wrong.
Future<bool> backupsAreEncrypted() => Lock.instance.isSet();

/// [asJson] names the file .json instead of .hisab. Same bytes either
/// way — the extension is for whoever receives it, so a file headed for a
/// spreadsheet or another program says json, and one headed for this app
/// on another phone says hisab.
Future<void> shareBackup({bool asJson = false}) async {
  final backup = await buildBackup();
  final name = asJson
      ? backup.name.replaceAll('.hisab', '.json')
      : backup.name;
  final plain = utf8.encode(backup.json);

  final salt = _randomBytes(16);
  final key = await Lock.instance.backupKey(salt);
  if (key == null) {
    // No passcode, or the app is locked: the file goes out as the plain
    // JSON it has always been, which still restores anywhere.
    await saveFile(
      bytes: plain,
      name: name,
      mimeType: 'application/json',
    );
    return;
  }

  final box = await _cipher.encrypt(
    plain,
    secretKey: key,
    nonce: _randomBytes(12),
  );

  // The envelope is readable JSON on purpose. Anyone opening the file
  // can see what it is and which app made it; only the payload is
  // unreadable without the passcode.
  final envelope = {
    'app': 'daily_hisab',
    'encrypted': true,
    'kdf': 'pbkdf2-sha256',
    'cipher': 'aes-gcm-256',
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'mac': base64Encode(box.mac.bytes),
    'payload': base64Encode(box.cipherText),
    'created_at': DateTime.now().toIso8601String(),
  };

  await saveFile(
    bytes: utf8.encode(jsonEncode(envelope)),
    name: name,
    mimeType: 'application/json',
  );
}

Uint8List _randomBytes(int n) {
  final rnd = Random.secure();
  return Uint8List.fromList(List.generate(n, (_) => rnd.nextInt(256)));
}

/// Thrown when a file is a locked backup: the caller asks for the
/// passcode and calls [openEncryptedBackup].
class BackupLocked implements Exception {
  const BackupLocked(this.envelope);

  final Map<String, Object?> envelope;
}

/// Thrown when the passcode given for a locked backup does not open it.
class BackupPasscodeWrong implements Exception {
  const BackupPasscodeWrong();
}

/// Decrypts a locked backup with [passcode] and returns its JSON text.
Future<String> openEncryptedBackup(
  Map<String, Object?> envelope,
  String passcode,
) async {
  final salt = base64Decode(envelope['salt']! as String);
  final key = await Lock.keyFor(passcode, salt);
  try {
    final plain = await _cipher.decrypt(
      SecretBox(
        base64Decode(envelope['payload']! as String),
        nonce: base64Decode(envelope['nonce']! as String),
        mac: Mac(base64Decode(envelope['mac']! as String)),
      ),
      secretKey: key,
    );
    return utf8.decode(plain);
  } on SecretBoxAuthenticationError {
    // GCM cannot tell a wrong key from a tampered file, and for the
    // person holding it the answer is the same either way.
    throw const BackupPasscodeWrong();
  }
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
  return parseBackup(raw);
}

/// The validation, split out so a decrypted payload goes through exactly
/// the same checks a plain file does.
(RestoreSummary, Map<String, Object?>) parseBackup(String raw) {
  final json = jsonDecode(raw);
  if (json is! Map<String, Object?>) throw const FormatException('Not a backup');

  if (json['encrypted'] == true) throw BackupLocked(json);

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

/// Throws away the records and leaves the app set up: the categories you
/// made, the accounts, the budgets you wrote and every preference stay.
///
/// This is the one people actually want when they say "start fresh" — a
/// clean ledger, not a clean install.
Future<void> resetRecords() async {
  final db = await Db.instance.database;
  await db.transaction((txn) async {
    for (final t in const ['transactions', 'debts', 'notes']) {
      await txn.delete(t);
    }
    await txn.delete('settings', where: 'key = ?', whereArgs: ['last_backup_at']);
  });
  await Repo.instance.load();
  Repo.instance.bump();
}

/// Back to a phone that has never run the app: every row, the default
/// categories and accounts put back, the passcode gone and appearance
/// returned to how it shipped.
Future<void> deleteEverything() async {
  final db = await Db.instance.database;
  await db.transaction((txn) async {
    for (final t in _tables.reversed) {
      await txn.delete(t);
    }
  });
  await Db.seedDefaults(db);
  await Lock.instance.removePasscode();
  await AppSettings.instance.reset();
  await Repo.instance.load();
  Repo.instance.bump();
}
