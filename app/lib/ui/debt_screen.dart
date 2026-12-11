import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'debt_sheet.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

/// Money lent and money borrowed, in one place. It is deliberately not a
/// pair of transactions: a debt is not spending, it is an obligation that
/// stays open until somebody settles it, and totalling it with the week's
/// groceries would make both figures mean less.
class DebtScreen extends StatefulWidget {
  const DebtScreen({super.key});

  @override
  State<DebtScreen> createState() => _DebtScreenState();
}

class _DebtScreenState extends State<DebtScreen> {
  Future<(List<Debt>, DebtTotals)> _load() async {
    final repo = Repo.instance;
    return (await repo.debts(), await repo.debtTotals());
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;

    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) => FutureBuilder<(List<Debt>, DebtTotals)>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) return const SizedBox.shrink();
          final (debts, totals) = snap.data!;
          final open = debts.where((d) => !d.isSettled).toList();
          final settled = debts.where((d) => d.isSettled).toList();

          return Column(
            children: [
              ScreenHeader(
                caption: l.t('debts').toUpperCase(),
                title: l.t('debts'),
                showSettings: true,
                trailing: RoundIconButton(
                  icon: Icons.add,
                  onTap: () => showDebtSheet(context),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.only(bottom: 120),
                  children: [
                    _Totals(totals: totals),
                    if (open.isEmpty && settled.isEmpty)
                      const _Empty()
                    else ...[
                      _Group(
                        title: l.t('willCollect'),
                        debts: open
                            .where((d) => d.direction == DebtDirection.owedToMe)
                            .toList(),
                      ),
                      _Group(
                        title: l.t('willPay'),
                        debts: open
                            .where((d) => d.direction == DebtDirection.owedByMe)
                            .toList(),
                      ),
                      _Group(title: l.t('settledCount'), debts: settled),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.totals});

  final DebtTotals totals;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final net = totals.net;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Caption(l.t('netDebt')),
          const SizedBox(height: 10),
          // The net figure is shown as its own size with the direction in
          // the colour, because "you are owed 500" and "you owe 500" are
          // different facts and a minus sign is a thin way to say so.
          BigMoney(
            Money(net.minor.abs()),
            color: net.minor < 0 ? c.coral : c.jade,
          ),
          const SizedBox(height: 18),
          Divider(color: c.hair, height: 1),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Figure(
                  label: l.t('willCollect'),
                  amount: totals.toMe,
                  color: c.jade,
                ),
              ),
              Expanded(
                child: _Figure(
                  label: l.t('willPay'),
                  amount: totals.byMe,
                  color: c.coral,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.label,
    required this.amount,
    required this.color,
  });

  final String label;
  final Money amount;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Caption(label),
        const SizedBox(height: 6),
        Text(
          formatMoney(context.l, amount),
          style: AppText.money.copyWith(fontSize: 16, color: color),
        ),
      ],
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.debts});

  final String title;
  final List<Debt> debts;

  @override
  Widget build(BuildContext context) {
    if (debts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 10),
          child: Caption(title),
        ),
        Panel(
          margin: const EdgeInsets.symmetric(horizontal: 18),
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < debts.length; i++)
                _DebtRow(debt: debts[i], first: i == 0),
            ],
          ),
        ),
      ],
    );
  }
}

class _DebtRow extends StatelessWidget {
  const _DebtRow({required this.debt, required this.first});

  final Debt debt;
  final bool first;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final today = DateTime.now();
    final overdue = debt.isOverdue(today);
    final toMe = debt.direction == DebtDirection.owedToMe;
    final tint = debt.isSettled ? c.text4 : (toMe ? c.jade : c.coral);

    final parts = <String>[l.shortDate(DateTime.parse(debt.occurredOn))];
    if (debt.isSettled) {
      parts.add(l.t('settledWord'));
    } else if (debt.dueOn != null) {
      parts.add(
          '${l.t('dueOn')} ${l.shortDate(DateTime.parse(debt.dueOn!))}');
    }

    return Pressable(
      onTap: () => showDebtActions(context, debt),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
        decoration: BoxDecoration(
          border: first
              ? null
              : Border(top: BorderSide(color: c.hair, width: 1)),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tint.withValues(alpha: 0.14),
              ),
              child: Icon(
                debt.isSettled
                    ? Icons.check
                    : (toMe ? Icons.call_received : Icons.call_made),
                size: 17,
                color: tint,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    debt.person,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.rowTitle.copyWith(
                      color: debt.isSettled ? c.text3 : null,
                      decoration:
                          debt.isSettled ? TextDecoration.lineThrough : null,
                      decorationColor: c.text5,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          parts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppText.rowSub.copyWith(color: c.text4),
                        ),
                      ),
                      if (overdue) ...[
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: c.coral.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            l.t('overdueWord'),
                            style: AppText.captionSmall.copyWith(color: c.coral),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              formatMoney(l, debt.amount),
              style: AppText.money.copyWith(fontSize: 14, color: tint),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.fromLTRB(40, 70, 40, 0),
      child: Column(
        children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.sunken2,
            ),
            child: Icon(Icons.handshake_outlined, size: 32, color: c.text4),
          ),
          const SizedBox(height: 22),
          Text(l.t('noDebts'), style: AppText.sheetTitle),
          const SizedBox(height: 10),
          Text(
            l.t('noDebtsBlurb'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, height: 1.6, color: c.text3),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: 220,
            child: PrimaryButton(
              label: l.t('newDebt'),
              icon: Icons.add,
              onTap: () => showDebtSheet(context),
            ),
          ),
        ],
      ),
    );
  }
}
