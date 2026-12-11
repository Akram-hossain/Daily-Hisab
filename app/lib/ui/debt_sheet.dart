import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';

/// Writes a debt, or edits one. It asks for the four things a debt
/// actually needs — who, how much, which way, and when — and treats the
/// due date and the note as optional, because most debts between people
/// never have either.
Future<void> showDebtSheet(BuildContext context, {Debt? existing}) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: kSheetMotion,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DebtSheet(existing: existing),
  );
}

class _DebtSheet extends StatefulWidget {
  const _DebtSheet({this.existing});

  final Debt? existing;

  @override
  State<_DebtSheet> createState() => _DebtSheetState();
}

class _DebtSheetState extends State<_DebtSheet> {
  late final _person =
      TextEditingController(text: widget.existing?.person ?? '');
  late final _amount = TextEditingController(
    text: widget.existing == null
        ? ''
        : (widget.existing!.amount.minor / 100)
            .toStringAsFixed(widget.existing!.amount.minor % 100 == 0 ? 0 : 2),
  );
  late final _note = TextEditingController(text: widget.existing?.note ?? '');

  late DebtDirection _direction =
      widget.existing?.direction ?? DebtDirection.owedToMe;
  late DateTime _on = widget.existing == null
      ? DateTime.now()
      : DateTime.parse(widget.existing!.occurredOn);
  late DateTime? _due = widget.existing?.dueOn == null
      ? null
      : DateTime.parse(widget.existing!.dueOn!);

  bool _saving = false;

  bool get _editing => widget.existing != null;

  int get _minor {
    final value = double.tryParse(_amount.text.trim());
    if (value == null || value <= 0) return 0;
    return (value * 100).round();
  }

  bool get _valid => _minor > 0 && _person.text.trim().isNotEmpty;

  @override
  void dispose() {
    _person.dispose();
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pick({required bool due}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: due ? (_due ?? DateTime.now()) : _on,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
    );
    if (picked == null) return;
    setState(() => due ? _due = picked : _on = picked);
  }

