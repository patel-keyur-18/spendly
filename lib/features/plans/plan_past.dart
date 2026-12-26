import 'dart:math' as math;

import '../../core/db/database.dart';
import 'plan_math.dart';

/// The months before Spendly knew about a loan or an investment, worked out
/// without a database or a clock.
///
/// Today's balance is what the user knows best, so it is the fixed end: the
/// months in between are filled in, and whatever they can't explain is either
/// kept as one correction or accepted as today's new figure.

/// What the user (or an earlier visit) says about one month. Null means "work
/// it out"; a [worth] of -1 means "not known" where there used to be a value.
///
/// A date stays within its month. It says when something happened, never how
/// much it came to.
class PastEdit {
  const PastEdit({
    this.paid,
    this.paidOn,
    this.interest,
    this.interestOn,
    this.worth,
    this.worthOn,
  });

  final int? paid;
  final DateTime? paidOn;
  final int? interest;
  final DateTime? interestOn;
  final int? worth;
  final DateTime? worthOn;

  /// Whether an amount was typed, not only a date.
  bool get hasAmount => paid != null || interest != null || worth != null;

  PastEdit withPaid(int? amount, DateTime? on) => PastEdit(
    paid: amount,
    paidOn: on,
    interest: interest,
    interestOn: interestOn,
    worth: worth,
    worthOn: worthOn,
  );

  PastEdit withInterest(int? amount, DateTime? on) => PastEdit(
    paid: paid,
    paidOn: paidOn,
    interest: amount,
    interestOn: on,
    worth: worth,
    worthOn: worthOn,
  );

  PastEdit withWorth(int? amount, DateTime? on) => PastEdit(
    paid: paid,
    paidOn: paidOn,
    interest: interest,
    interestOn: interestOn,
    worth: amount,
    worthOn: on,
  );

  Object get _key => (paid, paidOn, interest, interestOn, worth, worthOn);

  @override
  bool operator ==(Object other) => other is PastEdit && other._key == _key;

  @override
  int get hashCode => _key.hashCode;

  @override
  String toString() => 'PastEdit$_key';
}

const noEdit = PastEdit();

/// Entries this feature makes carry these times, so they can be told apart
/// from what the user logged on the same day.
DateTime pastPaymentTime(DateTime day) =>
    DateTime(day.year, day.month, day.day, 9, 1);
DateTime pastInterestTime(DateTime day) =>
    DateTime(day.year, day.month, day.day, 9);
DateTime pastValueTime(DateTime day) =>
    DateTime(day.year, day.month, day.day, 20);

class PastInput {
  const PastInput({
    required this.kind,
    required this.mode,
    required this.rates,
    required this.first,
    required this.payment,
    required this.payDay,
    this.payEvery = 1,
    this.payUntil,
    required this.interestDay,
    required this.everyMonths,
    required this.nextInterest,
    required this.nextPayment,
    required this.today,
    required this.opening,
    required this.target,
    required this.moves,
    required this.edits,
    required this.known,
  });

  final PlanKind kind;
  final InterestMode mode;
  final List<RateFrom> rates;

  /// First month there is anything for: a loan's first EMI, an investment's
  /// first deposit.
  final DateTime first;

  /// The usual payment, the day it falls on, and how many months apart they
  /// are (0 for only one), up to [payUntil].
  final int payment;
  final int payDay;
  final int payEvery;
  final DateTime? payUntil;

  /// When interest lands: this day, every so many months, counted back from
  /// the next one that is due.
  final int interestDay;
  final int everyMonths;
  final DateTime? nextInterest;

  /// A payment from here on is still waiting to be made.
  final DateTime? nextPayment;
  final DateTime today;

  /// The balance before [first], signed. Null works it out from [target].
  final int? opening;

  /// The balance today, signed.
  final int target;

  /// Everything else that ever moved the balance: what the user logged.
  final List<Movement> moves;
  final Map<DateTime, PastEdit> edits;

