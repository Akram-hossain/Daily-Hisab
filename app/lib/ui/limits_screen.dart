import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/sheet.dart';
import 'widgets/shell.dart';

class LimitsScreen extends StatefulWidget {
  const LimitsScreen({super.key, this.embedded = false});

  /// Inside a Settings pane rather than a tab of its own: no big title,
  /// just the month and the button that sets the target.
  final bool embedded;

  @override
  State<LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends State<LimitsScreen> {
  Future<(Money?, MonthTotals, List<BudgetLine>, DateTime, DateTime)>
      _load() async {
    final repo = Repo.instance;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = startOfMonth(today, repo.monthStartDay);
    final end = endOfMonthWindow(start);
    final target = await repo.monthlyTarget(today);
    final totals = await repo.totalsBetween(start, end);
    final lines = await repo.budgetLines(start, end);
    return (target, totals, lines, start, end);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) => FutureBuilder<
          (Money?, MonthTotals, List<BudgetLine>, DateTime, DateTime)>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) return const SizedBox.shrink();
          final (target, totals, lines, start, end) = snap.data!;
          final today = DateTime.now();
          final daysLeft = end.difference(today).inDays + 1;
          final left = target == null
              ? null
              : Money(target.minor - totals.expense.minor);

          return ListView(
            padding:
                EdgeInsets.only(bottom: widget.embedded ? 110 : 20),
            children: [
              if (widget.embedded)
                _PaneBar(
                  caption: '${l.month(start.month)} · '
                      '${l.digits('${daysLeft < 0 ? 0 : daysLeft}')} '
                      '${l.isBn ? 'দিন বাকি' : 'days left'}',
                  onEdit: () => _editTarget(target, start),
                )
              else
                ScreenHeader(
                  caption: '${l.month(start.month)} · '
                      '${l.digits('${daysLeft < 0 ? 0 : daysLeft}')} '
                      '${l.isBn ? 'দিন বাকি' : 'days left'}',
                  title: l.t('limits'),
                  trailing: RoundIconButton(
                    icon: Icons.edit_outlined,
                    onTap: () => _editTarget(target, start),
                  ),
                ),
              Panel(
                glass: true,
                margin: EdgeInsets.fromLTRB(
                    18, widget.embedded ? 4 : 28, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Caption(l.t('leftToSpend'), accent: true, small: true),
                    const SizedBox(height: 12),
                    if (target == null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l.t('setTarget'),
                            style: AppText.sheetTitle.copyWith(color: c.text),
                          ),
                          const SizedBox(height: 16),
                          PrimaryButton(
                            label: l.t('monthlyTarget'),
                            icon: Icons.add,
                            onTap: () => _editTarget(null, start),
                          ),
                        ],
                      )
                    else ...[
                      BigMoney(
                        left!,
                        fontSize: 44,
                        color: left.minor < 0 ? c.coral : null,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l.isBn
                            ? '${formatMoney(l, target)} বাজেটের মধ্যে'
                            : 'of a ${formatMoney(l, target)} monthly target',
                        style: AppText.body.copyWith(color: c.text2),
                      ),
                      const SizedBox(height: 18),
                      Track(
                        ratio: target.minor == 0
                            ? 0
                            : totals.expense.minor / target.minor,
                        color: left.minor < 0 ? c.coral : c.accent,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          _Trio(
                            label: l.t('spent'),
                            value: formatMoney(l, totals.expense,
                                symbol: false),
                          ),
                          _Trio(
                            label: l.t('safeADay'),
                            value: formatMoney(
                              l,
                              Money(daysLeft <= 0 || left.minor <= 0
                                  ? 0
                                  : (left.minor / daysLeft).floor()),
                              symbol: false,
                            ),
                            color: c.jade,
                          ),
                          _Trio(
                            label: l.t('projected'),
                            value: formatMoney(
                              l,
                              _project(totals.expense, start, today, end),
                              symbol: false,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
                child: Row(
                  children: [
                    Caption(l.t('byCategory'), small: true),
                    const Spacer(),
                    Text(
                      l.digits('${lines.length}'),
                      style: TextStyle(fontSize: 10.5, color: c.text5),
                    ),
                  ],
                ),
              ),
              if (lines.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Text(
                    l.t('noLimits'),
                    style: AppText.body.copyWith(color: c.text3),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Column(
                    children: [
                      for (var i = 0; i < lines.length; i++)
                        _LimitRow(
                          line: lines[i],
                          first: i == 0,
                          daysLeft: daysLeft,
                          onTap: () => _editCategory(lines[i], start),
                        ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                child: GhostButton(
                  label: l.t('addLimit'),
                  icon: Icons.add,
                  onTap: () => _pickCategory(start),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Today's pace carried to the end of the month.
  Money _project(Money spent, DateTime start, DateTime today, DateTime end) {
    final elapsed = today.difference(start).inDays + 1;
    final total = end.difference(start).inDays + 1;
    if (elapsed <= 0) return spent;
    return Money(((spent.minor / elapsed) * total).round());
  }

  Future<void> _editTarget(Money? current, DateTime start) async {
    final value = await _askAmount(context, context.l.t('monthlyTarget'),
        current ?? Money.zero);
    if (value != null) {
      await Repo.instance.setMonthlyTarget(value, start);
      if (mounted) setState(() {});
    }
  }

  Future<void> _editCategory(BudgetLine line, DateTime start) async {
    final l = context.l;
    final value = await _askAmount(
      context,
      l.isBn ? line.category.nameBn : line.category.nameEn,
      line.limit,
    );
    if (value != null) {
      await Repo.instance.setCategoryLimit(line.category.id, value, start);
      if (mounted) setState(() {});
    }
  }

  Future<void> _pickCategory(DateTime start) async {
    final l = context.l;
    final cats = await Repo.instance.categories(kind: TxnKind.expense);
    if (!mounted) return;
    final chosen = await showAppSheet<Category>(
      context,
      builder: (context) => AppSheet(
        title: l.t('addLimit'),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.only(top: 6, bottom: 12),
          children: [
            for (final cat in cats)
              ListTile(
                title: Text(l.isBn ? cat.nameBn : cat.nameEn),
                onTap: () => Navigator.pop(context, cat),
              ),
          ],
        ),
      ),
    );
    if (chosen == null || !mounted) return;
    final value = await _askAmount(
        context, l.isBn ? chosen.nameBn : chosen.nameEn, Money.zero);
    if (value != null) {
      await Repo.instance.setCategoryLimit(chosen.id, value, start);
      if (mounted) setState(() {});
    }
  }
}

Future<Money?> _askAmount(
    BuildContext context, String title, Money initial) async {
  final l = context.l;
  final controller = TextEditingController(
    text: initial.minor == 0 ? '' : (initial.minor ~/ 100).toString(),
  );
  final result = await showDialog<Money>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(prefixText: '$takaSign '),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.t('cancel')),
        ),
        TextButton(
          onPressed: () {
            final v = int.tryParse(controller.text.trim());
            Navigator.pop(context, v == null ? null : Money(v * 100));
          },
          child: Text(l.t('save')),
        ),
      ],
    ),
  );
  return result;
}

class _Trio extends StatelessWidget {
  const _Trio({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.captionSmall.copyWith(fontSize: 8.5, color: c.text4),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.money
                  .copyWith(fontSize: 14, color: color ?? c.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _LimitRow extends StatelessWidget {
  const _LimitRow({
    required this.line,
    required this.first,
    required this.daysLeft,
    required this.onTap,
  });

  final BudgetLine line;
  final bool first;
  final int daysLeft;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final state = line.isOver
        ? c.coral
        : line.isClose
            ? c.amber
            : c.jade;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.hair)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: c.inkFor(line.category.colorKey),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.isBn ? line.category.nameBn : line.category.nameEn,
                    style: const TextStyle(
                        fontSize: 13.5, fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  '${formatMoney(l, line.spent, symbol: false)}'
                  ' / ${formatMoney(l, line.limit, symbol: false)}',
                  style: AppText.money.copyWith(fontSize: 11.5, color: c.text2),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Track(ratio: line.ratio, color: state),
            const SizedBox(height: 9),
            Text(
              _note(l, c),
              style: TextStyle(fontSize: 10, color: state),
            ),
          ],
        ),
      ),
    );
  }

  String _note(L l, Palette c) {
    if (line.isOver) {
      final over = formatMoney(l, Money(line.spent.minor - line.limit.minor));
      return l.isBn
          ? '$over বেশি, ${l.digits('$daysLeft')} দিন বাকি'
          : '$over over, with $daysLeft days to go';
    }
    final left = formatMoney(l, line.left);
    if (line.isClose) {
      return l.isBn
          ? '${l.t('closeToLimit')} — $left ${l.t('left')}'
          : '${l.t('closeToLimit')} — $left left';
    }
    return l.isBn
        ? '${l.t('onTrack')} — $left ${l.t('left')}'
        : '${l.t('onTrack')} — $left left';
  }
}

/// The slim header a pane gets in place of a screen's big title: the
/// month on the left, the one action on the right.
class _PaneBar extends StatelessWidget {
  const _PaneBar({required this.caption, required this.onEdit});

  final String caption;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 16, 18, 0),
        child: Row(
          children: [
            Expanded(child: Caption(caption, small: true)),
            RoundIconButton(icon: Icons.edit_outlined, onTap: onEdit),
          ],
        ),
      );
}
