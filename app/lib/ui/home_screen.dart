import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'add_entry_sheet.dart';
import 'entry_actions.dart';
import 'settings_screen.dart';
import 'widgets/category_icon.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/shell.dart';

class _HomeData {
  const _HomeData({
    required this.spentToday,
    required this.entriesToday,
    required this.spentYesterday,
    required this.month,
    required this.target,
    required this.today,
    required this.weekTotal,
    required this.monthStart,
    required this.monthEnd,
    required this.recent,
  });

  final Money spentToday;
  final int entriesToday;
  final Money spentYesterday;
  final MonthTotals month;
  final Money? target;
  final DateTime today;
  final Money weekTotal;
  final DateTime monthStart;
  final DateTime monthEnd;
  final List<TxnView> recent;

  /// What you can spend each remaining day and still hit the target.
  Money? get safePerDay {
    if (target == null) return null;
    final left = target!.minor - month.expense.minor;
    final days = monthEnd.difference(today).inDays + 1;
    if (days <= 0) return Money(left < 0 ? 0 : left);
    return Money(left <= 0 ? 0 : (left / days).floor());
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<_HomeData> _load() async {
    final repo = Repo.instance;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final monthStart = startOfMonth(today, repo.monthStartDay);
    final monthEnd = endOfMonthWindow(monthStart);
    final weekStart = today.subtract(Duration(days: today.weekday - 1));

    final results = await Future.wait([
      repo.dayTotal(today, TxnKind.expense),
      repo.dayCount(today),
      repo.dayTotal(yesterday, TxnKind.expense),
      repo.totalsBetween(monthStart, monthEnd),
      repo.monthlyTarget(today),
      repo.totalsBetween(weekStart, today),
      repo.entries(on: today, limit: 3),
    ]);

    return _HomeData(
      spentToday: results[0] as Money,
      entriesToday: results[1] as int,
      spentYesterday: results[2] as Money,
      month: results[3] as MonthTotals,
      target: results[4] as Money?,
      today: today,
      weekTotal: (results[5] as MonthTotals).expense,
      monthStart: monthStart,
      monthEnd: monthEnd,
      recent: results[6] as List<TxnView>,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) => FutureBuilder<_HomeData>(
        future: _load(),
        builder: (context, snap) {
          if (!snap.hasData) return const SizedBox.shrink();
          final d = snap.data!;
          return d.entriesToday == 0 && d.month.expense.isZero
              ? _Empty(data: d)
              : _Home(data: d);
        },
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.data});

  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final d = data;
    final diff = d.spentToday.minor - d.spentYesterday.minor;

    return ListView(
      padding: const EdgeInsets.only(bottom: 20),
      children: [
        ScreenHeader(
          caption: l.longDate(d.today),
          title: l.t('today'),
          trailing: RoundIconButton(
            icon: Icons.settings_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ),
        Panel(
          glass: true,
          margin: const EdgeInsets.fromLTRB(18, 28, 18, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Caption(l.t('spentToday'), accent: true, small: true),
              const SizedBox(height: 12),
              BigMoney(d.spentToday),
              const SizedBox(height: 8),
              Text(
                _subtitle(context, d, diff),
                style: AppText.body.copyWith(color: c.text2),
              ),
              if (d.target != null) ...[
                const Hair(margin: EdgeInsets.fromLTRB(0, 20, 0, 18)),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Caption(l.month(d.monthStart.month), small: true),
                    const Spacer(),
                    Text(
                      '${formatMoney(l, d.month.expense, symbol: false)}'
                      '  /  ${formatMoney(l, d.target!, symbol: false)}',
                      style: AppText.money
                          .copyWith(fontSize: 12, color: c.text2),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Track(
                  ratio: d.target!.minor == 0
                      ? 0
                      : d.month.expense.minor / d.target!.minor,
                  color: d.month.expense.minor > d.target!.minor
                      ? c.coral
                      : c.accent,
                ),
                const SizedBox(height: 15),
                Text(
                  _pace(context, d),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: d.month.expense.minor > d.target!.minor
                        ? c.coral
                        : c.jade,
                  ),
                ),
              ],
              const Hair(margin: EdgeInsets.fromLTRB(0, 18, 0, 16)),
              Row(
                children: [
                  _Figure(
                    label: l.t('moneyIn'),
                    value: formatMoney(l, d.month.income, sign: true),
                    color: c.jade,
                  ),
                  const _VRule(),
                  _Figure(
                    label: l.t('moneyOut'),
                    value: '−${formatMoney(l, d.month.expense)}',
                  ),
                  const _VRule(),
                  _Figure(
                    label: l.t('kept'),
                    value: formatMoney(l, d.month.kept),
                    color: c.accent,
                  ),
                ],
              ),
            ],
          ),
        ),
        Panel(
          margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
          padding: const EdgeInsets.symmetric(vertical: 16),
          radius: 22,
          child: Row(
            children: [
              _Stat(label: l.t('week'), value: formatMoney(l, d.weekTotal)),
              const _VRule(height: 30),
              _Stat(
                label: l.t('perDay'),
                value: formatMoney(l, _perDay(d)),
              ),
              const _VRule(height: 30),
              _Stat(
                label: l.t('remaining'),
                value: d.target == null
                    ? '—'
                    : formatMoney(
                        l, Money(d.target!.minor - d.month.expense.minor)),
                color: c.jade,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 10),
          child: Row(
            children: [
              Caption(l.t('todaysEntries'), small: true),
              const Spacer(),
              Text(
                l.t('viewAll'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: c.accent,
                ),
              ),
            ],
          ),
        ),
        if (d.recent.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 0),
            child: Text(
              l.t('noEntries'),
              style: AppText.body.copyWith(color: c.text3),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(
              children: [
                for (var i = 0; i < d.recent.length; i++)
                  EntryRow(view: d.recent[i], first: i == 0),
              ],
            ),
          ),
      ],
    );
  }

  Money _perDay(_HomeData d) {
    final days = d.today.difference(d.monthStart).inDays + 1;
    if (days <= 0) return Money.zero;
    return Money((d.month.expense.minor / days).round());
  }

  String _subtitle(BuildContext context, _HomeData d, int diff) {
    final l = context.l;
    final count = l.digits('${d.entriesToday}');
    if (d.entriesToday == 0) {
      return l.isBn ? 'আজ এখনো কিছু যোগ করা হয়নি' : 'Nothing added today yet';
    }
    final entries = l.isBn
        ? '$count টি হিসাব'
        : '$count ${d.entriesToday == 1 ? 'entry' : 'entries'}';
    if (diff == 0) return entries;
    final amount = formatMoney(l, Money(diff.abs()));
    if (l.isBn) {
      return '$entries · গতকালের চেয়ে $amount ${diff < 0 ? 'কম' : 'বেশি'}';
    }
    return '$entries · $amount ${diff < 0 ? 'below' : 'above'} yesterday';
  }

  String _pace(BuildContext context, _HomeData d) {
    final l = context.l;
    final over = d.month.expense.minor - d.target!.minor;
    if (over > 0) {
      final amount = formatMoney(l, Money(over));
      return l.isBn
          ? 'বাজেটের চেয়ে $amount বেশি খরচ হয়েছে'
          : '$amount over the target';
    }
    final safe = d.safePerDay ?? Money.zero;
    final amount = formatMoney(l, safe);
    return l.isBn
        ? 'দিনে $amount করে খরচ করলে ঠিক থাকবে'
        : '$amount a day keeps you on target';
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.value, this.color});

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
            style: AppText.captionSmall.copyWith(fontSize: 8.5, color: c.text3),
          ),
          const SizedBox(height: 7),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppText.money.copyWith(
                fontSize: 16,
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

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Expanded(
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: AppText.captionSmall.copyWith(fontSize: 9, color: c.text3),
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppText.money
                  .copyWith(fontSize: 17, color: color ?? c.text),
            ),
          ),
        ],
      ),
    );
  }
}

