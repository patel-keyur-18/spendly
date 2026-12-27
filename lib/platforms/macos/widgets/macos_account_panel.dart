import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/accounts/account_look.dart';
import '../../../features/accounts/account_repository.dart';
import '../../../features/accounts/accounts_screen.dart' show accountTypeLabel;
import '../../../features/accounts/widgets/account_wallet.dart'
    show accountGradient;
import '../../../features/accounts/widgets/coming_in.dart' show comingInto;
import '../../../features/expenses/expense_repository.dart' show monthBounds;
import '../../../features/expenses/widgets/expense_tile.dart' show dayHeading;
import '../../../features/home/dashboard_providers.dart';
import '../../../features/ledger/account_balance_provider.dart';
import '../../../features/ledger/income_screen.dart' show incomeIcon;
import '../../../features/ledger/ledger_repository.dart';
import '../../../features/plans/invest_screen.dart';
import '../../../features/plans/loan_screen.dart';
import '../../../features/plans/payout_screen.dart'
    show PayoutResult, backAgainst, untilDay;
import '../../../features/plans/plan_entry.dart' show ledgerLook;
import '../../../features/plans/plan_look.dart';
import '../../../features/plans/plan_math.dart';
import '../../../features/plans/plan_providers.dart';
import '../../../features/plans/plan_repository.dart';
import '../macos_nav.dart';
import 'macos_page.dart';

/// One account in full: what is in it, what is coming, and what happened. A
/// loan or an investment gets the same graphs and figures as on the phone,
/// worked out by the same functions, without anything to change them.
class MacAccountPanel extends ConsumerWidget {
  const MacAccountPanel({super.key, required this.account});

  final AccountRow account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = account.id;
    final plan = ref.watch(plansByAccountProvider)[id];
    final balance = ref.watch(accountBalancesProvider)[id] ?? Money.zero;
    final rows = ref.watch(accountRowsProvider(id));
    final parts = switch (plan?.kind) {
      null => [_Plain(account: account, balance: balance, rows: rows)],
      PlanKind.loan => [
        _Loan(account: account, plan: plan!, balance: balance, rows: rows),
      ],
      PlanKind.steady || PlanKind.market => [
        _Investment(
          account: account,
          plan: plan!,
          balance: balance,
          rows: rows,
        ),
      ],
      PlanKind.payout => [
        _Payout(account: account, plan: plan!, balance: balance, rows: rows),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...parts,
        const SizedBox(height: macGap),
        if (rows == null)
          const SizedBox(height: 160, child: UiLoading())
        else
          Rise(
            index: 4,
            child: _History(
              account: account,
              rows: rows,
              asDebt: plan?.kind == PlanKind.loan,
            ),
          ),
      ],
    );
  }
}

const _white = Colors.white;

/// The coloured card at the top of an account.
class _Top extends StatelessWidget {
  const _Top({
    required this.account,
    required this.aside,
    required this.label,
    required this.figure,
    this.children = const [],
  });

  final AccountRow account;
  final String aside;
  final String label;
  final String figure;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Rise(
    child: Container(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
      decoration: BoxDecoration(
        gradient: accountGradient(account),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AccountIcon(account, size: 24, color: _white),
              const SizedBox(width: 11),
              Expanded(
                child: Text(
                  account.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(16, 20, weight: FontWeight.w600, color: _white),
                ),
              ),
              const SizedBox(width: 12),
              Text(aside, style: inter(13, 20, color: _white)),
            ],
          ),
          const SizedBox(height: 14),
          Text(label, style: inter(14, 20, color: _white)),
          MacFigure(figure, 44, color: _white),
          ...children,
        ],
      ),
    ),
  );
}

/// What went in against what it became, or what is still to pay.
class _Split extends StatelessWidget {
  const _Split({
    required this.a,
    required this.b,
    required this.left,
    required this.right,
    this.rest = const Color(0xFF86EFAC),
  });

  final int a;
  final int b;
  final String left;
  final String right;
  final Color rest;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Column(
      children: [
        SplitBar(putIn: a, earned: b, rest: rest),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: Text(left, style: inter(14, 20, color: _white)),
            ),
            Text(
              right,
              style: inter(14, 20, weight: FontWeight.w600, color: _white),
            ),
          ],
        ),
      ],
    ),
  );
}

/// A card with a heading, as used beside another.
class _Box extends StatelessWidget {
  const _Box({required this.title, required this.children, this.trailing});

