import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'home_screen.dart' show EntryRow;
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({super.key});

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  TxnKind? _kind;
  String _query = '';
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<(List<TxnView>, MonthTotals, int)> _load() async {
    final repo = Repo.instance;
    final now = DateTime.now();
    final start = startOfMonth(now, repo.monthStartDay);
    final end = endOfMonthWindow(start);
    final entries = await repo.entries(kind: _kind, query: _query);
    final totals = await repo.totalsBetween(start, end);
    final count = await repo.totalEntryCount();
    return (entries, totals, count);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final now = DateTime.now();

    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) => FutureBuilder<(List<TxnView>, MonthTotals, int)>(
        future: _load(),
        builder: (context, snap) {
          final entries = snap.data?.$1 ?? const <TxnView>[];
          final totals = snap.data?.$2 ??
              const MonthTotals(income: Money.zero, expense: Money.zero);
          final count = snap.data?.$3 ?? 0;

          return Column(
            children: [
              ScreenHeader(
                caption: '${l.month(now.month)} · '
                    '${l.digits('$count')} ${l.isBn ? 'হিসাব' : 'entries'}',
                title: l.t('ledger'),
                showSettings: true,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 28, 18, 0),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    color: c.sunken2,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, size: 17, color: c.text5),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          onChanged: (v) => setState(() => _query = v),
                          style: TextStyle(fontSize: 16, color: c.text),
                          decoration: InputDecoration(
                            isDense: true,
                            border: InputBorder.none,
                            hintText: l.t('search'),
                            hintStyle: TextStyle(fontSize: 13, color: c.text5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Row(
                  children: [
                    _Chip(
                      label: l.t('all'),
                      selected: _kind == null,
                      onTap: () => setState(() => _kind = null),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: l.t('expense'),
                      selected: _kind == TxnKind.expense,
                      onTap: () => setState(() => _kind = TxnKind.expense),
                    ),
                    const SizedBox(width: 8),
                    _Chip(
                      label: l.t('income'),
                      selected: _kind == TxnKind.income,
                      onTap: () => setState(() => _kind = TxnKind.income),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: _Mini(
                        label: l.t('inThisMonth'),
                        value: '+${formatMoney(l, totals.income)}',
                        color: c.jade,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _Mini(
                        label: l.t('outThisMonth'),
                        value: '−${formatMoney(l, totals.expense)}',
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: entries.isEmpty
                    ? Center(
                        child: Text(
                          l.t('noEntries'),
                          style: AppText.body.copyWith(color: c.text3),
                        ),
                      )
                    : _GroupedList(entries: entries),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// One flat list, newest first, every row saying which day it belongs to.
///
/// It was grouped under a heading per day, which cost a heading and a gap
/// for every day the ledger covered — fine for a week, wasteful over a
/// year, where most days hold one entry and the headings outnumber the
/// rows. The date moved onto the row instead, and the rows tightened.
class _GroupedList extends StatelessWidget {
  const _GroupedList({required this.entries});

  final List<TxnView> entries;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final today = ymd(DateTime.now());
    final yesterday = ymd(DateTime.now().subtract(const Duration(days: 1)));

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(22, 6, 22, 20),
      itemCount: entries.length,
      // Built on demand rather than all at once: a ledger of a few
      // thousand entries only ever builds the dozen on screen.
      itemBuilder: (context, i) => EntryRow(
        view: entries[i],
        first: i == 0,
        dense: true,
        dateLabel: _dayLabel(l, entries[i].txn.occurredOn, today, yesterday),
        onDelete: () => _delete(context, entries[i]),
      ),
    );
  }

  /// Today and yesterday are named; anything older is a date. A year is
  /// only shown once the entry is not from this one, which is almost
  /// never what you are looking at.
  String _dayLabel(L l, String key, String today, String yesterday) {
    if (key == today) return l.t('today');
    if (key == yesterday) return l.t('yesterday');
    final parts = key.split('-').map(int.parse).toList();
    final d = DateTime(parts[0], parts[1], parts[2]);
    final thisYear = d.year == DateTime.now().year;
    return l.digits(
      thisYear
          ? '${d.day} ${l.monthShort(d.month)}'
          : '${d.day} ${l.monthShort(d.month)} ${d.year}',
    );
  }

  Future<void> _delete(BuildContext context, TxnView view) async {
    final l = context.l;
    final messenger = ScaffoldMessenger.of(context);
    await Repo.instance.deleteTxn(view.txn.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(l.t('deleted')),
        action: SnackBarAction(
          label: l.t('undo'),
          onPressed: () => Repo.instance.undoDelete(view.txn.id),
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? c.fill : Colors.transparent,
          borderRadius: BorderRadius.circular(99),
          border: selected ? null : Border.all(color: c.faint),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: selected ? c.onFill : c.text2,
          ),
        ),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Panel(
      margin: EdgeInsets.zero,
      padding: const EdgeInsets.fromLTRB(15, 13, 15, 13),
      radius: 22,
      sunken: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.captionSmall.copyWith(fontSize: 8.5, color: c.text3),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.money.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: color ?? c.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
