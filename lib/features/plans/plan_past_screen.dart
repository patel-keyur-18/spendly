import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import 'entry_sheet.dart';
import 'month_picker.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_past.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// Opens the months before today for a loan or investment.
Future<void> openPlanPast(
  BuildContext context,
  AccountRow account, {
  bool replace = false,
}) {
  final route = MaterialPageRoute<void>(
    builder: (_) => PlanPastScreen(account: account),
  );
  final navigator = Navigator.of(context);
  return replace
      ? navigator.pushReplacement<void, void>(route)
      : navigator.push<void>(route);
}

/// The way in from both setup forms: a switch while the plan is new, since it
/// has to be saved first, and a row that opens them after that.
class EarlierMonths extends StatelessWidget {
  const EarlierMonths({
    super.key,
    required this.account,
    required this.isNew,
    required this.value,
    required this.onChanged,
  });

  final AccountRow account;
  final bool isNew;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => UiSettingsCard(
    children: [
      isNew
          ? UiSwitchRow(
              title: 'It started before today',
              subtitle: 'Add the earlier months next',
              value: value,
              onChanged: onChanged,
            )
          : PlanRow(
              title: 'Earlier months',
              subtitle: 'Add or change what happened before',
              onTap: () => openPlanPast(context, account),
            ),
    ],
  );
}

/// On the page of a loan or investment whose earlier months aren't in yet.
class PastInvite extends StatelessWidget {
  const PastInvite({super.key, required this.account, required this.plan});

  final AccountRow account;
  final AccountPlanRow plan;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: UiSettingsCard(
      children: [
        PlanRow(
          title: 'Started before ${monthLabel(plan.startDate)}?',
          subtitle: plan.kind == PlanKind.loan
              ? 'Add the earlier months, with interest and EMIs'
              : 'Add the earlier months, with what you put in',
          onTap: () => openPlanPast(context, account),
        ),
      ],
    ),
  );
}

/// Fills in the months between when a loan or investment really began and
/// today. Works them out from a few figures; any month can be put right by
/// hand.
class PlanPastScreen extends ConsumerStatefulWidget {
  const PlanPastScreen({super.key, required this.account});

  final AccountRow account;

  @override
  ConsumerState<PlanPastScreen> createState() => _PlanPastScreenState();
}

class _PlanPastScreenState extends ConsumerState<PlanPastScreen> {
  final _today = dayOf(DateTime.now());

  AccountPlanRow? _plan;
  late AccountRow _account = widget.account;
  late PastRecord _had;
  late int _target;
  late bool _filled;

  late DateTime _first;
  late int _bps;
  late int _payment;

  /// What there was before the first month, always positive. Null works it out.
  int? _opening;

  /// What was put in by the user's own account of it, for an investment that
  /// has no earlier months yet.
  int _putIn = 0;
  Map<DateTime, PastEdit> _edits = {};
  List<({DateTime date, int worth})> _known = const [];
  late bool _spending;

  /// Keep today's balance as it is, even when the months don't add up to it.
  bool _keep = true;

  /// Years opened out to their months.
  final _open = <int>{};
  bool _failed = false;
  bool _saving = false;
  bool _done = false;