  /// What a market investment was known to be worth, and when.
  final List<({DateTime date, int worth})> known;

  /// Whether a payment belongs to [month] at all.
  bool paysIn(DateTime month) {
    final after = (month.year - first.year) * 12 + month.month - first.month;
    if (payUntil != null && month.isAfter(monthOf(payUntil!))) return false;
    return payEvery <= 0 ? after == 0 : after % payEvery == 0;
  }

  PastInput copyWith({
    DateTime? today,
    int? opening,
    Map<DateTime, PastEdit>? edits,
    List<({DateTime date, int worth})>? known,
  }) => PastInput(
    kind: kind,
    mode: mode,
    rates: rates,
    first: first,
    payment: payment,
    payDay: payDay,
    payEvery: payEvery,
    payUntil: payUntil,
    interestDay: interestDay,
    everyMonths: everyMonths,
    nextInterest: nextInterest,
    nextPayment: nextPayment,
    today: today ?? this.today,
    opening: opening ?? this.opening,
    target: target,
    moves: moves,
    edits: edits ?? this.edits,
    known: known ?? this.known,
  );
}

typedef PastMonth = ({
  DateTime month,

  /// Null when no payment day has come up in this month yet.
  DateTime? payOn,
  int paid,

  /// What the user logged this month themselves. Nothing is added on top.
  int logged,

  /// Null when no interest lands in this month.
  DateTime? interestOn,

  /// Always positive.
  int interest,

  /// The last value known in this month (market investments).
  int? worth,
  DateTime? worthOn,

  /// The balance at the end of the month, signed.
  int left,
});

typedef Past = ({
  int opening,
  List<PastMonth> months,
  List<Movement> payments,
  List<Movement> interest,
  List<Movement> values,

  /// What today's balance would be without any correction.
  int comesTo,

  /// Where a correction would go.
  DateTime correctOn,

  /// For the interest of the months ahead.
  int periods,
  int yearBase,
});

/// The months from [PastInput.first] to today.
List<DateTime> _monthsOf(PastInput p) => [
  for (
    var m = monthOf(p.first);
    !m.isAfter(monthOf(p.today));
    m = DateTime(m.year, m.month + 1)
  )
    m,
];

/// Days interest landed on, from the first month to today.
Map<DateTime, DateTime> _interestDays(PastInput p) {
  final next = p.nextInterest;
  if (next == null || p.kind == PlanKind.market || p.kind == PlanKind.payout) {
    return const {};
  }
  final out = <DateTime, DateTime>{};
  for (var k = p.everyMonths; k < 1200; k += p.everyMonths) {
    final d = onDay(monthOf(next), p.interestDay, -k);
    if (d.isBefore(monthOf(p.first))) break;
    // It may be known to have landed before its usual day.
    if (!d.isAfter(p.today) || p.edits[monthOf(d)]?.interestOn != null) {
      out[monthOf(d)] = d;
    }
  }
  return out;
}

int _sum(Iterable<Movement> moves) => moves.fold(0, (s, m) => s + m.delta);

