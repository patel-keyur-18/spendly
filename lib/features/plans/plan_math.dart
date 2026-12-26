import 'dart:math' as math;

import '../../core/db/database.dart';

/// Interest, EMIs and growth, worked out without a database or a clock.
/// Everything is whole minor units; interest and EMIs are rounded to a whole
/// rupee, as banks do.

/// One dated change to an account's balance.
typedef Movement = ({DateTime date, int delta});

DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime monthOf(DateTime d) => DateTime(d.year, d.month);

/// [day] in the month [months] after [month], held to that month's length.
DateTime onDay(DateTime month, int day, [int months = 0]) {
  final last = DateTime(month.year, month.month + months + 1, 0).day;
  return DateTime(month.year, month.month + months, math.min(day, last));
}

/// The first [day]-of-the-month strictly after [today].
DateTime nextOnDay(DateTime today, int day) {
  final here = onDay(today, day);
  return here.isAfter(dayOf(today)) ? here : onDay(today, day, 1);
}

/// The first [day]-of-the-month from [today] on, today included: something
/// set up on its own day begins that same day.
DateTime firstOnDay(DateTime today, int day) {
  final here = onDay(today, day);
  return here.isBefore(dayOf(today)) ? onDay(today, day, 1) : here;
}

/// The payment after the one on [due], every [every] months on [day]. Null
/// for a single payment, or once [until] has passed.
DateTime? nextPaymentAfter(
  DateTime due, {
  required int day,
  required int every,
  DateTime? until,
}) {
  if (every <= 0) return null;
  final next = onDay(due, day, every);
  return until != null && next.isAfter(until) ? null : next;
}

/// Every payment from [from] to [until], both included.
List<DateTime> paymentDays(
  DateTime from, {
  required int day,
  required int every,
  required DateTime until,
}) {
  final out = <DateTime>[];
  DateTime? d = from;
  while (d != null && !d.isAfter(until) && out.length < 1200) {
    out.add(d);
    d = nextPaymentAfter(d, day: day, every: every, until: until);
  }
  return out;
}

// ---- Rates

typedef RateFrom = ({DateTime from, int bps});

/// Reads `AccountPlans.rates`: `2026-04-01:710;2027-01-01:700`.
List<RateFrom> parseRates(String text) => [
  for (final part in text.split(';'))
    if (part.contains(':'))
      (
        from: DateTime.parse(part.split(':').first),
        bps: int.parse(part.split(':').last),
      ),
];

String formatRates(List<RateFrom> rates) => [
  for (final r in rates)
    '${r.from.toIso8601String().split('T').first}:${r.bps}',
].join(';');

/// The rate in force on [day]; the first one also covers anything before it.
int rateOn(List<RateFrom> rates, DateTime day) {
  if (rates.isEmpty) return 0;
  var bps = rates.first.bps;
  for (final r in rates) {
    if (!r.from.isAfter(day)) bps = r.bps;
  }
  return bps;
}

/// [rates] with [bps] in force from [from] on. Later entries are dropped: the
/// newest answer wins.
List<RateFrom> withRate(List<RateFrom> rates, DateTime from, int bps) => [
  for (final r in rates)
    if (r.from.isBefore(from)) r,
  (from: from, bps: bps),
];

// ---- Interest

/// Balance × rate, summed over months, as whole rupees of interest.
/// Units: minor × basis points; a year is 12 of them.
int rupeesOfInterest(int minorBps) =>
    minorBps <= 0 ? 0 : (minorBps + 6000000) ~/ 12000000 * 100;

/// One month's interest on [minor] at a yearly [bps].
int monthInterest(int minor, int bps) => rupeesOfInterest(minor * bps);

/// The even monthly payment that clears [principal] in [months].
int emiFor(int principal, int bps, int months) {
  if (principal <= 0 || months <= 0) return 0;
  final i = bps / 120000;
  final emi = i == 0
      ? principal / months
      : principal * i / (1 - math.pow(1 + i, -months));
  return (emi / 100).round() * 100;
}

/// One month of a loan: what was added, what came off, what is left.
typedef LoanMonth = ({
  DateTime date,
  int interest,
  int paid,
  int left,
  int interestSoFar,
});

/// The months ahead, until nothing is owed. Empty when nothing is owed or
/// paid, or when the payment doesn't even cover the interest ([neverEnds]).
List<LoanMonth> projectLoan({
  required int owed,
  required int bps,
  required InterestMode mode,
  required int payment,
  required DateTime firstDue,
  required int day,
  int periodsPosted = 0,
  int yearBase = 0,
  int interestSoFar = 0,
}) {
  final out = <LoanMonth>[];
  if (owed <= 0 || neverEnds(owed: owed, bps: bps, payment: payment)) {
    return out;
  }
  var left = owed, base = yearBase, total = interestSoFar;
  for (var k = 0; left > 0 && k < 600; k++) {
    if ((periodsPosted + k) % 12 == 0 || base == 0) base = left;
    final interest = monthInterest(
      mode == InterestMode.fixedYear ? base : left,
      bps,
    );
    final paid = math.min(payment, left + interest);
    left += interest - paid;
    total += interest;
    out.add((
      date: onDay(firstDue, day, k),
      interest: interest,
      paid: paid,
      left: left,
      interestSoFar: total,
    ));
  }
  return out;
}

