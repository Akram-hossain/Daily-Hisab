import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../data/models.dart';
import '../../l10n/strings.dart';
import '../../theme/app_theme.dart';

const takaSign = '৳';

final _grouped = NumberFormat('#,##0');

/// '৳1,240' — and '৳১,২৪০' when the app is in Bangla.
String formatMoney(L l, Money m, {bool sign = false, bool symbol = true}) {
  final whole = (m.minor.abs() / 100).round();
  final body = _grouped.format(whole);
  final prefix = sign ? (m.minor < 0 ? '−' : '+') : (m.minor < 0 ? '−' : '');
  return l.digits('$prefix${symbol ? takaSign : ''}$body');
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
          takaSign,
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
