import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/fx.dart';
import '../../core/money/fx_rate_service.dart' show homeCurrencyCode;
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';

/// The icon chosen for an event. One made before they could be chosen gets a
/// guess: a plane when it is paid in another currency, otherwise from its
/// name.
IconData tripIcon(TagRow t) => iconForEmoji(eventEmoji(t))!;

String eventEmoji(TagRow t) {
  if (t.icon != null && iconForEmoji(t.icon!) != null) return t.icon!;
  if (t.isTravel) return '✈️';
  final s = t.name.toLowerCase();
  bool has(List<String> words) => words.any(s.contains);
  if (has(['wedding', 'diwali', 'party', 'birthday', 'festival'])) return '🎉';
  if (has(['beach', 'goa', 'island', 'maldives', 'bali'])) return '🏖️';
  if (has(['hospital', 'surgery', 'operation'])) return '🏥';
  if (has(['renovation', 'kitchen', 'makeover', 'repair'])) return '🏗️';
  return '🧳';
}

/// A pale colour would leave white text unreadable, so deepen those.
Color eventColor(int value) {
  final color = Color(value);
  return color.computeLuminance() > 0.26
      ? Color.lerp(color, Colors.black, 0.32)!
      : color;
}

Gradient eventGradient(Color color, {double angle = 120}) => AngleGradient(
  angle,
  colors: [color, Color.lerp(UiPalette.pink, color, 0.7)!],
);

/// Whether an event is happening now: begun, and not past its last day. One
/// with no dates at all counts for as long as it is being used, a month from
/// its latest expense (or from when it was made).
bool eventIsOn(TagRow t, DateTime now, {DateTime? lastExpense}) {
  final today = DateUtils.dateOnly(now);
  if (t.tripEndDate != null) {
    return !today.isAfter(DateUtils.dateOnly(t.tripEndDate!));
  }
  if (t.tripStartDate != null) return true;
  final last = lastExpense ?? t.createdAt;
  return today.difference(DateUtils.dateOnly(last)).inDays <= 30;
}

/// "8 to 13 August", "Since 2 December", "From 4 January", or null when the
/// event has no dates.
String? tripDates(TagRow t) {
  final start = t.tripStartDate, end = t.tripEndDate;
  if (start == null) return null;
  if (end != null) return dateSpan(start, end);
  final now = DateTime.now();
  final day = DateFormat(
    start.year == now.year ? 'd MMMM' : 'd MMMM y',
  ).format(start);
  return start.isAfter(now) ? 'From $day' : 'Since $day';
}

/// "13 August", "8 to 13 August", "28 August to 3 September", with the year
/// once it isn't this one.
String dateSpan(DateTime a, DateTime b) {
  final now = DateTime.now().year;
  final full = DateFormat(b.year == now ? 'd MMMM' : 'd MMMM y');
  if (DateUtils.isSameDay(a, b)) return full.format(b);
  if (a.year == b.year && a.month == b.month) {
    return '${a.day} to ${full.format(b)}';
  }
  final from = DateFormat(a.year == b.year ? 'd MMMM' : 'd MMMM y');
  return '${from.format(a)} to ${full.format(b)}';
}

/// What was actually paid in the local currency, and the average rate that
/// came to. Both come from the expenses themselves — `sum(home) /
/// sum(foreign)` — so a rate edited half way shows up honestly as a blend.
/// Null when nothing was paid abroad.
({String amount, String rate})? spentAbroad(
  TagRow tag,
  Iterable<ExpenseRow> expenses,
) {
  if (!tag.isTravel) return null;
  var fxMinor = 0, homeMinor = 0;
  for (final e in expenses) {
    if (e.fxCurrency != tag.fxCurrency || e.fxAmountMinor == null) continue;
    fxMinor += e.fxAmountMinor!;
    homeMinor += e.amountMinor;
  }
  if (fxMinor == 0) return null;
  // To four places: the exact blend runs to six, which reads as noise.
  final rate = rateToString(
    (averageRateMicros(homeMinor, fxMinor)! / 100).round() * 100,
  );
  return (
    amount: Money.fromMinor(
      fxMinor,
    ).formatAs(tag.fxCurrency!).replaceFirst(RegExp(r'\.00$'), ''),
    rate: '1 ${tag.fxCurrency} = $rate $homeCurrencyCode',
  );
}
