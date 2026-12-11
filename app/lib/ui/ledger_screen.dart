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

  /// A single day, when one is chosen. Null means the whole ledger, which
  /// is the normal state — the filter is for "what did I spend on the
  /// 3rd", a question you ask occasionally and then stop asking.
  DateTime? _day;
  final _controller = TextEditingController();
  final _focus = FocusNode();

  /// True while the search field has the keyboard. The day filter and
  /// the kind chips fold away to the right so the field can have the
  /// whole line — searching is a thing you do with both hands and all
  /// your attention, and the chips are not part of it.
  bool _searching = false;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus != _searching) {
        setState(() => _searching = _focus.hasFocus);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// The ledger's own date picker, in the app's colours rather than the
  /// platform's — this screen is the one place a single day is worth
  /// singling out, and it should not look borrowed.
  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day ?? DateTime.now(),
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _day = picked);
  }

  Future<(List<TxnView>, MonthTotals, int)> _load() async {
    final repo = Repo.instance;
    final now = DateTime.now();
    final start = startOfMonth(now, repo.monthStartDay);
    final end = endOfMonthWindow(start);
    final entries =
        await repo.entries(kind: _kind, query: _query, on: _day);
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
              ),
              // Search, the day filter and the kind chips on one line.
              // They are three halves of the same question — which of
              // these entries am I looking at — and stacking them pushed
              // the entries themselves below the fold.
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 42,
                        padding: const EdgeInsets.only(left: 14, right: 8),
                        decoration: BoxDecoration(
                          color: c.sunken2,
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.search, size: 16, color: c.text5),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _controller,
                                focusNode: _focus,
                                onChanged: (v) =>
                                    setState(() => _query = v),
                                style:
                                    TextStyle(fontSize: 16, color: c.text),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: l.t('search'),
                                  hintStyle: TextStyle(
                                      fontSize: 13, color: c.text5),
                                ),
                              ),
                            ),
                            // Only while searching, and only once there
                            // is something to clear.
                            if (_searching || _query.isNotEmpty)
                              Pressable(
                                onTap: () {
                                  _controller.clear();
                                  setState(() => _query = '');
                                  _focus.unfocus();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: Icon(Icons.close_rounded,
                                      size: 17, color: c.text4),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    // Folds away to the right when the field takes focus.
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 1, end: _searching ? 0 : 1),
                      duration: const Duration(milliseconds: 280),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, child) => ClipRect(
                        child: Align(
                          alignment: Alignment.centerRight,
                          widthFactor: t,
                          child: Opacity(
                            // Gone from view before it is gone from the
                            // layout, so nothing is half-drawn and
                            // squeezed on the way out.
                            opacity: Curves.easeOut.transform(
                              (t * 1.6).clamp(0.0, 1.0),
                            ),
                            child: child,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(width: 8),
                          _DayButton(
                            day: _day,
                            onPick: _pickDay,
                            onClear: () => setState(() => _day = null),
                          ),
                          const SizedBox(width: 8),
                          _KindSegment(
                            kind: _kind,
                            onChange: (k) => setState(() => _kind = k),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_day != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
                  child: Row(
                    children: [
                      Icon(Icons.event, size: 13, color: c.accent),
                      const SizedBox(width: 6),
                      Text(
                        l.longDate(_day!),
                        style: AppText.captionSmall.copyWith(color: c.accent),
                      ),
                      const Spacer(),
                      Pressable(
                        onTap: () => setState(() => _day = null),
                        child: Text(
                          l.t('clearDay'),
                          style:
                              AppText.captionSmall.copyWith(color: c.text4),
                        ),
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

/// The day filter, as one round button beside the search field. It is
/// lit while a day is chosen, so the list never looks mysteriously short
/// without saying why.
class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.day,
    required this.onPick,
    required this.onClear,
  });

  final DateTime? day;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final on = day != null;
    return Pressable(
      onTap: on ? onClear : onPick,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: on ? c.fill.withValues(alpha: 0.16) : c.sunken2,
          shape: BoxShape.circle,
          border: on ? Border.all(color: c.fill.withValues(alpha: 0.5)) : null,
        ),
        child: Icon(
          on ? Icons.event_busy_outlined : Icons.event_outlined,
          size: 18,
          color: on ? c.accent : c.text4,
        ),
      ),
    );
  }
}

/// All / out / in, as one segmented pill rather than three loose chips —
/// a quarter of the width for the same three choices, which is what buys
/// the room to sit beside the search field.
class _KindSegment extends StatelessWidget {
  const _KindSegment({required this.kind, required this.onChange});

  final TxnKind? kind;
  final ValueChanged<TxnKind?> onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;

    Widget seg(String label, TxnKind? value) {
      final on = kind == value;
      return Pressable(
        onTap: () => onChange(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? c.fill : Colors.transparent,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            label,
            style: AppText.tracked(
              AppText.captionSmall.copyWith(
                color: on ? c.onFill : c.text3,
                fontSize: 12,
              ),
              l.isBn,
            ),
          ),
        ),
      );
    }

    return Container(
      height: 42,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        color: c.sunken2,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          seg(l.t('all'), null),
          seg(l.t('expense'), TxnKind.expense),
          seg(l.t('income'), TxnKind.income),
        ],
      ),
    );
  }
}