Past _run(PastInput p, int opening) {
  final loan = p.kind == PlanKind.loan;
  final interestDays = _interestDays(p);
  final payments = <Movement>[], interest = <Movement>[];
  final all = [...p.moves];
  final recorded = <DateTime, int>{};
  for (final m in p.moves) {
    if (m.delta <= 0) continue;
    recorded[monthOf(m.date)] = (recorded[monthOf(m.date)] ?? 0) + m.delta;
  }
  var periods = 0, base = 0;
  var from = monthOf(p.first);
  final rows =
      <
        ({
          DateTime month,
          DateTime? payOn,
          int paid,
          int logged,
          DateTime? interestOn,
          int interest,
        })
      >[];

  for (final month in _monthsOf(p)) {
    final edit = p.edits[month] ?? noEdit;
    final due = interestDays[month];

    // Recorded by hand in a month that has none of its own.
    final extra = due == null && edit.interest != null ? edit.interestOn : null;

    int addInterest() {
      final int auto;
      if (due == null) {
        if (extra == null) return 0;
        auto = 0;
      } else if (loan) {
        final before = DateTime(due.year, due.month, due.day - 1);
        final owed = math.max(0, -balanceOn(opening, all, before));
        if (periods % 12 == 0 || base == 0) base = owed;
        periods++;
        auto = monthInterest(
          p.mode == InterestMode.fixedYear && owed > 0 ? base : owed,
          rateOn(p.rates, due),
        );
      } else {
        periods++;
        auto = rupeesOfInterest(
          steadyInterest(
            opening: opening,
            moves: all,
            rates: p.rates,
            from: from,
            until: due,
          ),
        );
        from = DateTime(due.year, due.month + 1);
      }
      final amount = edit.interest ?? auto;
      if (amount > 0) {
        final m = (
          date: pastInterestTime(edit.interestOn ?? due!),
          delta: loan ? -amount : amount,
        );
        interest.add(m);
        all.add(m);
      }
      return amount;
    }

    final payDay = onDay(month, p.payDay);
    final payable =
        // Known to have been made, whatever the usual days say.
        edit.paidOn != null ||
        p.paysIn(month) &&
            !payDay.isAfter(p.today) &&
            (p.nextPayment == null || payDay.isBefore(dayOf(p.nextPayment!))) &&
            // A loan's payment goes with its interest.
            (!loan || due != null);
    final logged = recorded[month] ?? 0;
    int pay() {
      if (!payable) return 0;
      var amount = edit.paid ?? (logged > 0 ? 0 : p.payment);
      if (loan) {
        amount = math.min(
          amount,
          // The whole month: its interest is owed too, whichever came first.
          math.max(
            0,
            -balanceOn(opening, all, DateTime(month.year, month.month + 1, 0)),
          ),
        );
      }
      if (amount > 0) {
        final m = (date: pastPaymentTime(edit.paidOn ?? payDay), delta: amount);
        payments.add(m);
        all.add(m);
      }
      return amount;
    }

    final int added, paid;
    // On the same day interest goes first, so an EMI pays that month's. The
    // usual days decide, so moving a date never changes an amount.
    if (due != null && !due.isAfter(payDay)) {
      added = addInterest();
      paid = pay();
    } else {
      paid = pay();
      added = addInterest();
    }
    rows.add((
      month: month,
      payOn: payable ? edit.paidOn ?? payDay : null,
      paid: paid,
      logged: logged,
      interestOn: due == null ? extra : edit.interestOn ?? due,
      interest: added,
    ));
  }

  // A market investment moves by what it was found to be worth.
  final values = <Movement>[];
  final worths = <DateTime, ({DateTime date, int worth})>{};
  if (p.kind == PlanKind.market) {
    final typed = {
      for (final MapEntry(key: m, value: e) in p.edits.entries)
        if (e.worth != null) m: e.worth!,
    };
    DateTime endOf(DateTime m) {
      final end = DateTime(m.year, m.month + 1, 0);
      return pastValueTime(end.isAfter(p.today) ? p.today : end);
    }

    final points = [
      for (final k in p.known)
        if (!typed.containsKey(monthOf(k.date))) k,
      for (final MapEntry(key: m, value: w) in typed.entries)
        if (w >= 0 && !m.isBefore(monthOf(p.first)))
          (
            date: switch (p.edits[m]!.worthOn) {
              null => endOf(m),
              final on => pastValueTime(on),
            },
            worth: w,
          ),
    ]..sort((a, b) => a.date.compareTo(b.date));
    var grown = 0;
    for (final point in points) {
      final held =
          opening + grown + _sum(all.where((m) => !m.date.isAfter(point.date)));
      final delta = point.worth - held;
      grown += delta;
      worths[monthOf(point.date)] = point;
      if (delta != 0) values.add((date: point.date, delta: delta));
    }
    all.addAll(values);
  }

  final last = [...payments, ...interest, ...values].fold<DateTime?>(
    null,
    (a, m) => a == null || m.date.isAfter(a) ? m.date : a,
  );
  return (
    opening: opening,
    months: [
      for (final r in rows)
        (
          month: r.month,
          payOn: r.payOn,
          paid: r.paid,
          logged: r.logged,
          interestOn: r.interestOn,
          interest: r.interest,
          worth: worths[r.month]?.worth,
          worthOn: worths[r.month]?.date,
          left: balanceOn(
            opening,
            all,
            DateTime(r.month.year, r.month.month + 1, 0),
          ),
        ),
    ],
    payments: payments,
    interest: interest,
    values: values,
    comesTo: opening + _sum(all),
    correctOn: last == null
        ? pastValueTime(p.today)
        : last.add(const Duration(minutes: 1)),
    periods: periods,
    yearBase: base,
  );
}