class _VRule extends StatelessWidget {
  const _VRule({this.height = 28});

  final double height;

  @override
  Widget build(BuildContext context) =>
      Container(width: 1, height: height, color: context.c.hair);
}

/// One line of the ledger. Hairline rules, no boxes.
class EntryRow extends StatelessWidget {
  const EntryRow({
    super.key,
    required this.view,
    this.first = false,
    this.onDelete,
  });

  final TxnView view;
  final bool first;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final isIncome = view.txn.kind == TxnKind.income;
    final name = l.isBn ? view.category.nameBn : view.category.nameEn;

    return InkWell(
      // A tap opens edit and delete; the long press stays for anyone who
      // already learned it.
      onTap: () => showEntryActions(context, view),
      onLongPress: onDelete,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          border: first ? null : Border(top: BorderSide(color: c.hair)),
        ),
        child: Row(
          children: [
            CategoryBadge(
              icon: view.category.icon,
              colorKey: view.category.colorKey,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    view.txn.note?.isNotEmpty == true ? view.txn.note! : name,
                    style: AppText.rowTitle.copyWith(color: c.text),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      name,
                      if (view.accountName != null)
                        l.accountName(view.accountKey ?? '', view.accountName!),
                    ].join(' · '),
                    style: AppText.rowSub.copyWith(color: c.text3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              isIncome
                  ? '+${formatMoney(l, view.txn.amount)}'
                  : formatMoney(l, view.txn.amount),
              style: AppText.money.copyWith(color: isIncome ? c.jade : c.text),
            ),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.data});