  Future<void> _save() async {
    if (!_valid || _saving) return;
    setState(() => _saving = true);
    final repo = Repo.instance;
    if (_editing) {
      await repo.updateDebt(
        id: widget.existing!.id,
        person: _person.text,
        amount: Money(_minor),
        direction: _direction,
        on: _on,
        dueOn: _due,
        note: _note.text,
      );
    } else {
      await repo.addDebt(
        person: _person.text,
        amount: Money(_minor),
        direction: _direction,
        on: _on,
        dueOn: _due,
        note: _note.text,
      );
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final toMe = _direction == DebtDirection.owedToMe;

    return Padding(
      padding: EdgeInsets.only(
        top: 54,
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
        child: Container(
          decoration: BoxDecoration(
            gradient: glossGradient(
              c.base,
              dark: Theme.of(context).brightness == Brightness.dark,
            ),
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(34)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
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
                        Expanded(
                          child: Text(
                            l.t(_editing ? 'editDebt' : 'newDebt'),
                            style: AppText.sheetTitle,
                          ),
                        ),
                        _Switch(
                          toMe: toMe,
                          onChanged: (v) => setState(
                            () => _direction = v
                                ? DebtDirection.owedToMe
                                : DebtDirection.owedByMe,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 22),
                  _Field(
                    label: l.t('personName'),
                    hint: l.t('personHint'),
                    controller: _person,
                    onChanged: (_) => setState(() {}),
                    autofocus: !_editing,
                  ),
                  _Field(
                    label: l.t('amount'),
                    hint: '0',
                    controller: _amount,
                    onChanged: (_) => setState(() {}),
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    prefix: takaSign,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _DateChip(
                            icon: Icons.calendar_today_outlined,
                            label: l.shortDate(_on),
                            onTap: () => _pick(due: false),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _DateChip(
                            icon: Icons.event_outlined,
                            label: _due == null
                                ? l.t('noDueDate')
                                : l.shortDate(_due!),
                            muted: _due == null,
                            onTap: () => _pick(due: true),
                            onClear:
                                _due == null ? null : () => setState(() => _due = null),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _Field(
                    label: l.t('note'),
                    hint: l.t('optional'),
                    controller: _note,
                    maxLines: 2,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                    child: PrimaryButton(
                      height: 54,
                      label: l.t(_editing ? 'saveChanges' : 'saveDebt'),
                      busy: _saving,
                      onTap: _valid ? _save : null,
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
}

/// Which way the debt points. Two words, one tap: the direction is the
/// thing people get wrong when they write a debt down, so it is never
/// hidden behind a menu.
class _Switch extends StatelessWidget {
  const _Switch({required this.toMe, required this.onChanged});

  final bool toMe;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.sunken,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final mine in [true, false])
            Pressable(
              onTap: () => onChanged(mine),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                padding:
                    const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                decoration: BoxDecoration(
                  color: mine == toMe
                      ? (mine ? c.jade : c.coral).withValues(alpha: 0.9)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  l.t(mine ? 'owedToMe' : 'owedByMe'),
                  style: AppText.rowSub.copyWith(
                    fontWeight: FontWeight.w600,
                    color: mine == toMe ? c.base : c.text3,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.hint,
    required this.controller,
    this.onChanged,
    this.keyboardType,
    this.maxLines = 1,
    this.prefix,
    this.autofocus = false,
  });

  final String label;
  final String hint;
  final TextEditingController controller;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final int maxLines;
  final String? prefix;
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 0, 22, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Caption(label),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            decoration: BoxDecoration(
              color: c.sunken,
              borderRadius: BorderRadius.circular(16),
            ),
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              keyboardType: keyboardType,
              maxLines: maxLines,
              autofocus: autofocus,
              style: AppText.rowTitle.copyWith(fontSize: 16),
              decoration: InputDecoration(
                border: InputBorder.none,
                hintText: hint,
                hintStyle: AppText.rowTitle
                    .copyWith(fontSize: 16, color: c.text5),
                prefixText: prefix == null ? null : '$prefix ',
                prefixStyle: AppText.rowTitle
                    .copyWith(fontSize: 16, color: c.text4),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateChip extends StatelessWidget {
  const _DateChip({
    required this.icon,
    required this.label,
    required this.onTap,
    this.muted = false,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool muted;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: c.sunken,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: muted ? c.text5 : c.text3),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.rowSub.copyWith(
                  fontSize: 12,
                  color: muted ? c.text4 : c.text,
                ),
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 6),
              Pressable(
                onTap: onClear!,
                child: Icon(Icons.close, size: 14, color: c.text4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Edit, settle or delete. Settling is the common one, so it reads as the
/// plain action and deleting is the one that asks.
Future<void> showDebtActions(BuildContext context, Debt debt) {
  return showModalBottomSheet<void>(
    context: context,
    sheetAnimationStyle: kSheetMotion,
    backgroundColor: Colors.transparent,
    builder: (sheet) => _Actions(debt: debt),
  );
}

class _Actions extends StatelessWidget {
  const _Actions({required this.debt});

  final Debt debt;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Panel(
          margin: EdgeInsets.zero,
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(debt.person, style: AppText.sheetTitle),
              const SizedBox(height: 4),
              Text(
                '${formatMoney(l, debt.amount)} · '
                '${l.t(debt.direction == DebtDirection.owedToMe ? 'willCollect' : 'willPay')}',
                style: AppText.rowSub.copyWith(color: c.text3),
              ),
              if (debt.note != null) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    debt.note!,
                    textAlign: TextAlign.center,
                    style: AppText.rowSub.copyWith(color: c.text4),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              _Action(
                icon: debt.isSettled ? Icons.undo : Icons.check_circle_outline,
                label: l.t(debt.isSettled ? 'markUnpaid' : 'markPaid'),
                onTap: () async {
                  Navigator.of(context).pop();
                  await Repo.instance.setDebtSettled(debt.id, !debt.isSettled);
                },
              ),
              _Action(
                icon: Icons.edit_outlined,
                label: l.t('editAction'),
                onTap: () {
                  Navigator.of(context).pop();
                  showDebtSheet(context, existing: debt);
                },
              ),
              _Action(
                icon: Icons.delete_outline,
                label: l.t('deleteAction'),
                danger: true,
                onTap: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final undoLabel = l.t('undo');
                  Navigator.of(context).pop();
                  await Repo.instance.deleteDebt(debt.id);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(l.t('deleted')),
                      action: SnackBarAction(
                        label: undoLabel,
                        onPressed: () =>
                            Repo.instance.undoDeleteDebt(debt.id),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.icon,
    required this.label,
    required this.onTap,
    this.danger = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final tint = danger ? c.coral : c.text;
    return Pressable(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 19, color: tint),
            const SizedBox(width: 14),
            Text(label, style: AppText.rowTitle.copyWith(color: tint)),
          ],
        ),
      ),
    );
  }
}