/// A gap this small is only rounding, not something to ask about.
const pastRounding = 5000;

/// Fills in the months. With no opening given, a loan or steady account is
/// worked backwards from today, so that everything adds up by itself; a
/// market investment starts from nothing, since growth explains the rest.
Past fillPast(PastInput p) {
  if (p.opening != null) return _run(p, p.opening!);
  if (p.kind == PlanKind.market) return _run(p, 0);

  final loan = p.kind == PlanKind.loan;
  // A loan can't have started below nothing owed, nor savings below nothing.
  int hold(int v) => loan ? math.min(0, v) : math.max(0, v);

  // Begins from "every payment came straight off", which is always at least
  // what was borrowed, so no payment is cut short along the way.
  var a = !loan
      ? hold(p.target)
      : hold(
          p.target -
              p.payment * _monthsOf(p).length -
              p.edits.values.fold<int>(0, (s, e) => s + (e.paid ?? 0)) -
              _sum(p.moves.where((m) => m.delta > 0)),
        );
  var best = _run(p, a);
  var fa = best.comesTo;
  var b = hold(a + p.target - fa);
  // Interest is rounded to a rupee every time, so over many years the last
  // few paise can be out of reach; the nearest is kept.
  // Openings known to come out below and above today's figure. The answer lies
  // between, which matters near nothing owed, where a last payment is cut
  // short and one step can jump right past it.
  int? low, high;
  void bracket(int at, int came) {
    if (came < p.target) low = low == null ? at : math.max(low!, at);
    if (came > p.target) high = high == null ? at : math.min(high!, at);
  }

  bracket(a, fa);
  for (var i = 0; i < 40 && fa != p.target && b != a; i++) {
    final past = _run(p, b);
    final fb = past.comesTo;
    if ((p.target - fb).abs() < (p.target - best.comesTo).abs()) best = past;
    bracket(b, fb);
    if (low != null && high != null && high! - low! <= 1) break;
    final slope = (fb - fa) / (b - a);
    final step = slope.abs() < 0.05
        ? (p.target - fb).toDouble()
        : (p.target - fb) / slope;
    var next = hold(b + (step.abs() < 1 ? step.sign : step).round());
    if (low != null && high != null && (next <= low! || next >= high!)) {
      next = (low! + high!) ~/ 2;
    }
    a = b;
    fa = fb;
    b = next;
  }
  return _even(p, best);
}

