import 'package:daily_hisab/security/lock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Lock.instance.lock();
    Lock.instance.usedRecovery = false;
  });

  test('a fresh phone has no passcode and asks for nothing', () async {
    expect(await Lock.instance.isSet(), isFalse);
    expect(await Lock.instance.shouldAsk(), isFalse);
  });

  test('the right passcode opens it and the wrong one does not', () async {
    await Lock.instance.setPasscode('4821');
    expect(await Lock.instance.isSet(), isTrue);

    Lock.instance.lock();
    expect(await Lock.instance.unlock('4822'), isFalse);
    expect(Lock.instance.isOpen, isFalse);

    expect(await Lock.instance.unlock('4821'), isTrue);
    expect(Lock.instance.isOpen, isTrue);
  });

  test('the passcode itself is never written to storage', () async {
    await Lock.instance.setPasscode('hunter2');
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      expect(prefs.get(key).toString(), isNot(contains('hunter2')));
    }
  });

  test('the recovery code is accepted and flags itself', () async {
    final recovery = await Lock.instance.setPasscode('4821');
    expect(recovery, matches(RegExp(r'^[A-Z2-9]{4}(-[A-Z2-9]{4}){3}$')));

    Lock.instance.lock();
    expect(await Lock.instance.unlock(recovery), isTrue);
    expect(Lock.instance.usedRecovery, isTrue);
  });

  test('an unlock lasts its window and then asks again', () async {
    await Lock.instance.setPasscode('4821');
    Lock.instance.lock();
    expect(await Lock.instance.shouldAsk(), isFalse,
        reason: 'the unlock from setPasscode is still inside the window');

    final prefs = await SharedPreferences.getInstance();
    final stale = DateTime.now()
        .subtract(Lock.window + const Duration(minutes: 1))
        .millisecondsSinceEpoch;
    await prefs.setInt('lock_unlocked_at', stale);
    expect(await Lock.instance.shouldAsk(), isTrue);
  });

  test('two phones reach the same backup key from one passcode', () async {
    const salt = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16];
    final a = await Lock.keyFor('4821', salt);
    final b = await Lock.keyFor('4821', salt);
    final other = await Lock.keyFor('4822', salt);

    expect(await a.extractBytes(), equals(await b.extractBytes()));
    expect(await a.extractBytes(), isNot(equals(await other.extractBytes())));
  });

  test('removing the passcode clears every trace of it', () async {
    await Lock.instance.setPasscode('4821');
    await Lock.instance.removePasscode();

    expect(await Lock.instance.isSet(), isFalse);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lock_verifier'), isNull);
    expect(prefs.getString('lock_salt'), isNull);
    expect(prefs.getString('lock_recovery'), isNull);
  });
}
