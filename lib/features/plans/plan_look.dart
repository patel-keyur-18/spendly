import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/money_text.dart';
import 'plan_math.dart';
import 'plan_repository.dart';

/// 790 → "7.9%", 725 → "7.25%".
String rateLabel(int bps) {
  final whole = bps ~/ 100, part = (bps % 100).toString().padLeft(2, '0');
  final trimmed = part.replaceFirst(RegExp(r'0+$'), '');
  return trimmed.isEmpty ? '$whole%' : '$whole.$trimmed%';
}

/// "5 January", with the year once it isn't this one.
String dayLabel(DateTime d) => DateFormat(
  d.year == DateTime.now().year ||
          d.difference(DateTime.now()).inDays.abs() < 300
      ? 'd MMMM'
      : 'd MMMM y',
).format(d);

String monthLabel(DateTime d) => DateFormat('MMMM y').format(d);

/// "In 13 days", "Tomorrow", "Today", "2 days late".
String daysUntil(DateTime day, DateTime now) {
  final n = dayOf(day).difference(dayOf(now)).inHours / 24;
  final days = n.round();
  return switch (days) {
    0 => 'Today',
    1 => 'Tomorrow',
    > 1 => 'In $days days',
    -1 => '1 day late',
    _ => '${-days} days late',
  };
}

/// 61 → "5 years 1 month".
String monthsLabel(int months) {
  final y = months ~/ 12, m = months % 12;
  String n(int v, String unit) => '$v $unit${v == 1 ? '' : 's'}';
  return [
    if (y > 0) n(y, 'year'),
    if (m > 0 || y == 0) n(m, 'month'),
  ].join(' ');
}

Money rupees(int minor) => Money.fromMinor(minor);

/// The months left on a loan if nothing changes. Empty without an EMI.
List<LoanMonth> loanAhead(
  AccountPlanRow plan,
  int owed, {
  int extra = 0,
  int interestSoFar = 0,
}) => plan.paymentMinor == null
    ? const []
    : projectLoan(
        owed: owed,
        bps: plan.bpsOn(plan.nextInterestDate ?? DateTime.now()),
        mode: plan.interestMode,
        payment: plan.paymentMinor! + extra,
        firstDue: plan.nextInterestDate ?? DateTime.now(),
        day: plan.interestDay,
        periodsPosted: plan.periodsPosted,
        yearBase: plan.yearBaseMinor,
        interestSoFar: interestSoFar,
      );

/// The two quiet lines on an account's card, for one that grows or is being
/// paid off by itself.
(String, String) planLines(
  AccountPlanRow plan, {
  required Money balance,
  required Money growth,
  DateTime? lastValued,
}) {
  final now = DateTime.now();
  final earned = Money.fromMinor(plan.earnedBeforeMinor) + growth;
  String gain() =>
      earned.minor < 0 ? 'Down ${earned.abs().show()}' : 'Up ${earned.show()}';
  return switch (plan.kind) {
    PlanKind.loan => () {
      final owed = -balance.minor;
      if (owed <= 0) return ('Paid off', 'Nothing left to pay');
      final ahead = loanAhead(plan, owed);
      final due = plan.nextPaymentDate;
      final rate = '${rateLabel(plan.bpsOn(now))} a year';
      return (
        ahead.isEmpty
            ? rate
            : ahead.length == 1
            ? '1 EMI left'
            : '${ahead.length} EMIs left',
        plan.paymentMinor == null || due == null
            ? 'Interest is added every month'
            : 'Next EMI ${rupees(plan.paymentMinor!).show()} on ${dayLabel(due)}',
      );
    }(),
    PlanKind.steady => (
      'Grows ${rateLabel(plan.bpsOn(now))} a year',
      '${earned.show()} earned so far',
    ),
    PlanKind.market => (
      lastValued == null
          ? 'Value not updated yet'
          : 'Value updated ${dayLabel(lastValued)}',
      gain(),
    ),
  };
}
