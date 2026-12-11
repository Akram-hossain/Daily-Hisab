import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../l10n/strings.dart';
import '../security/lock.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/panel.dart';
import 'widgets/shell.dart';
import 'widgets/village_art.dart';

/// What the screen is doing: asking to get in, or setting a passcode for
/// the first time (which asks twice, then shows the recovery code).
enum LockMode { unlock, create }

/// The passcode screen.
///
/// Digits only, and the app's own keypad, because this is a phone and a
/// passcode typed one-handed at a shop counter should not need a
/// keyboard. Four digits at least; longer if you want, since the same
/// passcode also encrypts the backups that leave the phone.
class LockScreen extends StatefulWidget {
  const LockScreen({super.key, required this.mode, this.onDone});

  final LockMode mode;

  /// Called once the app is open, or the passcode is set. Null when the
  /// screen is pushed and should just pop.
  final VoidCallback? onDone;

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _entry = '';
  String? _first;
  String? _error;
  String? _recovery;
  bool _busy = false;

  static const _min = 4;
  static const _max = 12;

  bool get _confirming => widget.mode == LockMode.create && _first != null;

  void _digit(String d) {
    if (_entry.length >= _max || _busy) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entry += d;
      _error = null;
    });
  }

  void _backspace() {
    if (_entry.isEmpty || _busy) return;
    HapticFeedback.selectionClick();
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  Future<void> _submit() async {
    if (_entry.length < _min || _busy) return;
    final l = context.l;
    final typed = _entry;
    setState(() => _busy = true);

    try {
      if (widget.mode == LockMode.unlock) {
        final ok = await Lock.instance.unlock(typed);
        if (!mounted) return;
        if (ok) {
          widget.onDone?.call();
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _entry = '';
            _error = l.t('wrongPasscode');
          });
        }
        return;
      }

      // Creating: first pass is remembered, second has to match it.
      if (_first == null) {
        setState(() {
          _first = typed;
          _entry = '';
        });
        return;
      }
      if (_first != typed) {
        HapticFeedback.heavyImpact();
        setState(() {
          _first = null;
          _entry = '';
          _error = l.t('passcodeMismatch');
        });
        return;
      }
      final code = await Lock.instance.setPasscode(typed);
      if (!mounted) return;
      setState(() => _recovery = code);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    if (_recovery != null) {
      return _RecoverySheet(
        code: _recovery!,
        onDone: () => widget.onDone?.call(),
      );
    }

    final title = switch (widget.mode) {
      LockMode.unlock => l.t('enterPasscode'),
      LockMode.create =>
        _confirming ? l.t('repeatPasscode') : l.t('choosePasscode'),
    };

    return Scaffold(
      body: VillageScaffold(
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(),
              const VillageArt(size: Size(180, 124)),
              const SizedBox(height: 26),
              Text(
                title,
                style: AppText.display(AppText.sheetTitle, l.isBn)
                    .copyWith(color: c.text),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 18,
                child: Text(
                  _error ??
                      (widget.mode == LockMode.create && !_confirming
                          ? l.t('passcodeHint')
                          : ''),
                  textAlign: TextAlign.center,
                  style: AppText.rowSub.copyWith(
                    color: _error != null ? c.coral : c.text3,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _Dots(count: _entry.length, max: _max),
              const Spacer(),
              _Pad(
                onDigit: _digit,
                onBackspace: _backspace,
                onSubmit: _submit,
                canSubmit: _entry.length >= _min && !_busy,
              ),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }
}

/// One dot per digit typed, so the length is visible without the digits
/// being visible.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.max});

  final int count;
  final int max;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              width: 11,
              height: 11,
              decoration: BoxDecoration(shape: BoxShape.circle, color: c.fill),
            ),
          ),
        if (count == 0)
          Text('—', style: AppText.rowSub.copyWith(color: c.text5)),
      ],
    );
  }
}

class _Pad extends StatelessWidget {
  const _Pad({
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    required this.canSubmit,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final bool canSubmit;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 26),
      child: GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        childAspectRatio: 1.7,
        children: [
          for (final k in keys)
            _PadKey(
              onTap: () => onDigit(k),
              child: Text(
                l.digits(k),
                style: AppText.keypadKey.copyWith(color: c.text),
              ),
            ),
          _PadKey(
            onTap: onBackspace,
            child: Icon(Icons.backspace_outlined, size: 22, color: c.text3),
          ),
          _PadKey(
            onTap: () => onDigit('0'),
            child: Text(
              l.digits('0'),
              style: AppText.keypadKey.copyWith(color: c.text),
            ),
          ),
          _PadKey(
            onTap: canSubmit ? onSubmit : null,
            child: Icon(
              Icons.arrow_forward,
              size: 24,
              color: canSubmit ? c.fill : c.text5,
            ),
          ),
        ],
      ),
    );
  }
}

class _PadKey extends StatefulWidget {
  const _PadKey({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final enabled = widget.onTap != null;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTapCancel: enabled ? () => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: Center(
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          width: 66,
          height: 50,
          decoration: BoxDecoration(
            color: _down ? c.fill.withValues(alpha: 0.16) : null,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(
            child: AnimatedScale(
              scale: _down ? 1.14 : 1,
              duration: const Duration(milliseconds: 110),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown once, after a passcode is set. It is the only way back in, and
/// the app cannot show it again: what is stored is a hash of it, the same
/// as for the passcode.
class _RecoverySheet extends StatelessWidget {
  const _RecoverySheet({required this.code, required this.onDone});

  final String code;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return Scaffold(
      body: VillageScaffold(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.key_outlined, size: 40, color: c.amber),
                const SizedBox(height: 20),
                Text(
                  l.t('recoveryTitle'),
                  textAlign: TextAlign.center,
                  style: AppText.display(AppText.sheetTitle, l.isBn)
                      .copyWith(color: c.text),
                ),
                const SizedBox(height: 12),
                Text(
                  l.t('recoveryBody'),
                  textAlign: TextAlign.center,
                  style: AppText.body.copyWith(color: c.text3, height: 1.5),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 16),
                  decoration: BoxDecoration(
                    color: c.sunken2,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.hair),
                  ),
                  child: SelectableText(
                    code,
                    style: const TextStyle(
                      fontFamily: 'HindSiliguri',
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.4,
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                PrimaryButton(label: l.t('savedIt'), onTap: onDone),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
