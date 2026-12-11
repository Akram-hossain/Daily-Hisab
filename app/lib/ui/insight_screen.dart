import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/repo.dart';
import '../export/pdf_export.dart';
import '../l10n/strings.dart';
import '../theme/app_theme.dart';
import '../theme/palette.dart';
import 'widgets/charts.dart';
import 'widgets/money.dart';
import 'widgets/panel.dart';
import 'widgets/pressable.dart';
import 'widgets/shell.dart';

enum Period { week, month, year }

class InsightScreen extends StatefulWidget {
  const InsightScreen({super.key});

  @override
  State<InsightScreen> createState() => _InsightScreenState();
}

class _InsightScreenState extends State<InsightScreen> {
  Period _period = Period.month;

  (DateTime, DateTime) _window() {
    final repo = Repo.instance;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_period) {
      case Period.week:
        final start = today.subtract(Duration(days: today.weekday - 1));
        return (start, start.add(const Duration(days: 6)));
      case Period.month:
        final start = startOfMonth(today, repo.monthStartDay);
        return (start, endOfMonthWindow(start));
      case Period.year:
        return (DateTime(today.year), DateTime(today.year, 12, 31));
    }
  }

  Future<(List<CategorySlice>, List<int>, MonthTotals)> _load() async {
    final (from, to) = _window();
    final repo = Repo.instance;
    final slices = await repo.byCategory(from, to);
    final series = await repo.dailySeries(from, to);
    final totals = await repo.totalsBetween(from, to);
    return (slices, series, totals);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final now = DateTime.now();
    final (from, to) = _window();

    return AnimatedBuilder(
      animation: Repo.instance,
      builder: (context, _) =>
          FutureBuilder<(List<CategorySlice>, List<int>, MonthTotals)>(
        future: _load(),
        builder: (context, snap) {
          final slices = snap.data?.$1 ?? const <CategorySlice>[];
          final series = snap.data?.$2 ?? const <int>[];
          final totals = snap.data?.$3 ??
              const MonthTotals(income: Money.zero, expense: Money.zero);

          final colors = [
            c.inkAmber,
            c.inkJade,
            c.inkBlue,
            c.inkLilac,
            c.inkGrey,
          ];
          final top = slices.take(5).toList();
          final rest = slices.skip(5).fold<int>(0, (a, s) => a + s.total.minor);

          return ListView(
            padding: const EdgeInsets.only(bottom: 20),
            children: [
              ScreenHeader(
                caption: l.digits('${l.month(now.month)} ${now.year}'),
                title: l.t('insight'),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 28, 18, 0),
                child: _Segmented(
                  value: _period,
                  onChange: (p) => setState(() => _period = p),
                ),
              ),
              Panel(
                margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Caption(l.t('whereItWent'), accent: true, small: true),
                    const SizedBox(height: 16),
                    if (slices.isEmpty)
                      Text(
                        l.t('noEntries'),
                        style: AppText.body.copyWith(color: c.text3),
                      )
                    else
                      Row(
                        children: [
                          DonutChart(
                            values: [
                              ...top.map((s) => s.total.minor),
                              if (rest > 0) rest,
                            ],
                            colors: colors,
                            center: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  formatMoney(l, totals.expense, symbol: false),
                                  style: AppText.money.copyWith(fontSize: 16),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  l.t('taka').toUpperCase(),
                                  style: AppText.captionSmall
                                      .copyWith(fontSize: 8, color: c.text4),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 18),
                          Expanded(
                            child: Column(
                              children: [
                                for (var i = 0; i < top.length; i++)
                                  _Legend(
                                    color: colors[i % colors.length],
                                    label: l.isBn
                                        ? top[i].category.nameBn
                                        : top[i].category.nameEn,
                                    percent: totals.expense.minor == 0
                                        ? 0
                                        : top[i].total.minor /
                                            totals.expense.minor,
                                  ),
                                if (rest > 0)
                                  _Legend(
                                    color: colors[4],
                                    label: l.t('other'),
                                    percent: rest / totals.expense.minor,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              Panel(
                margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Caption(l.t('dayByDay'), accent: true, small: true),
                        const Spacer(),
                        Text(
                          '${l.t('avg')} ${formatMoney(l, _average(series))}',
                          style: AppText.body
                              .copyWith(fontSize: 10.5, color: c.text3),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DayBars(
                      values: series,
                      todayIndex: DateTime.now()
                          .difference(from)
                          .inDays
                          .clamp(0, series.isEmpty ? 0 : series.length - 1),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l.digits('${from.day} ${l.monthShort(from.month)}'),
                          style: AppText.captionSmall.copyWith(color: c.text5),
                        ),
                        Text(
                          l.digits('${to.day} ${l.monthShort(to.month)}'),
                          style: AppText.captionSmall.copyWith(color: c.text5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Panel(
                margin: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                padding: const EdgeInsets.all(18),
                radius: 22,
                sunken: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Caption(l.t('inVsOut'), small: true),
                        const Spacer(),
                        Text(
                          l.digits(
                            l.isBn
                                ? '${(totals.keptRatio * 100).round()}% জমেছে'
                                : 'You kept ${(totals.keptRatio * 100).round()}%',
                          ),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: c.jade,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    _InOutBar(
                      label: l.t('moneyIn'),
                      ratio: 1,
                      color: c.jade,
                      value: formatMoney(l, totals.income, symbol: false),
                    ),
                    const SizedBox(height: 9),
                    _InOutBar(
                      label: l.t('moneyOut'),
                      ratio: totals.income.minor == 0
                          ? 1
                          : totals.expense.minor / totals.income.minor,
                      color: c.amber,
                      value: formatMoney(l, totals.expense, symbol: false),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        // The report tab is where the month is already
                        // laid out; the button under it should hand you
                        // that same thing on paper, not a spreadsheet.
                        label: l.t('exportPdf'),
                        onTap: () => exportPdf(context, from: from, to: to),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Money _average(List<int> series) {
    if (series.isEmpty) return Money.zero;
    final sum = series.fold<int>(0, (a, b) => a + b);
    return Money((sum / series.length).round());
  }
}

class _Segmented extends StatelessWidget {
  const _Segmented({required this.value, required this.onChange});

  final Period value;
  final ValueChanged<Period> onChange;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    final labels = {
      Period.week: l.t('weekWord'),
      Period.month: l.t('monthWord'),
      Period.year: l.t('yearWord'),
    };

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: c.sunken2,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        children: [
          for (final p in Period.values)
            Expanded(
              child: Pressable(
                onTap: () => onChange(p),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p == value ? c.fill : Colors.transparent,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    labels[p]!,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight:
                          p == value ? FontWeight.w600 : FontWeight.w500,
                      color: p == value ? c.onFill : c.text3,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.color,
    required this.label,
    required this.percent,
  });

  final Color color;
  final String label;
  final double percent;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = context.l;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.text2),
            ),
          ),
          Text(
            l.digits('${(percent * 100).round()}%'),
            style: AppText.money.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _InOutBar extends StatelessWidget {
  const _InOutBar({
    required this.label,
    required this.ratio,
    required this.color,
    required this.value,
  });

  final String label;
  final double ratio;
  final Color color;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      children: [
        SizedBox(
          width: 38,
          child: Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.captionSmall.copyWith(fontSize: 8.5, color: c.text4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: Track(ratio: ratio, color: color, height: 6)),
        const SizedBox(width: 10),
        SizedBox(
          width: 52,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppText.money.copyWith(fontSize: 11.5),
          ),
        ),
      ],
    );
  }
}
