import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The passcode, and the key it derives.
///
/// Two separate things come out of one passcode, and it matters that they
/// are separate:
///
/// * a **verifier**, stored on the phone, which only says whether a typed
///   passcode was right. It is a PBKDF2 hash with its own salt, so having
///   it does not let anyone work backwards to the passcode.
/// * a **key**, never stored anywhere, derived from the passcode with a
///   different salt each time it is needed. It encrypts backups. Because
///   it is not written down, a backup file cannot be opened by someone
///   who takes the phone's storage — only by someone who knows the
///   passcode.
///
/// **What this does not do.** The database on the phone is not encrypted.
/// The lock keeps the app shut; it does not put the data beyond someone
/// who has the unlocked phone and knows where a browser keeps its
/// storage. Encrypting the live database needs SQLCipher, which the
/// WebAssembly SQLite this app runs on does not provide. Backups are the
/// part that travels — off the phone, into a cloud folder, onto another
/// device — so backups are the part that is encrypted.
class Lock {
  Lock._();

  static final Lock instance = Lock._();

  static const _kVerifier = 'lock_verifier';
  static const _kSalt = 'lock_salt';
  static const _kUnlockedAt = 'lock_unlocked_at';
  static const _kRecovery = 'lock_recovery';

  /// How long an unlock lasts. The passcode is asked for again after
  /// this, and on a device that has never been unlocked.
  static const window = Duration(days: 7);

  /// Cost of the derivation. High enough that guessing a short passcode
  /// one try at a time is slow, low enough that an honest unlock on a
  /// phone is not.
  static const _iterations = 120000;

  bool _open = false;

  /// True once the right passcode has been entered this session.
  bool get isOpen => _open;

  /// The passcode in memory for as long as the app is open, so a backup
  /// can be encrypted without asking again. Cleared on lock.
  String? _passcode;

  Future<bool> isSet() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_kVerifier) != null;
  }

  /// Whether the app should ask right now: a passcode is set, and either
  /// this session has not unlocked yet or the last unlock has aged out.
  Future<bool> shouldAsk() async {
    if (_open) return false;
    if (!await isSet()) return false;
    final p = await SharedPreferences.getInstance();
    final at = p.getInt(_kUnlockedAt);
    if (at == null) return true;
    final since = DateTime.now().millisecondsSinceEpoch - at;
    return since < 0 || since > window.inMilliseconds;
  }

  /// When the current unlock runs out, or null if there is no passcode.
  Future<DateTime?> expiresAt() async {
    if (!await isSet()) return null;
    final p = await SharedPreferences.getInstance();
    final at = p.getInt(_kUnlockedAt);
    if (at == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(at).add(window);
  }

  /// Sets or replaces the passcode. Returns the recovery code, which is
  /// shown once and never again: it is the only way back in, and it is
  /// stored the same way the passcode is — as a verifier that cannot be
  /// read backwards.
  Future<String> setPasscode(String passcode) async {
    final p = await SharedPreferences.getInstance();
    final salt = _randomBytes(16);
    final verifier = await _derive(passcode, salt);
    final recovery = _recoveryCode();
    final recoveryVerifier = await _derive(recovery, salt);

    await p.setString(_kSalt, base64Encode(salt));
    await p.setString(_kVerifier, base64Encode(verifier));
    await p.setString(_kRecovery, base64Encode(recoveryVerifier));
    await _markUnlocked(passcode);
    return recovery;
  }

  /// Checks a passcode, and on success opens the app and starts a new
  /// seven days. A recovery code is accepted here too.
  Future<bool> unlock(String attempt) async {
    final p = await SharedPreferences.getInstance();
    final saltText = p.getString(_kSalt);
    final verifier = p.getString(_kVerifier);
    if (saltText == null || verifier == null) return false;

    final salt = base64Decode(saltText);
    final got = base64Encode(await _derive(attempt, salt));
    if (_constantTimeEquals(got, verifier)) {
      await _markUnlocked(attempt);
      return true;
    }

    final recovery = p.getString(_kRecovery);
    if (recovery != null && _constantTimeEquals(got, recovery)) {
      // A recovery code gets you in, but it is spent: the passcode has to
      // be set again before the app is useful, which is handled by the
      // caller reading [usedRecovery].
      await _markUnlocked(attempt);
      usedRecovery = true;
      return true;
    }
    return false;
  }

  /// Set when the last unlock used the recovery code rather than the
  /// passcode, so the caller can insist on a new passcode.
  bool usedRecovery = false;

  Future<void> removePasscode() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_kVerifier);
    await p.remove(_kSalt);
    await p.remove(_kUnlockedAt);
    await p.remove(_kRecovery);
    _open = true;
    _passcode = null;
  }

  /// Shuts the app again without clearing the passcode.
  void lock() {
    _open = false;
    _passcode = null;
  }

  /// The key a backup is encrypted with, or null when no passcode is set
  /// or the app is locked. [salt] is stored in the backup file so the
  /// same key can be derived again on another device.
  Future<SecretKey?> backupKey(List<int> salt) async {
    final passcode = _passcode;
    if (passcode == null) return null;
    return SecretKey(await _derive(passcode, salt));
  }

  /// The key for a backup being opened, derived from a passcode typed for
  /// that file rather than from this phone's.
  static Future<SecretKey> keyFor(String passcode, List<int> salt) async =>
      SecretKey(await _derive(passcode, salt));

  Future<void> _markUnlocked(String passcode) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kUnlockedAt, DateTime.now().millisecondsSinceEpoch);
    _open = true;
    _passcode = passcode;
  }

  static Future<Uint8List> _derive(String passcode, List<int> salt) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: _iterations,
      bits: 256,
    );
    final key = await pbkdf2.deriveKeyFromPassword(
      password: passcode,
      nonce: salt,
    );
    return Uint8List.fromList(await key.extractBytes());
  }

  static Uint8List _randomBytes(int n) {
    final rnd = Random.secure();
    return Uint8List.fromList(List.generate(n, (_) => rnd.nextInt(256)));
  }

  /// Four groups of four, from an alphabet with no 0/O or 1/I/L in it, so
  /// it can be written on paper and read back without guesswork.
  static String _recoveryCode() {
    const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    final out = StringBuffer();
    for (var group = 0; group < 4; group++) {
      if (group > 0) out.write('-');
      for (var i = 0; i < 4; i++) {
        out.write(alphabet[rnd.nextInt(alphabet.length)]);
      }
    }
    return out.toString();
  }

  /// Compares without returning early, so the time taken says nothing
  /// about how much of the value matched.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}
