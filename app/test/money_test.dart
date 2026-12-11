import 'package:daily_hisab/data/models.dart';
import 'package:daily_hisab/l10n/strings.dart';
import 'package:daily_hisab/ui/widgets/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('money never drifts', () {
    // The reason money is an int: 0.1 + 0.2 != 0.3 in binary floating point.
    var total = Money.zero;
    for (var i = 0; i < 10; i++) {
      total = total + const Money(10);
    }
    expect(total.minor, 100);
  });

  test('formats with grouping', () {
    expect(formatMoney(const L(AppLang.en), const Money(124000)), '৳1,240');
  });

  test('formats in Bangla digits', () {
    expect(formatMoney(const L(AppLang.bn), const Money(124000)), '৳১,২৪০');
  });

  test('kept is income minus expense', () {
    const t = MonthTotals(income: Money(5200000), expense: Money(2486000));
    expect(t.kept.minor, 2714000);
    expect((t.keptRatio * 100).round(), 52);
  });

  test('budget line states', () {
    const over = BudgetLine(
      category: _cat,
      limit: const Money(700000),
      spent: const Money(795000),
    );
    const close = BudgetLine(
      category: _cat,
      limit: const Money(700000),
      spent: const Money(597000),
    );
    const fine = BudgetLine(
      category: _cat,
      limit: const Money(600000),
      spent: const Money(398000),
    );
    expect(over.isOver, isTrue);
    expect(close.isClose, isTrue);
    expect(fine.isOver || fine.isClose, isFalse);
  });
}

const _cat = Category(
  id: 1,
  key: 'eating_out',
  nameEn: 'Eating out',
  nameBn: 'বাইরে খাওয়া',
  kind: TxnKind.expense,
  icon: 'food',
  colorKey: 'amber',
  sortOrder: 0,
);
