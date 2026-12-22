import 'package:intl/intl.dart';

import '../money/money.dart';

/// How the redesigned screens write an amount: whole rupees without ".00",
/// paise only when there are any. Display only — exports, notifications and
/// the home-screen widgets keep using [Money.format].
extension MoneyShow on Money {
  String show() => minor % 100 == 0
      ? NumberFormat.currency(
          locale: 'en_IN',
          symbol: '₹',
          decimalDigits: 0,
        ).format(major).replaceFirst('-', '−')
      : format(locale: 'en_IN').replaceFirst('-', '−');

  /// [show] with the digits hidden, for the masked balance.
  static const masked = '₹••••••';
}