/// Whether [payment] is too small to ever clear [owed].
bool neverEnds({required int owed, required int bps, required int payment}) =>
    payment <= monthInterest(owed, bps);

// ---- Balances over time

/// Balance at the end of [day].
int balanceOn(int opening, List<Movement> moves, DateTime day) {
  final end = dayOf(day).add(const Duration(days: 1));
  // DateTime arithmetic can land an hour off across a clock change.
  final limit = DateTime(end.year, end.month, end.day);
  var sum = opening;
  for (final m in moves) {
    if (m.date.isBefore(limit)) sum += m.delta;
  }
  return sum;
}

/// The lowest end-of-day balance from [from] to [to].
int lowestBetween(
  int opening,
  List<Movement> moves,
  DateTime from,
  DateTime to,
) {
  var low = balanceOn(opening, moves, from);
  final days = <DateTime>{
    for (final m in moves)
      if (dayOf(m.date).isAfter(from) && !dayOf(m.date).isAfter(to))
        dayOf(m.date),
  };
  for (final d in days) {
    low = math.min(low, balanceOn(opening, moves, d));
  }
  return low;
}

/// Money added by this day of the month earns that month's interest, the rule
/// PPF uses.
const countsByDay = 5;

/// Interest (minor × bps) earned over the months from [from] to the month of
/// [until], looking no further than [until] itself. A month counts once its
/// 5th has passed, on the lowest balance held after that.
int steadyInterest({
  required int opening,
  required List<Movement> moves,
  required List<RateFrom> rates,
  required DateTime from,
  required DateTime until,
}) {
  var sum = 0;
  for (
    var m = monthOf(from);
    !m.isAfter(monthOf(until));
    m = DateTime(m.year, m.month + 1)
  ) {
    final monthEnd = DateTime(m.year, m.month + 1, 0);
    final to = monthEnd.isBefore(until) ? monthEnd : dayOf(until);
    final counted = DateTime(m.year, m.month, countsByDay);
    if (counted.isAfter(to)) continue;
    sum +=
        math.max(0, lowestBetween(opening, moves, counted, to)) *
        rateOn(rates, to);
  }
  return sum;
}

/// What the next interest entry should come to: what has built up by [now],
/// plus the months still to come if nothing changes but the monthly
/// [deposit].
int expectedInterest({
  required int opening,
  required List<Movement> moves,
  required List<RateFrom> rates,
  required DateTime from,
  required DateTime now,
  required DateTime due,
  int deposit = 0,
}) {
  if (!due.isAfter(dayOf(now))) {
    return rupeesOfInterest(
      steadyInterest(
        opening: opening,
        moves: moves,
        rates: rates,
        from: from,
        until: due,
      ),
    );
  }
  var sum = steadyInterest(
    opening: opening,
    moves: moves,
    rates: rates,
    from: from,
    until: now,
  );
  var held = balanceOn(opening, moves, now);
  var m = now.day >= countsByDay
      ? DateTime(now.year, now.month + 1)
      : monthOf(now);
  if (m.isBefore(monthOf(from))) m = monthOf(from);
  for (; !m.isAfter(monthOf(due)); m = DateTime(m.year, m.month + 1)) {
    held += deposit;
    sum += math.max(0, held) * rateOn(rates, m);
  }
  return rupeesOfInterest(sum);
}

/// The first interest day after [today] for interest added every [every]
/// months: month end each month, quarter end, or [yearDay] once a year.
DateTime nextCredit(
  DateTime today, {
  required int every,
  required int day,
  int yearMonth = 3,
}) {
  if (every == 1) return nextOnDay(today, day);
  if (every == 3) {
    for (var k = 0; ; k++) {
      final d = onDay(monthOf(today), day, k);
      if (d.month % 3 == 0 && d.isAfter(dayOf(today))) return d;
    }
  }
  final here = onDay(DateTime(today.year, yearMonth), day);
  return here.isAfter(dayOf(today))
      ? here
      : onDay(DateTime(today.year + 1, yearMonth), day);
}

/// [value] grown at a yearly [bps] for the days between, for display only.
int estimateOf(int value, int bps, DateTime from, DateTime now) {
  final days = dayOf(now).difference(dayOf(from)).inDays;
  if (days <= 0) return value;
  return value + (value * bps * days / 3650000 / 100).round() * 100;
}
