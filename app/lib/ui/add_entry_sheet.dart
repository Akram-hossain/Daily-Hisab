import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HapticFeedback;

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'categories_screen.dart';
import 'widgets/category_icon.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';

/// Amount, category, save. Date and account are one tap each; the note is
/// optional. Its own keypad, because the system keyboard would put a
/// letters layout in front of someone entering a number.
class AddEntrySheet extends StatefulWidget {
  const AddEntrySheet({super.key, this.kind = TxnKind.expense, this.existing});

  final TxnKind kind;

  /// The entry being changed, or null to write a new one. The same sheet
  /// does both: correcting an amount should feel like typing it the first
  /// time, not like filling in a different form.
  final TxnView? existing;

  static Future<void> show(
    BuildContext context, {
    TxnKind kind = TxnKind.expense,
    TxnView? existing,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      sheetAnimationStyle: kSheetMotion,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddEntrySheet(
        kind: existing?.txn.kind ?? kind,
        existing: existing,
      ),
    );
  }

  @override
  State<AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends State<AddEntrySheet> {
  late TxnKind _kind = widget.kind;
  late String _amount = widget.existing == null
      ? '0'
      : _plain(widget.existing!.txn.amount.minor);
  late DateTime _date = widget.existing == null
      ? DateTime.now()
      : DateTime.parse(widget.existing!.txn.occurredOn);
  Category? _category;
  Account? _account;
  late String? _note = widget.existing?.txn.note;

  bool get _editing => widget.existing != null;

  /// Minor units back into what the keypad would have been holding, so
  /// editing starts from the figure that is on screen.
  static String _plain(int minor) {
    final whole = minor ~/ 100;
    final cents = minor % 100;
    return cents == 0
        ? '$whole'
        : '$whole.${cents.toString().padLeft(2, '0')}';
  }

  List<Category> _categories = const [];
  List<Account> _accounts = const [];

  @override
  void initState() {
    super.initState();
    _loadLists();
  }

  Future<void> _loadLists({int? select}) async {
    final cats = await Repo.instance.categories(kind: _kind);
    final accounts = await Repo.instance.accounts();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _accounts = accounts;
      _category ??= widget.existing?.category;
      // Hold on to what was already picked: switching kind or adding a
      // category should not silently change the entry being written.
      final wanted = select ?? _category?.id;
      Category? found;
      for (final cat in cats) {
        if (cat.id == wanted) found = cat;
      }
      _category = found ?? (cats.isEmpty ? null : cats.first);
      if (_account == null && _editing) {
        for (final a in accounts) {
          if (a.id == widget.existing!.txn.accountId) _account = a;
        }
      }
      _account ??= accounts.isEmpty ? null : accounts.first;
    });
  }

  int get _minor {
    final parts = _amount.split('.');
    final whole = int.tryParse(parts.first) ?? 0;
    var cents = 0;
    if (parts.length > 1 && parts[1].isNotEmpty) {
      final frac = parts[1].padRight(2, '0').substring(0, 2);
      cents = int.tryParse(frac) ?? 0;
    }
    return whole * 100 + cents;
  }

  void _press(String d) {
    setState(() {
      if (d == '.') {
        if (_amount.contains('.')) return;
        _amount = '$_amount.';
        return;
      }
      final digitsOnly = _amount.replaceAll('.', '');
      if (digitsOnly.length >= 9) return;
      _amount = _amount == '0' ? d : '$_amount$d';
    });
  }

  void _backspace() {
    setState(() {
      final next = _amount.substring(0, _amount.length - 1);
      _amount = next.isEmpty ? '0' : next;
    });
  }

  /// Guards the save. A write is quick, but a double tap used to be two
  /// entries, and on the web the first frame of a database wake-up is slow
  /// enough for a second tap to land.
  bool _saving = false;

  Future<void> _save() async {
    if (_minor <= 0 || _category == null || _saving) return;
    setState(() => _saving = true);
    if (_editing) {
      await Repo.instance.updateTxn(
        id: widget.existing!.txn.id,
        amount: Money(_minor),
        kind: _kind,
        categoryId: _category!.id,
        accountId: _account?.id,
        on: _date,
        note: _note,
      );
    } else {
      await Repo.instance.addTxn(
        amount: Money(_minor),
        kind: _kind,
        categoryId: _category!.id,
        accountId: _account?.id,
        on: _date,
        note: _note,
      );
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _editNote() async {
    final controller = TextEditingController(text: _note);
    final l = context.l;
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.t('note')),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l.t('save')),
          ),
        ],
      ),
    );
    if (value != null) setState(() => _note = value);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final income = _kind == TxnKind.income;
    final accent = income ? c.jade : c.accent;

    return Padding(
      padding: const EdgeInsets.only(top: 54),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 26, sigmaY: 26),
          child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.004, 0.16],
            colors: [
              Color.lerp(c.base, Colors.white, 0.12)!,
              c.base.withValues(alpha: 0.93),
              c.base.withValues(alpha: 0.97),
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: c.faint,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
                child: Row(
                  children: [
                    Text(l.t(_editing ? 'editEntry' : 'newEntry'),
                        style: AppText.sheetTitle),
                    const Spacer(),
                    _KindToggle(
                      kind: _kind,
                      onChange: (k) {
                        setState(() => _kind = k);
                        _loadLists();
                      },
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 26),
                child: Column(
                  children: [
                    Caption(
                      income ? l.t('amountReceived') : l.t('amount'),
                      accent: true,
                      small: true,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          income ? '+$takaSign' : takaSign,
                          style: AppText.keypadMoney.copyWith(
                            fontSize: 26,
                            letterSpacing: 0,
                            color: income ? accent : c.text4,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          l.digits(_amount),
                          style: AppText.keypadMoney.copyWith(
                            color: income ? accent : c.text,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(width: 2, height: 42, color: accent),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  // One past the end is the "new" tile: a missing category
                  // is noticed here, while logging, not in Settings.
                  itemCount: _categories.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    if (i == _categories.length) {
                      return _NewCategoryTile(
                        kind: _kind,
                        onDone: (id) => _loadLists(select: id),
                      );
                    }
                    final cat = _categories[i];
                    final selected = cat.id == _category?.id;
                    return Pressable(
                      onTap: () => setState(() => _category = cat),
                      child: SizedBox(
                        width: 62,
                        child: Column(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected ? c.panel : c.sunken2,
                                border: selected
                                    ? Border.all(color: accent, width: 1.4)
                                    : null,
                              ),
                              child: Icon(
                                iconFor(cat.icon),
                                size: 19,
                                color: selected
                                    ? c.inkFor(cat.colorKey)
                                    : c.text4,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              l.isBn ? cat.nameBn : cat.nameEn,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.4,
                                color: selected ? c.text : c.text4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _Pill(
                        icon: Icons.calendar_today_outlined,
                        label: _isToday(_date)
                            ? l.t('today')
                            : l.shortDate(_date),
                        onTap: _pickDate,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _Pill(
                        icon: Icons.account_balance_wallet_outlined,
                        label: _account == null
                            ? l.t('cash')
                            : l.accountName(_account!.key, _account!.name),
                        onTap: _cycleAccount,
                      ),
                    ),
                    const SizedBox(width: 9),
                    _Pill(
                      icon: Icons.notes_outlined,
                      onTap: _editNote,
                      highlighted: _note?.isNotEmpty == true,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
                child: Column(
                  children: [
                    _Keypad(onDigit: _press, onBackspace: _backspace),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      height: 54,
                      label: _editing
                          ? l.t('saveChanges')
                          : (income ? l.t('saveIncome') : l.t('saveEntry')),
                      busy: _saving,
                      onTap: _minor > 0 ? _save : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
          ),
        ),
      ),
    );
  }

  bool _isToday(DateTime d) {
    final now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }

  void _cycleAccount() {
    if (_accounts.isEmpty) return;
    final i = _accounts.indexWhere((a) => a.id == _account?.id);
    setState(() => _account = _accounts[(i + 1) % _accounts.length]);
  }
}

class _KindToggle extends StatelessWidget {
  const _KindToggle({required this.kind, required this.onChange});

  final TxnKind kind;
  final ValueChanged<TxnKind> onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    Widget half(TxnKind k, String label, Color on) {
      final selected = k == kind;
      return Pressable(
        onTap: () => onChange(k),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? on : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? (k == TxnKind.income ? Colors.white : c.onFill)
                  : c.text3,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.sunken2,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          half(TxnKind.expense, l.t('expense'), c.fill),
          half(TxnKind.income, l.t('income'), c.inkJade),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    this.label,
    this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String? label;
  final VoidCallback? onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Material(
      color: c.panel,
      borderRadius: BorderRadius.circular(99),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Container(
          height: 44,
          padding: EdgeInsets.symmetric(horizontal: label == null ? 13 : 14),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: highlighted ? c.accent : c.textBright,
              ),
              if (label != null) ...[
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    label!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: c.textBright,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onDigit, required this.onBackspace});

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '.', '0'];
    final l = context.l;

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 2.3,
      children: [
        for (final k in keys)
          _Key(
            onTap: () => onDigit(k),
            child: Text(
              k == '.' ? '.' : l.digits(k),
              style:
                  const TextStyle(fontSize: 25, fontWeight: FontWeight.w500),
            ),
          ),
        _Key(
          onTap: onBackspace,
          child: Icon(Icons.backspace_outlined, size: 22, color: c.text3),
        ),
      ],
    );
  }
}

/// One key of the pad. It paints its own press state rather than relying
/// on an ink splash: the sheet draws its surface over the Material the
/// splash lands on, so the ripple was there all along and never visible.
/// A key has to answer the finger — on a keypad that is the whole feel.
class _Key extends StatefulWidget {
  const _Key({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap();
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOut,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: _down ? c.fill.withValues(alpha: 0.16) : Colors.transparent,
            border: Border.all(
              color: _down ? c.fill.withValues(alpha: 0.4) : Colors.transparent,
            ),
          ),
          child: Center(
            child: AnimatedScale(
              scale: _down ? 1.14 : 1,
              duration: const Duration(milliseconds: 110),
              curve: Curves.easeOut,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Opens the same editor the manage screen uses, then reloads the strip so
/// the new category is already selectable.
class _NewCategoryTile extends StatelessWidget {
  const _NewCategoryTile({required this.kind, required this.onDone});

  final TxnKind kind;
  final Future<void> Function(int? created) onDone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return Pressable(
      onTap: () async {
        final created = await editCategory(context, kind: kind);
        await onDone(created);
      },
      child: SizedBox(
        width: 62,
        child: Column(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: c.sunken2,
              ),
              child: Icon(Icons.add, size: 19, color: c.text4),
            ),
            const SizedBox(height: 7),
            Text(
              l.t('newWord').toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                color: c.text4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