  bool get _loan => _plan!.kind == PlanKind.loan;
  bool get _market => _plan!.kind == PlanKind.market;
  bool get _payout => _plan!.kind == PlanKind.payout;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final repo = ref.read(planRepositoryProvider);
      // Anything due since the app was opened belongs in the record first.
      await repo.catchUp(DateTime.now());
      final plan = await repo.forAccount(widget.account.id);
      final account = await ref
          .read(accountRepositoryProvider)
          .byId(widget.account.id);
      final had = await repo.readRecord(widget.account.id);
      final h = await repo.history(widget.account.id);
      if (!mounted) return;
      if (plan == null || account == null) return Navigator.of(context).pop();
      setState(() => _begin(plan, account, had, h));
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  void _begin(
    AccountPlanRow plan,
    AccountRow account,
    PastRecord had,
    AccountHistory h,
  ) {
    _plan = plan;
    _account = account;
    _had = had;
    _target = balanceOn(h.opening, h.moves, _today);
    final made = [
      for (final e in had.expenses) (date: e.date, delta: e.amountMinor),
      for (final l in had.transfers) (date: l.date, delta: l.amountMinor),
    ];
    _filled = made.isNotEmpty;
    _spending = _filled ? had.expenses.isNotEmpty : plan.countAsSpending;
    _bps = plan.rateList.firstOrNull?.bps ?? 0;

    // The payment most months had, or the one from now on.
    final counts = <int, int>{};
    for (final m in made) {
      counts[m.delta] = (counts[m.delta] ?? 0) + 1;
    }
    _payment = counts.isEmpty
        ? plan.paymentMinor ?? 0
        : counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;

    final thisMonth = monthOf(_today);
    if (_filled) {
      _first = _loan
          ? DateTime(plan.startDate.year, plan.startDate.month + 1)
          : monthOf(plan.startDate);
      // Without a correction everything adds up, so it can go on being
      // worked out from today.
      final corrected = had.values.fold(0, (s, v) => s + v.amountMinor);
      _opening = _market || corrected.abs() >= pastRounding
          ? account.openingBalanceMinor.abs()
          : null;
    } else {
      _first = _payout
          ? monthOf(plan.startDate)
          : _loan
          ? DateTime(_today.year - 1, _today.month)
          : DateTime(_today.month >= 4 ? _today.year - 1 : _today.year - 2, 4);
    }
    final latest = _latestFirst;
    if (_first.isAfter(latest)) _first = latest;
    if (_first.isAfter(thisMonth)) _first = thisMonth;

    if (_market) {
      final values = [...had.values]..sort((a, b) => a.date.compareTo(b.date));
      _known = [
        // Before anything is filled in, the balance the user gave when they
        // set this up is itself something known.
        if (!_filled)
          (
            date: pastValueTime(plan.startDate),
            worth: balanceOn(h.opening, h.moves, plan.startDate),
          ),
        for (final v in values)
          (
            date: v.date,
            worth:
                h.opening +
                h.moves
                    .where((m) => !m.date.isAfter(v.date))
                    .fold(0, (s, m) => s + m.delta),
          ),
      ];
      final grown = values.fold(0, (s, v) => s + v.amountMinor);
      _putIn = math.max(
        0,
        _target -
            grown -
            plan.earnedBeforeMinor -
            had.moves.fold(0, (s, m) => s + m.delta),
      );
    }

    Map<DateTime, int> byMonth(Iterable<Movement> moves) {
      final out = <DateTime, int>{};
      for (final m in moves) {
        out[monthOf(m.date)] = (out[monthOf(m.date)] ?? 0) + m.delta.abs();
      }
      return out;
    }

    Map<DateTime, DateTime> days(Iterable<Movement> moves) => {
      for (final m in moves) monthOf(m.date): dayOf(m.date),
    };
    final interest = [
      for (final l in had.interest) (date: l.date, delta: l.amountMinor),
    ];

    Map<DateTime, PastEdit> read(int? opening) => readPast(
      _input(opening: opening),
      paid: byMonth(made),
      interest: byMonth(interest),
      paidOn: days(made),
      interestOn: days(interest),
      knownFrom: plan.startDate,
    );
    if (_filled) {
      _edits = read(account.openingBalanceMinor);
    } else {
      _edits = read(null);
      // Now that there is a start to work from, interest the app added by
      // itself turns out to be exactly what it would work out.
      if (!_market) _edits = read(fillPast(_input(opening: null)).opening);
    }
  }

  int _signed(int minor) => _loan ? -minor : minor;

  /// The first month can't come after something already in the account.
  DateTime get _latestFirst {
    final last = _loan && _today.day < _plan!.interestDay
        ? DateTime(_today.year, _today.month - 1)
        : monthOf(_today);
    return [
      for (final m in _had.moves) monthOf(m.date),
      // Interest the app has been adding by itself; once the months are filled
      // in, they are all worked out again anyway.
      if (!_filled)
        for (final l in _had.interest) monthOf(l.date),
    ].fold(last, (a, b) => b.isBefore(a) ? b : a);
  }

  List<RateFrom> get _rates {
    final start = _loan ? onDay(_first, _plan!.interestDay, -1) : _first;
    final later = [
      for (final r in _plan!.rateList.skip(_filled ? 1 : 0))
        if (r.from.isAfter(start)) r,
    ];
    return [
      (from: start, bps: _bps),
      // The same rate carrying on isn't a change.
      for (final (i, r) in later.indexed)
        if (r.bps != (i == 0 ? _bps : later[i - 1].bps)) r,
    ];
  }

