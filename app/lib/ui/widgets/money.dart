import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../app_state.dart';
import '../../data/models.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';

/// What the app counts in. Only the symbol changes: the amounts are
/// stored as plain minor units and never converted, because this is a
/// ledger of what you spent, not a currency exchange — switching the
/// setting re-labels the figures, it does not re-value them.
enum Currency {
  bdt('৳', 'BDT', 'Taka', 'টাকা'),
  usd(r'$', 'USD', 'Dollar', 'ডলার'),
  eur('€', 'EUR', 'Euro', 'ইউরো');

  const Currency(this.symbol, this.code, this.nameEn, this.nameBn);

  final String symbol;
  final String code;
  final String nameEn;
  final String nameBn;

  String label(bool bn) => '$symbol ${bn ? nameBn : code}';

  static Currency fromName(String? name) => values.firstWhere(
        (v) => v.name == name,
        orElse: () => Currency.bdt,
      );
}

/// The symbol in force. A getter, not a constant: it follows the
/// setting, and every figure in the app is drawn through it.
String get moneySign => AppSettings.instance.currency.symbol;

final _grouped = NumberFormat('#,##0');

/// '৳1,240' — and '৳১,২৪০' when the app is in Bangla.
String formatMoney(L l, Money m, {bool sign = false, bool symbol = true}) {
  final whole = (m.minor.abs() / 100).round();
  final body = _grouped.format(whole);
  final prefix = sign ? (m.minor < 0 ? '−' : '+') : (m.minor < 0 ? '−' : '');
  return l.digits('$prefix${symbol ? moneySign : ''}$body');
}

/// The big figure that owns a screen.
class BigMoney extends StatelessWidget {
  const BigMoney(this.amount, {super.key, this.color, this.fontSize});

  final Money amount;
  final Color? color;
  final double? fontSize;

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final style = AppText.bigMoney.copyWith(
      color: color ?? Theme.of(context).textTheme.bodyLarge?.color,
      fontSize: fontSize,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          moneySign,
          style: style.copyWith(
            fontSize: (fontSize ?? 48) * 0.44,
            fontWeight: FontWeight.w500,
            color: (color ?? style.color)?.withValues(alpha: 0.55),
            letterSpacing: 0,
          ),
        ),
        const SizedBox(width: 8),
        Text(formatMoney(l, amount, symbol: false), style: style),
      ],
    );
  }
}
