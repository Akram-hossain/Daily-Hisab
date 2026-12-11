import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:daily_hisab/export/backup.dart';
import 'package:daily_hisab/security/lock.dart';
import 'package:flutter_test/flutter_test.dart';

/// Builds the same envelope shareBackup writes, so the test exercises the
/// real reading path against the real format.
Future<String> seal(String plain, String passcode) async {
  const salt = [9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 1, 2, 3, 4, 5, 6];
  const nonce = [1, 1, 2, 3, 5, 8, 13, 21, 34, 55, 89, 144];
  final key = await Lock.keyFor(passcode, salt);
  final box = await AesGcm.with256bits()
      .encrypt(utf8.encode(plain), secretKey: key, nonce: nonce);
  return jsonEncode({
    'app': 'daily_hisab',
    'encrypted': true,
    'kdf': 'pbkdf2-sha256',
    'cipher': 'aes-gcm-256',
    'salt': base64Encode(salt),
    'nonce': base64Encode(box.nonce),
    'mac': base64Encode(box.mac.bytes),
    'payload': base64Encode(box.cipherText),
  });
}

void main() {
  const secret = '{"manifest":{"app":"daily_hisab"},"data":{}}';

  test('a locked file refuses to parse and hands back its envelope', () async {
    final sealed = await seal(secret, '4821');
    expect(sealed, isNot(contains('daily_hisab"},"data')));

    try {
      parseBackup(sealed);
      fail('a locked file should not parse as a plain backup');
    } on BackupLocked catch (locked) {
      expect(locked.envelope['cipher'], 'aes-gcm-256');
    }
  });

  test('the right passcode gets the contents back exactly', () async {
    final sealed = await seal(secret, '4821');
    final envelope = jsonDecode(sealed) as Map<String, Object?>;
    expect(await openEncryptedBackup(envelope, '4821'), secret);
  });

  test('the wrong passcode is refused, not given rubbish', () async {
    final sealed = await seal(secret, '4821');
    final envelope = jsonDecode(sealed) as Map<String, Object?>;
    expect(
      () => openEncryptedBackup(envelope, '4822'),
      throwsA(isA<BackupPasscodeWrong>()),
    );
  });

  test('a file altered in transit is refused', () async {
    final sealed = await seal(secret, '4821');
    final envelope = jsonDecode(sealed) as Map<String, Object?>;
    final bytes = base64Decode(envelope['payload']! as String);
    bytes[0] ^= 0xFF;
    envelope['payload'] = base64Encode(bytes);

    expect(
      () => openEncryptedBackup(envelope, '4821'),
      throwsA(isA<BackupPasscodeWrong>()),
    );
  });

  test('a plain backup still parses, so old files keep working', () {
    final (summary, data) = parseBackup(jsonEncode({
      'manifest': {
        'app': 'daily_hisab',
        'schema_version': 1,
        'created_at': '2026-01-01',
      },
      'data': {
        'transactions': [
          {'id': 1}
        ]
      },
    }));
    expect(summary.entries, 1);
    expect(data['transactions'], hasLength(1));
  });
}