/// Takes the paise, then the last rupee or two, out of a worked-out opening:
/// whole-rupee interest skips some totals, so what is left goes into the last
/// month's interest rather than a correction nobody would understand.
Past _even(PastInput p, Past past) {
  var best = past;
  final paise = (past.comesTo - p.target) % 100;
  if (paise != 0) {
    final near = [
      for (final by in [-paise, 100 - paise]) _run(p, past.opening + by),
    ].where((c) => (c.comesTo - p.target) % 100 == 0);
    for (final (i, c) in near.indexed) {
      if (i == 0 ||
          (c.comesTo - p.target).abs() < (best.comesTo - p.target).abs()) {
        best = c;
      }
    }
  }
  final gap = p.target - best.comesTo;
  final at = best.months.lastIndexWhere(
    (m) => m.interest > 0 && p.edits[m.month]?.interest == null,
  );
  if (gap == 0 || gap.abs() >= pastRounding || at < 0) return best;
  final month = best.months[at];
  final more = month.interest + (p.kind == PlanKind.loan ? -gap : gap);
  if (more <= 0) return best;
  // As if it had been typed, so every balance after it follows.
  return _run(
    p.copyWith(
      edits: {
        ...p.edits,
        month.month: (p.edits[month.month] ?? noEdit).withInterest(
          more,
          p.edits[month.month]?.interestOn,
        ),
      },
    ),
    best.opening,
  );
}

/// Turns what is already in the account into edits: only the months that
/// differ from what would be worked out anyway, so changing the rate or the
/// EMI still moves all the others. [paidOn] and [interestOn] are the days
/// those amounts are really on.
///
/// A month after [knownFrom] with nothing in it was left empty on purpose.
Map<DateTime, PastEdit> readPast(
  PastInput p, {
  required Map<DateTime, int> paid,
  required Map<DateTime, int> interest,
  required DateTime knownFrom,
  Map<DateTime, DateTime> paidOn = const {},
  Map<DateTime, DateTime> interestOn = const {},
}) {
  final edits = <DateTime, PastEdit>{};
  final lastInterest = _interestDays(
    p,
  ).keys.fold<DateTime?>(null, (a, m) => a == null || m.isAfter(a) ? m : a);
  // Each month depends on the ones before it, so they are settled in order.
  for (final month in _monthsOf(p)) {
    final end = DateTime(month.year, month.month + 1, 0);
    PastMonth settle() => _run(
      p.copyWith(
        // No need to look past the month being settled.
        today: end.isAfter(p.today) ? p.today : end,
        opening: p.opening ?? 0,
        edits: edits,
        known: const [],
      ),
      p.opening ?? 0,
    ).months.last;
    var row = settle();
    // Something already in where nothing is expected: earlier than its usual
    // day, or in a month that has none.
    final paidEarly = row.payOn == null && paidOn[month] != null;
    final interestEarly = row.interestOn == null && interestOn[month] != null;
    final early = PastEdit(
      paid: paidEarly ? paid[month] : null,
      paidOn: paidEarly ? paidOn[month] : null,
      interest: interestEarly ? interest[month] : null,
      interestOn: interestEarly ? interestOn[month] : null,
    );
    if (early != noEdit) {
      edits[month] = early;
      row = settle();
      edits.remove(month);
    }
    int? differs(int? had, int auto, DateTime? on, {bool loose = false}) {
      if (on == null) return null;
      // See [_even].
      if (loose && had != null && (had - auto).abs() < 1000) return null;
      if (had == null) return on.isAfter(knownFrom) && auto != 0 ? 0 : null;
      return had == auto ? null : had;
    }

    DateTime? moved(DateTime? had, DateTime? usual, DateTime? early) =>
        early ??
        (had == null || usual == null || dayOf(had) == dayOf(usual)
            ? null
            : dayOf(had));

    final e = PastEdit(
      paid: early.paid ?? differs(paid[month], row.paid, row.payOn),
      paidOn: moved(paidOn[month], row.payOn, early.paidOn),
      interest:
          early.interest ??
          differs(
            interest[month],
            row.interest,
            row.interestOn,
            loose: month == lastInterest,
          ),
      interestOn: moved(interestOn[month], row.interestOn, early.interestOn),
    );
    if (e != noEdit) edits[month] = e;
  }
  return edits;
}