  /// EMIs logged as plain expenses before the loan was tracked: the same
  /// amount, once a month. They are tied to the loan rather than repeated.
  List<ExpenseRow> get _twins {
    if (!_loan || _payment <= 0) return const [];
    final taken = {
      for (final m in _had.moves)
        if (m.delta > 0) monthOf(m.date),
    };
    final next = _plan!.nextPaymentDate;
    final out = <ExpenseRow>[];
    for (final e in _had.loose) {
      final month = monthOf(e.date);
      if (e.amountMinor == _payment &&
          !month.isBefore(_first) &&
          !dayOf(e.date).isAfter(_today) &&
          (next == null || month.isBefore(monthOf(next))) &&
          taken.add(month)) {
        out.add(e);
      }
    }
    return out;
  }

  PastInput _input({required int? opening}) {
    final plan = _plan!;
    return PastInput(
      kind: plan.kind,
      mode: plan.interestMode,
      rates: _rates,
      first: _first,
      payment: _payment,
      payDay: _loan ? plan.interestDay : plan.paymentDay,
      payEvery: _payout ? plan.paymentEveryMonths : 1,
      payUntil: _payout ? plan.paymentUntil : null,
      interestDay: plan.interestDay,
      everyMonths: plan.everyMonths,
      nextInterest: plan.nextInterestDate,
      nextPayment: plan.nextPaymentDate,
      today: _today,
      opening: opening,
      target: _target,
      moves: [
        ..._had.moves,
        for (final e in _twins) (date: e.date, delta: e.amountMinor),
      ]..sort((a, b) => a.date.compareTo(b.date)),
      edits: _edits,
      known: _known,
    );
  }

  Past _work() {
    if (_opening != null) {
      return fillPast(_input(opening: _signed(_opening!)));
    }
    if (_market && !_filled) {
      // What was put in stays true: whatever the months don't account for was
      // there at the start.
      final flat = fillPast(_input(opening: 0));
      final paid = flat.payments.fold(0, (s, m) => s + m.delta);
      return fillPast(_input(opening: math.max(0, _putIn - paid)));
    }
    return fillPast(_input(opening: null));
  }

  // ---- Changing things

  void _moveFirst(DateTime to) {
    final earliest = DateTime(_today.year - 40, _today.month);
    if (to.isAfter(_latestFirst) || to.isBefore(earliest)) {
      showUiToast(
        context,
        to.isBefore(earliest)
            ? 'That is as far back as it goes'
            : 'There are already entries before that',
      );
      return;
    }
    setState(() => _first = to);
  }

  Future<void> _ask(
    String title,
    int current,
    ValueChanged<int> then, {
    String action = 'Use this',
  }) async {
    final amount = await showUiAmountSheet(
      context,
      initial: Money.fromMinor(current),
      title: title,
      action: action,
    );
    if (amount != null && mounted) setState(() => then(amount.minor));
  }

  void _edit(DateTime month, PastEdit Function(PastEdit) change) {
    final e = change(_edits[month] ?? noEdit);
    if (e == noEdit) {
      _edits = {..._edits}..remove(month);
    } else {
      _edits = {..._edits, month: e};
    }
  }