  final _HomeData data;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Column(
      children: [
        ScreenHeader(
          caption: l.longDate(data.today),
          title: l.t('today'),
          trailing: RoundIconButton(
            icon: Icons.settings_outlined,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 34),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _VillageScene(),
                const SizedBox(height: 26),
                Text(
                  l.t('nothingYet'),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.56,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  l.t('emptyBlurb'),
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, height: 1.6, color: c.text3),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: 220,
                  child: PrimaryButton(
                    label: l.t('addExpense'),
                    icon: Icons.add,
                    onTap: () => AddEntrySheet.show(context),
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.lock_outline, size: 12, color: c.text5),
                    const SizedBox(width: 7),
                    Text(
                      l.t('worksOffline').toUpperCase(),
                      style: AppText.captionSmall.copyWith(color: c.text5),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// The village drawn at full strength, as artwork rather than watermark.
class _VillageScene extends StatelessWidget {
  const _VillageScene();

  /// The whole drawing lives inside one circle. The water used to be a
  /// pill laid across it, which stuck out past the curve on both sides
  /// and read as a bar rather than a river; it is clipped to the circle
  /// now, so the scene has an edge and the boat is inside it.
  static const double _size = 176;
  static const double _water = 54;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return SizedBox(
      width: 230,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          ClipOval(
            child: SizedBox(
              width: _size,
              height: _size,
              child: Stack(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [c.tintAmber, c.panel],
                      ),
                    ),
                    child: const SizedBox.expand(),
                  ),
                  Positioned(
                    top: 18,
                    right: 30,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: c.villageSun.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: _water,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(c.tintBlue, Colors.white, 0.16)!,
                            c.tintBlue.withValues(alpha: 0.72),
                          ],
                        ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          // House above the waterline, boat on it. Both sit in the outer
          // stack so the clip never trims them.
          Positioned(
            bottom: 150 / 2 + _size / 2 - _size + _water + 8,
            child: Icon(Icons.home_outlined, size: 44, color: c.inkAmber),
          ),
          Positioned(
            bottom: 150 / 2 + _size / 2 - _size + _water - 12,
            child: Icon(Icons.sailing_outlined, size: 21, color: c.inkBlue),
          ),
        ],
      ),
    );
  }
}