  final String title;
  final Widget? trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => UiCard(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MacHeading(title, trailing: trailing),
        ...children,
      ],
    ),
  );
}

/// Bank, cash, cards and wallets, and anything without a plan of its own.
class _Plain extends ConsumerWidget {
  const _Plain({
    required this.account,
    required this.balance,
    required this.rows,
  });

  final AccountRow account;
  final Money balance;
  final AccountRows? rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final now = DateTime.now();
    final owes = account.isLiability && balance.minor < 0;
    final coming = comingInto(account.id, [
      for (final s
          in ref.watch(incomeRecurringSeriesProvider).value ?? const [])
        s.template,
    ], now);
    final more = coming.fold(Money.zero, (s, c) => s + c.template.amount);
    final (start, end) = monthBounds(now);
    var into = 0, out = 0;
    for (final m in movementsOf(
      account.id,
      rows?.expenses ?? const [],
      rows?.entries ?? const [],
    )) {
      if (m.date.isBefore(start) || !m.date.isBefore(end)) continue;
      m.delta > 0 ? into += m.delta : out -= m.delta;
    }
    final most = math.max(1, math.max(into, out));
    final (inName, outName) = account.type == AccountType.card
        ? ('Paid back', 'Spent')
        : account.isLiability
        ? ('Paid', 'Added')
        : ('Came in', 'Went out');
    Widget flow(int i, String name, int minor, Color color) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(name, style: inter(14, 20, color: ui.text)),
                ),
                Text(
                  rupees(minor).show(),
                  style: sora(14, 20, weight: FontWeight.w600, color: ui.text),
                ),
              ],
            ),
            const SizedBox(height: 6),
            UiBar(value: minor / most, color: color, height: 12),
          ],
        ),
      ),
    );
    final late =
        coming.isNotEmpty && dayOf(coming.last.day).isBefore(dayOf(now));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(
          account: account,
          aside: [
            accountTypeLabel(account),
            if (account.isDefault)
              'default'
            else if (account.isFrequent)
              'used often',
          ].join(', '),
          label: owes
              ? 'You owe today'
              : account.type == AccountType.cash
              ? 'In hand today'
              : 'In it today',
          figure: (owes ? balance.abs() : balance).show(),
          children: [
            if (coming.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 18, color: _white),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${(balance + more).show()}'
                        '${late ? '' : ' by ${dayLabel(coming.last.day)}'}, '
                        'once the rest has come in',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: inter(14, 20, color: _white),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: macGap),
        MacPair(
          children: [
            if (coming.isNotEmpty)
              Rise(
                index: 1,
                child: _Box(
                  title: 'Still to come',
                  children: [
                    UiDivided(
                      children: [
                        for (final c in coming)
                          MacRow(
                            minHeight: 54,
                            leading: UiIconBox(
                              incomeIcon(c.template.sourceLabel),
                              UiPalette.greenFill,
                              size: 38,
                              radius: 13,
                            ),
                            title: c.template.sourceLabel?.isNotEmpty == true
                                ? c.template.sourceLabel!
                                : 'Income',
                            subtitle: dayOf(c.day).isBefore(dayOf(now))
                                ? 'Was due ${dayLabel(c.day)}'
                                : dayLabel(c.day),
                            amount: '+${c.template.amount.show()}',
                            amountColor: ui.green,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            Rise(
              index: 2,
              child: _Box(
                title: 'This month',
                children: [
                  flow(0, inName, into, UiPalette.greenFill),
                  flow(1, outName, out, UiPalette.pink),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// A loan with an EMI: its road to zero, what paying extra would do, and the
/// next payment.
class _Loan extends ConsumerStatefulWidget {
  const _Loan({
    required this.account,
    required this.plan,
    required this.balance,
    required this.rows,
  });

  final AccountRow account;
  final AccountPlanRow plan;
  final Money balance;
  final AccountRows? rows;

  @override
  ConsumerState<_Loan> createState() => _LoanState();
}

class _LoanState extends ConsumerState<_Loan> {
  int _extra = 0;

  /// The month being looked at; null follows today.
  int? _month;

  @override
  Widget build(BuildContext context) {
    const quiet = Color(0xFFC9C4E4);
    final ui = context.ui;
    final _Loan(:account, :plan, :balance, :rows) = widget;
    final owed = math.max(0, -balance.minor);
    final today = dayOf(DateTime.now());
    final growth = growthOf(account.id, rows?.entries ?? const []);
    final paidInterest = -growth.fold(0, (s, m) => s + m.delta);
    List<LoanMonth> months(int extra) =>
        loanAhead(plan, owed, extra: extra, interestSoFar: paidInterest);
    final base = months(0);
    final ahead = _extra == 0 ? base : months(_extra);
    final history = (
      opening: account.openingBalanceMinor,
      moves: movementsOf(
        account.id,
        rows?.expenses ?? const [],
        rows?.entries ?? const [],
      ),
    );
    ({List<RoadPoint> points, int now}) road(List<LoanMonth> a) => loanRoad(
      plan: plan,
      history: history,
      interest: growth,
      ahead: a,
      today: today,
    );
    final shown = road(ahead);
    final plain = _extra == 0 ? shown : road(base);
    final at = (_month ?? shown.now).clamp(0, shown.points.length - 1);
    final point = shown.points[at];
    final saved = base.isEmpty
        ? 0
        : base.last.interestSoFar - ahead.last.interestSoFar;
    final emi = plan.paymentMinor ?? 0;
    final next = plan.nextPaymentDate;
    final most = math.max(5000, (emi / 100 / 5000).round() * 5000);
    final late = next != null && next.isBefore(today);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Rise(
          child: Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.only(top: 22, bottom: 16),
            decoration: BoxDecoration(
              color: ui.nav,
              borderRadius: BorderRadius.circular(30),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 26),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                AccountIcon(account, size: 24, color: _white),
                                const SizedBox(width: 11),
                                Flexible(
                                  child: Text(
                                    account.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: inter(
                                      16,
                                      20,
                                      weight: FontWeight.w600,
                                      color: _white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              at == shown.now
                                  ? 'Left today'
                                  : at < shown.now
                                  ? 'Left in ${monthLabel(point.date)}'
                                  : 'Left by ${monthLabel(point.date)}',
                              style: inter(14, 20, color: quiet),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              // Follows the pointer along the graph, so it
                              // must not roll from one to the next.
                              child: Text(
                                rupees(point.left).show(),
                                style: sora(42, 55, color: _white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Interest so far',
                              style: inter(13, 18, color: quiet),
                            ),
                            Text(
                              rupees(point.interest).show(),
                              style: sora(19, 25, color: _white),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: RoadChart(
                    points: shown.points,
                    ghost: plain.points,
                    now: shown.now,
                    at: at,
                    onChanged: (i) => setState(() => _month = i),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(26, 10, 26, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        monthLabel(plan.startDate),
                        style: inter(13, 18, color: quiet),
                      ),
                      if (owed == 0 || ahead.isNotEmpty)
                        Text(
                          owed == 0
                              ? 'Paid off'
                              : 'Done by ${monthLabel(ahead.last.date)}',
                          style: inter(13, 18, color: quiet),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (owed > 0 && base.isEmpty) ...[
          const SizedBox(height: macGap),
          UiCard(
            child: Text(
              "The EMI doesn't cover each month's interest, so this loan "
              'would never end. It can be changed on your iPhone.',
              style: inter(14, 20, color: ui.red),
            ),
          ),
        ],
        if (ahead.isNotEmpty || (owed > 0 && next != null)) ...[
          const SizedBox(height: macGap),
          MacPair(
            children: [
              if (ahead.isNotEmpty)
                Rise(
                  index: 1,
                  child: UiCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'What if you paid extra?',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: inter(
                                  14,
                                  20,
                                  weight: FontWeight.w600,
                                  color: ui.text,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              rupees(_extra).show(),
                              style: sora(16, 22, color: ui.text),
                            ),
                          ],
                        ),
                        UiSlider(
                          value: _extra / 100 / most,
                          divisions: most ~/ 500,
                          color: UiPalette.pink,
                          label: 'Extra each month',
                          text: rupees(_extra).show(),
                          onChanged: (v) => setState(
                            () => _extra = (v * most / 500).round() * 50000,
                          ),
                        ),
                        Row(
                          children: [
                            Expanded(
                              child: _Effect(
                                'Done sooner by',
                                monthsLabel(base.length - ahead.length),
                                UiPalette.primary,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _Effect(
                                'Interest saved',
                                rupees(saved).show(),
                                UiPalette.greenFill,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Only to look at. Nothing is saved.',
                          style: inter(13, 18, color: ui.dim),
                        ),
                      ],
                    ),
                  ),
                ),
              if (owed > 0 && next != null)
                Rise(
                  index: 2,
                  child: _Box(
                    title: late ? 'EMI waiting' : 'Next EMI',
                    children: [
                      MacFigure(
                        rupees(
                          math.min(
                            emi,
                            owed + (base.isEmpty ? 0 : base.first.interest),
                          ),
                        ).show(),
                        30,
                      ),
                      _Due(next, today),
                      const SizedBox(height: 10),
                      UiDivided(
                        children: [
                          if (base.isNotEmpty)
                            MacFact(
                              'Interest in it',
                              rupees(base.first.interest).show(),
                            ),
                          MacFact(
                            'Rate',
                            '${rateLabel(plan.bpsOn(today))} a year, '
                                '${plan.interestMode == InterestMode.floating ? 'floating' : 'fixed'}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

/// "5 January, in 13 days", or in red once it has passed.
class _Due extends StatelessWidget {
  const _Due(this.day, this.today);

  final DateTime day;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final late = day.isBefore(today);
    final until = daysUntil(day, today);
    return Text(
      late
          ? 'Was due ${dayLabel(day)}'
          : '${dayLabel(day)}, ${until[0].toLowerCase()}${until.substring(1)}',
      style: inter(14, 20, color: late ? context.ui.red : context.ui.text),
    );
  }
}

class _Effect extends StatelessWidget {
  const _Effect(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: tint(color, 13),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: inter(13, 18, color: context.ui.text),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: sora(17, 24, color: context.ui.text)),
          ),
        ],
      ),
    ),
  );
}

/// PPF, NPS, shares: what went in, what it earned, and how it got there.
class _Investment extends ConsumerWidget {
  const _Investment({
    required this.account,
    required this.plan,
    required this.balance,
    required this.rows,
  });

  final AccountRow account;
  final AccountPlanRow plan;
  final Money balance;
  final AccountRows? rows;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final steady = plan.kind == PlanKind.steady;
    final figures = investFigures(account, plan, balance.minor, rows);
    final (earned, putIn) = (figures.earned, figures.putIn);
    final valued = ref.watch(lastValuedProvider).value?[account.id];
    final valuedOn = valued ?? plan.startDate;
    final estimate = plan.estimateBps == null
        ? null
        : estimateOf(balance.minor, plan.estimateBps!, valuedOn, now);
    final lines = planLines(
      plan,
      balance: balance,
      growth: Money.fromMinor(earned - plan.earnedBeforeMinor),
      lastValued: valued,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(
          account: account,
          aside: steady ? lines.$1 : lines.$2,
          label: steady
              ? 'In it today'
              : DateUtils.isSameDay(valuedOn, now)
              ? 'Worth today'
              : 'Worth on ${dayLabel(valuedOn)}',
          figure: balance.show(),
          children: [
            if (estimate != null && estimate != balance.minor)
              Text(
                'About ${rupees(estimate).show()} today, an estimate',
                style: inter(14, 20, color: _white),
              ),
            _Split(
              a: putIn,
              b: earned,
              left: '${rupees(putIn).show()} put in',
              right: steady && earned >= 0
                  ? '${rupees(earned).show()} earned'
                  : '${earned < 0 ? 'Down' : 'Up'} '
                        '${rupees(earned.abs()).show()}',
            ),
          ],
        ),
        const SizedBox(height: macGap),
        if (steady)
          _steady(context, figures, now)
        else
          _market(context, figures, now),
      ],
    );
  }

  Widget _steady(BuildContext context, InvestFigures figures, DateTime now) {
    final ui = context.ui;
    final color = ui.icon(accountCardColor(account));
    final (:due, :building, :expected, :months, :done, :years) = steadyOutlook(
      account,
      plan,
      figures,
      now,
    );
    final rate = '${rateLabel(plan.bpsOn(now))} a year on everything in it';
    return MacPair(
      children: [
        Rise(
          index: 1,
          child: _Box(
            title: 'Interest building up',
            children: [
              MacFigure(rupees(building).show(), 30),
              Text(
                due.isBefore(dayOf(now))
                    ? 'It was to be added on ${dayLabel(due)}'
                    : 'About ${rupees(expected).show()} is added on '
                          '${dayLabel(due)}',
                style: inter(14, 20, color: ui.text),
              ),
              if (months > 1 && months <= 24) ...[
                const SizedBox(height: 16),
                Semantics(
                  label: '$done of $months months done',
                  child: TickerMode(
                    enabled: MacosShowing.of(context),
                    child: Row(
                      children: [
                        for (var i = 0; i < months; i++) ...[
                          if (i > 0) const SizedBox(width: 5),
                          Expanded(
                            child: MonthDash(
                              index: i,
                              filled: i < done,
                              latest: i == done - 1,
                              color: color,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                months > 1 ? '$rate, $done of $months months done' : rate,
                style: inter(13, 18, color: ui.dim),
              ),
            ],
          ),
        ),
        Rise(
          index: 2,
          child: InvestYears(years: years, color: color),
        ),
      ],
    );
  }

  Widget _market(BuildContext context, InvestFigures figures, DateTime now) {
    final ui = context.ui;
    final (earned, putIn) = (figures.earned, figures.putIn);
    final percent = putIn <= 0 ? null : earned / putIn * 100;
    return Rise(
      index: 1,
      child: _Box(
        title: 'Worth against put in',
        trailing: percent == null
            ? null
            : Text(
                '${percent < 0 ? '−' : '+'}${percent.abs().toStringAsFixed(1)}%',
                style: inter(
                  14,
                  20,
                  weight: FontWeight.w600,
                  color: percent < 0 ? ui.red : ui.green,
                ),
              ),
        children: [
          Semantics(
            label: 'Worth ${balance.show()}, put in ${rupees(putIn).show()}',
            child: WorthChart(
              points: worthByMonth(account, figures, now),
              color: ui.icon(accountCardColor(account)),
            ),
          ),
          const SizedBox(height: 10),
          Text('Dashed: what you put in', style: inter(13, 18, color: ui.dim)),
        ],
      ),
    );
  }
}

/// An LIC policy, or a deposit with a set amount at the end.
class _Payout extends StatelessWidget {
  const _Payout({
    required this.account,
    required this.plan,
    required this.balance,
    required this.rows,
  });

  final AccountRow account;
  final AccountPlanRow plan;
  final Money balance;
  final AccountRows? rows;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final today = dayOf(DateTime.now());
    final each = plan.paymentMinor ?? 0;
    final next = plan.nextPaymentDate;
    final left = paymentsLeft(plan);
    final total = balance.minor + left * each;
    final back = plan.maturesMinor ?? 0;
    final on = plan.maturesOn ?? today;
    final paidOut = isPaidOut(plan, balance.minor);
    final ready = !paidOut && !on.isAfter(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Top(
          account: account,
          aside: planLines(plan, balance: balance, growth: Money.zero).$1,
          label: paidOut ? 'In it now' : 'Paid in so far',
          figure: balance.show(),
          children: [
            if (!paidOut)
              left > 0
                  ? _Split(
                      a: balance.minor,
                      b: left * each,
                      left: left == 1
                          ? '1 payment left'
                          : '$left payments left',
                      right: '${rupees(left * each).show()} to go',
                      rest: const Color(0x47FFFFFF),
                    )
                  : Text(
                      'Everything is paid in',
                      style: inter(14, 20, color: _white),
                    ),
          ],
        ),
        const SizedBox(height: macGap),
        if (paidOut)
          Rise(
            index: 1,
            child: PayoutResult(plan: plan, rows: rows, accountId: account.id),
          )
        else
          MacPair(
            children: [
              Rise(
                index: 1,
                child: _Box(
                  title: ready ? 'Your money is due back' : 'You get back',
                  children: [
                    MacFigure(rupees(back).show(), 32),
                    Text(
                      ready
                          ? 'It was due on ${fullDay(on)}'
                          : 'On ${fullDay(on)}, ${untilDay(today, on)}',
                      style: inter(14, 20, color: ui.text),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: tint(
                          back < total
                              ? const Color(0xFFF43F5E)
                              : UiPalette.greenFill,
                          15,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        backAgainst(back, total),
                        style: inter(14, 20, color: ui.text),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
              if (next != null)
                Rise(
                  index: 2,
                  child: Consumer(
                    builder: (context, ref, _) {
                      final from = ref
                          .watch(accountsByIdProvider)[plan.payFromAccountId]
                          ?.name;
                      return _Box(
                        title: next.isBefore(today)
                            ? 'Payment waiting'
                            : 'Next payment',
                        children: [
                          MacFigure(rupees(each).show(), 32),
                          _Due(next, today),
                          const SizedBox(height: 12),
                          UiDivided(
                            children: [
                              if (from != null) MacFact('Paid from', from),
                              if (plan.autoPay)
                                const MacFact('Added', 'By itself, on the day'),
                            ],
                          ),
                        ],
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

/// "What happened": the latest few, or everything a year at a time.
class _History extends ConsumerStatefulWidget {
  const _History({
    required this.account,
    required this.rows,
    required this.asDebt,
  });

  final AccountRow account;
  final AccountRows rows;
  final bool asDebt;

  @override
  ConsumerState<_History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<_History> {
  static const _preview = 6, _page = 100;

  /// The year being gone through; null shows the latest few.
  int? _year;
  int _limit = _page;

  static DateTime _dateOf(Object o) =>
      o is ExpenseRow ? o.date : (o as LedgerEntryRow).date;

  void _show(int? year) => setState(() {
    _year = year;
    _limit = _page;
  });

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final rows = widget.rows;
    final all = <Object>[...rows.expenses, ...rows.entries]
      ..sort((a, b) => _dateOf(b).compareTo(_dateOf(a)));
    if (all.isEmpty) {
      return UiCard(
        child: Text(
          'Nothing has happened on this account yet.',
          style: inter(14, 20, color: ui.dim),
        ),
      );
    }
    final newest = _dateOf(all.first).year, oldest = _dateOf(all.last).year;
    final year = _year;
    final wanted = year == null
        ? all.take(_preview).toList()
        : [
            for (final o in all)
              if (_dateOf(o).year == year) o,
          ];
    final folds = all.length > _preview;
    return UiCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MacHeading(
            'What happened',
            trailing: Row(
              children: [
                if (year != null && newest > oldest)
                  _YearStep(
                    year: year,
                    first: oldest,
                    last: newest,
                    onChanged: _show,
                  ),
                if (folds)
                  MacLink(
                    year == null ? 'See all' : 'Show fewer',
                    onTap: () => _show(year == null ? newest : null),
                  ),
              ],
            ),
          ),
          if (wanted.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'Nothing in $year.',
                style: inter(14, 20, color: ui.dim),
              ),
            )
          else
            UiDivided(
              children: [for (final o in wanted.take(_limit)) _row(context, o)],
            ),
          if (wanted.length > _limit)
            UiTextButton(
              label: 'Show ${math.min(_page, wanted.length - _limit)} more',
              color: ui.primaryText,
              onTap: () => setState(() => _limit += _page),
            ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, Object o) {
    final id = widget.account.id;
    final when = _dateOf(o);
    if (o is ExpenseRow) {
      final c = ref.watch(categoriesByIdProvider)[o.categoryId];
      final from = ref.watch(accountsByIdProvider)[o.accountId]?.name;
      final into = o.toAccountId == id;
      final name = c?.name ?? 'Expense';
      return MacRow(
        minHeight: 54,
        leading: UiIconBox.category(
          c?.icon ?? '💸',
          c?.color ?? context.ui.dim,
          size: 38,
          radius: 13,
        ),
        title: o.note?.isNotEmpty == true ? o.note! : name,
        subtitle:
            '${into
                ? from == null
                      ? 'Payment'
                      : 'From $from'
                : name}, ${dayHeading(when)}',
        amount: '${into && !widget.asDebt ? '+' : '−'}${o.amount.show()}',
        amountColor: into ? context.ui.green : null,
      );
    }
    final look = ledgerLook(
      o as LedgerEntryRow,
      thisAccountId: id,
      accountById: ref.watch(accountsByIdProvider),
      asDebt: widget.asDebt,
      ui: context.ui,
    );
    return MacRow(
      minHeight: 54,
      leading: UiIconBox(look.icon, look.color, size: 38, radius: 13),
      title: look.title,
      subtitle: dayHeading(when),
      amount: look.amount,
      amountColor: look.amountColor,
    );
  }
}

/// ‹ 2025 ›
class _YearStep extends StatelessWidget {
  const _YearStep({
    required this.year,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  final int year;
  final int first;
  final int last;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    Widget button(IconData icon, String label, int to) => UiIconButton(
      icon: icon,
      label: label,
      size: 32,
      iconSize: 20,
      background: ui.fill,
      onTap: to < first || to > last ? null : () => onChanged(to),
    );
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Row(
        children: [
          button(Icons.chevron_left_rounded, 'Year before', year - 1),
          SizedBox(
            width: 58,
            child: Center(
              child: SlideText(
                '$year',
                order: year,
                style: sora(14, 20, weight: FontWeight.w600, color: ui.text),
              ),
            ),
          ),
          button(Icons.chevron_right_rounded, 'Year after', year + 1),
        ],
      ),
    );
  }
}