  Future<void> _openMonth(PastMonth m) async {
    final edited = _edits.containsKey(m.month);
    final what = await showUiSheet<String>(
      context,
      title: monthLabel(m.month),
      builder: (sheet) {
        Widget option(String key, IconData icon, String title, String text) =>
            UiOption(
              icon: icon,
              title: title,
              subtitle: text,
              onTap: () => Navigator.of(sheet).pop(key),
            );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.payOn != null && m.logged == 0)
              option(
                'paid',
                Icons.payments_rounded,
                _loan ? 'EMI paid' : 'Put in',
                m.paid == 0
                    ? 'Nothing this month'
                    : '${rupees(m.paid).show()} on ${dayLabel(m.payOn!)}',
              ),
            if (m.logged > 0)
              UiOption(
                icon: Icons.check_circle_rounded,
                title: '${rupees(m.logged).show()}, already in',
                subtitle: 'Change it from What happened',
                onTap: () => Navigator.of(sheet).pop(),
              ),
            if (m.interestOn != null)
              option(
                'interest',
                Icons.percent_rounded,
                'Interest',
                '${rupees(m.interest).show()} on ${dayLabel(m.interestOn!)}',
              ),
            if (_market)
              option(
                'worth',
                Icons.update_rounded,
                'What it was worth',
                m.worth == null
                    ? 'At the end of the month, if you know'
                    : '${rupees(m.worth!).show()} on ${dayLabel(m.worthOn!)}',
              ),
            if (edited)
              option(
                'reset',
                Icons.undo_rounded,
                'Work it out for me',
                'Forget what was typed for this month',
              ),
          ],
        );
      },
    );
    if (what == null || !mounted) return;
    final name = DateFormat('MMMM').format(m.month);
    final end = DateTime(m.month.year, m.month.month + 1, 0);
    final last = end.isAfter(_today) ? _today : end;

    /// Asks for an amount and a day of this month. What wasn't changed goes on
    /// being worked out.
    Future<void> ask(
      String title, {
      required int amount,
      required DateTime on,
      required PastEdit Function(PastEdit e, int? amount, DateTime? on) then,
      required (int?, DateTime?) Function(PastEdit e) was,
    }) async {
      final answer = await showEntrySheet(
        context,
        title: title,
        amount: Money.fromMinor(amount),
        date: on,
        first: m.month,
        last: last,
        action: 'Use this',
      );
      if (answer == null || !mounted) return;
      setState(
        () => _edit(m.month, (e) {
          final (wasAmount, wasOn) = was(e);
          return then(
            e,
            answer.amount.minor == amount ? wasAmount : answer.amount.minor,
            answer.date == dayOf(on) ? wasOn : answer.date,
          );
        }),
      );
    }

    switch (what) {
      case 'paid':
        await ask(
          _loan ? 'EMI paid in $name' : 'Put in during $name',
          amount: m.paid,
          on: m.payOn!,
          then: (e, amount, on) => e.withPaid(amount, on),
          was: (e) => (e.paid, e.paidOn),
        );
      case 'interest':
        await ask(
          'Interest in $name',
          amount: m.interest,
          on: m.interestOn!,
          then: (e, amount, on) => e.withInterest(amount, on),
          was: (e) => (e.interest, e.interestOn),
        );
      case 'worth':
        await ask(
          'Worth in $name',
          amount: m.worth ?? 0,
          on: m.worthOn ?? last,
          then: (e, amount, on) {
            // A date alone needs the value it was known by.
            final v = amount ?? (on == null ? null : m.worth);
            // Nothing typed means it isn't known after all.
            return e.withWorth(
              v == null || v > 0 ? v : -1,
              v == null ? null : on,
            );
          },
          was: (e) => (e.worth, e.worthOn),
        );
      case 'reset':
        setState(() => _edit(m.month, (_) => noEdit));
    }
  }

  Future<void> _save(Past past) async {
    setState(() => _saving = true);
    final off = _target - past.comesTo;
    await ref
        .read(planRepositoryProvider)
        .savePast(
          _account.id,
          past,
          first: _first,
          rates: _rates,
          correction: _keep || _market || off.abs() < pastRounding ? off : 0,
          asSpending: _loan && _spending,
          linked: [for (final e in _twins) e.id],
        );
    // Anything already due, today's included, goes in before the page shows.
    await ref.read(planRepositoryProvider).catchUp(DateTime.now());
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  // ---- The page

  @override
  Widget build(BuildContext context) {
    const title = 'Earlier months';
    if (_plan == null) {
      return UiStatePage(
        title: title,
        child: _failed
            ? UiError(
                message: "Couldn't open the earlier months.",
                onRetry: () {
                  setState(() => _failed = false);
                  _load();
                },
              )
            : const UiLoading(),
      );
    }
    final ui = context.ui;
    final past = _work();
    // Only what this adds; the months logged along the way are in already.
    final added = [
      for (final m in past.months)
        if (m.logged == 0) m,
    ];
    final paid = added.fold(0, (s, m) => s + m.paid);
    final interest = added.fold(0, (s, m) => s + m.interest);
    final count = added.where((m) => m.paid > 0).length;
    final off = _target - past.comesTo;
    final twins = _twins.length;
    final today = rupees(_target.abs()).show();

    return UiFooterPage(
      title: title,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _loan
                            ? '$count earlier EMI${count == 1 ? '' : 's'}'
                            : count == 0
                            ? 'Nothing put in yet'
                            : _payout
                            ? '$count payment${count == 1 ? '' : 's'} so far'
                            : 'Put in over $count '
                                  'month${count == 1 ? '' : 's'}',
                        style: inter(13, 18, color: ui.dim),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: RollingText(
                          rupees(paid).show(),
                          fromZero: false,
                          style: sora(24, 32, color: ui.text),
                        ),
                      ),
                    ],
                  ),
                ),
                if (interest > 0) ...[
                  const SizedBox(width: 10),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.44,
                    ),
                    child: Text(
                      '${rupees(interest).show()} interest',
                      textAlign: TextAlign.right,
                      style: inter(
                        13,
                        20,
                        weight: FontWeight.w600,
                        color: _loan ? ui.red : ui.green,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          UiCta(
            label: _filled ? 'Save changes' : 'Add these months',
            done: _done,
            onTap: _saving ? null : () => _save(past),
          ),
        ],
      ),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
          child: Text(
            _loan
                ? 'This fills in how ${_account.name} got to $today today. '
                      'Your other accounts stay as they are.'
                : 'This fills in how ${_account.name} '
                      '${_payout ? 'got' : 'grew'} to $today. '
                      'Your other accounts stay as they are.',
            style: inter(14, 20, color: ui.dim),
          ),
        ),
        PlanStepper(
          label: _loan
              ? 'First EMI'
              : _payout
              ? 'First payment'
              : 'First month you put money in',
          value: monthLabel(_first),
          wide: true,
          onStep: (by) => _moveFirst(DateTime(_first.year, _first.month + by)),
          onType: () async {
            final month = await pickMonth(
              context,
              title: _loan ? 'When was the first EMI?' : 'When did it start?',
              selected: _first,
              last: _latestFirst,
            );
            if (month != null) _moveFirst(month);
          },
        ),
        const SizedBox(height: 12),
        UiSettingsCard(
          children: [
            PlanRow(
              title: _loan ? 'You borrowed' : 'In it before that',
              subtitle: _opening == null && !_market
                  ? 'Worked out from today. Tap if you know it'
                  : _loan
                  ? 'What you owed before the first EMI'
                  : 'Nothing, if it started from zero',
              value: rupees(past.opening.abs()).show(),
              onTap: () => _ask(
                _loan ? 'How much did you borrow?' : 'In it at the start',
                past.opening.abs(),
                (v) => _opening = _loan && v == 0 ? null : v,
              ),
            ),
            PlanRow(
              title: _loan
                  ? 'EMI then'
                  : _payout
                  ? 'Each payment'
                  : 'You put in each month',
              subtitle: 'One month was different? Change it below',
              value: _payment == 0 ? 'Nothing' : rupees(_payment).show(),
              onTap: () => _ask(
                _loan
                    ? 'EMI in those months'
                    : _payout
                    ? 'Each payment'
                    : 'Put in each month',
                _payment,
                (v) => _payment = v,
              ),
            ),
            if (!_market && !_payout)
              PlanRow(
                title: 'Interest a year then',
                subtitle: 'For the months before Spendly',
                value: rateLabel(_bps),
                onTap: () async {
                  final bps = await askRate(context, _bps);
                  if (bps != null && mounted) setState(() => _bps = bps);
                },
              ),
            if (_loan)
              UiSwitchRow(
                title: 'Count these EMIs as spending',
                subtitle: _spending
                    ? 'They show in the reports of those months'
                    : 'Only the loan knows about them',
                value: _spending,
                onChanged: (v) => setState(() => _spending = v),
              ),
          ],
        ),
        if (twins > 0) ...[
          const SizedBox(height: 12),
          _Note(
            icon: Icons.link_rounded,
            color: UiPalette.primary,
            text: twins == 1
                ? 'One EMI is already in your expenses. It will count for '
                      'this loan too, not be added again.'
                : '$twins EMIs are already in your expenses. They will count '
                      'for this loan too, not be added again.',
          ),
        ],
        if (!_market && off.abs() >= pastRounding) ...[
          const UiFormLabel('These months don’t quite add up'),
          UiSegment(
            labels: ['Keep $today', 'Use ${rupees(past.comesTo.abs()).show()}'],
            index: _keep ? 0 : 1,
            onChanged: (i) => setState(() => _keep = i == 0),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _keep
                  ? 'Today stays right. The ${rupees(off.abs()).show()} '
                        'between them is added as one correction.'
                  : 'Today’s ${_loan ? 'loan' : 'balance'} changes to what '
                        'these months come to.',
              style: inter(13, 18, color: ui.dim),
            ),
          ),
        ],
        const UiFormLabel('Month by month'),
        ..._years(context, past),
      ],
    );
  }

  /// One card a year, newest first, that opens out to its months.
  List<Widget> _years(BuildContext context, Past past) {
    final ui = context.ui;
    final byYear = <int, List<PastMonth>>{};
    for (final m in past.months.reversed) {
      // A month still waiting for its day has nothing to say yet.
      if (m.payOn == null &&
          m.interestOn == null &&
          m.logged == 0 &&
          !_market) {
        continue;
      }
      byYear.putIfAbsent(m.month.year, () => []).add(m);
    }
    final color = accountColor(_account);
    return [
      for (final MapEntry(key: year, value: months) in byYear.entries)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: UiCard(
            radius: 26,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: AnimatedSize(
              duration: context.calm
                  ? Duration.zero
                  : const Duration(milliseconds: 380),
              curve: Curves.easeOutCubic,
              alignment: Alignment.topCenter,
              child: Column(
                children: [
                  Squash(
                    sx: 0.98,
                    sy: 0.95,
                    selected: _open.contains(year),
                    hint: _open.contains(year) ? 'Hide months' : 'Show months',
                    onTap: () => setState(() {
                      if (!_open.remove(year)) _open.add(year);
                    }),
                    child: UiRow(
                      leading: UiIconBox(
                        _open.contains(year)
                            ? Icons.expand_less_rounded
                            : Icons.expand_more_rounded,
                        color,
                        radius: 15,
                      ),
                      title: '$year',
                      subtitle: _yearLine(months),
                      amount: rupees(months.first.left.abs()).show(),
                      detail: _loan ? 'left' : 'in it',
                    ),
                  ),
                  if (_open.contains(year))
                    for (final m in months) ...[
                      Divider(height: 1, color: ui.line),
                      Squash(
                        sx: 0.98,
                        sy: 0.95,
                        onTap: () => _openMonth(m),
                        hint: 'Change this month',
                        child: UiRow(
                          leading: null,
                          title: DateFormat('MMMM').format(m.month),
                          subtitle: _monthLine(m),
                          subtitleColor: _edits[m.month]?.hasAmount == true
                              ? ui.primaryText
                              : null,
                          amount: m.paid + m.logged == 0
                              ? '–'
                              : rupees(m.paid + m.logged).show(),
                          detail: m.logged > 0 ? 'already in' : null,
                        ),
                      ),
                    ],
                ],
              ),
            ),
          ),
        ),
    ];
  }

  String _yearLine(List<PastMonth> months) {
    final paid = months.fold(0, (s, m) => s + m.paid + m.logged);
    final interest = months.fold(0, (s, m) => s + m.interest);
    return [
      '${rupees(paid).show()} ${_loan ? 'paid' : 'put in'}',
      if (interest > 0) '${rupees(interest).show()} interest',
    ].join(', ');
  }

  String _monthLine(PastMonth m) {
    final parts = [
      if (m.interest > 0) '${rupees(m.interest).show()} interest',
      if (m.worth != null) 'Worth ${rupees(m.worth!).show()}',
      if (_edits[m.month] case final e?)
        if (e.hasAmount)
          'changed by you'
        else if (e.paidOn != null && m.paid > 0)
          '${_loan ? 'paid' : 'put in'} on ${dayLabel(e.paidOn!)}'
        else if (e.interestOn != null)
          'on ${dayLabel(e.interestOn!)}',
    ];
    return parts.isEmpty
        ? '${rupees(m.left.abs()).show()} ${_loan ? 'left' : 'in it'}'
        : parts.join(', ');
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint(color, 12),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Icon(icon, size: 22, color: ui.icon(color)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: inter(13, 18, color: ui.text)),
          ),
        ],
      ),
    );
  }
}
