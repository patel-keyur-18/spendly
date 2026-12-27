import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_detail_screen.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../accounts/widgets/account_wallet.dart' show accountGradient;
import '../ledger/account_balance_provider.dart';
import '../ledger/ledger_repository.dart' show lastValuedProvider;
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import 'add_interest.dart';
import 'plan_history.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_past_screen.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// What went in and what was earned in one financial year (April to March).
typedef InvestYear = ({String label, int putIn, int earned});

/// The last [count] financial years, oldest first. [opening] counts as put in
/// during the first year there is anything for.
List<InvestYear> investYears({
  required int putInBefore,
  required int earnedBefore,
  required List<Movement> deposits,
  required List<Movement> growth,
  required int building,
  required DateTime now,
  int count = 5,
}) {
  int fy(DateTime d) => d.month >= 4 ? d.year : d.year - 1;
  final last = fy(now);
  final years = [
    for (final m in [...deposits, ...growth]) fy(m.date),
  ];
  final first = math.max(
    last - count + 1,
    math.min(last, years.isEmpty ? last : years.reduce(math.min)),
  );
  return [
    for (var y = first; y <= last; y++)
      (
        label:
            '${(y % 100).toString().padLeft(2, '0')}-'
            '${((y + 1) % 100).toString().padLeft(2, '0')}',
        putIn:
            deposits
                .where((m) => y == first ? fy(m.date) <= y : fy(m.date) == y)
                .fold<int>(0, (s, m) => s + m.delta) +
            (y == first ? putInBefore : 0),
        earned:
            growth
                .where((m) => y == first ? fy(m.date) <= y : fy(m.date) == y)
                .fold<int>(0, (s, m) => s + m.delta) +
            (y == first ? earnedBefore : 0) +
            (y == last ? building : 0),
      ),
  ];
}

/// What an investment is made of: what went in, what it earned, and every
/// movement behind the two.
typedef InvestFigures = ({
  int earned,
  int putIn,

  /// What was already in it, less what that had earned.
  int openingPutIn,
  List<Movement> moves,
  List<Movement> deposits,
  List<Movement> growth,
});

InvestFigures investFigures(
  AccountRow account,
  AccountPlanRow plan,
  int balance,
  AccountRows? rows,
) {
  final id = account.id;
  final expenses = rows?.expenses ?? const <ExpenseRow>[];
  final entries = rows?.entries ?? const <LedgerEntryRow>[];
  final growth = growthOf(id, entries);
  final earned =
      plan.earnedBeforeMinor + growth.fold<int>(0, (s, m) => s + m.delta);
  return (
    earned: earned,
    putIn: balance - earned,
    openingPutIn: account.openingBalanceMinor - plan.earnedBeforeMinor,
    moves: movementsOf(id, expenses, entries),
    deposits: movementsOf(id, expenses, [
      for (final l in entries)
        if (l.kind == LedgerEntryKind.income ||
            l.kind == LedgerEntryKind.transfer)
          l,
    ]),
    growth: growth,
  );
}

/// Where the interest of a [PlanKind.steady] plan stands: what has built up,
/// what will be added on [due], and how many of its months are done.
typedef SteadyOutlook = ({
  DateTime due,
  int building,
  int expected,
  int months,
  int done,
  List<InvestYear> years,
});

SteadyOutlook steadyOutlook(
  AccountRow account,
  AccountPlanRow plan,
  InvestFigures figures,
  DateTime now,
) {
  final due = plan.nextInterestDate!;
  final from = plan.interestFrom ?? monthOf(plan.startDate);
  final building = rupeesOfInterest(
    steadyInterest(
      opening: account.openingBalanceMinor,
      moves: figures.moves,
      rates: plan.rateList,
      from: from,
      until: now.isBefore(due) ? now : due,
    ),
  );
  final months = (due.year - from.year) * 12 + due.month - from.month + 1;
  return (
    due: due,
    building: building,
    expected: expectedInterest(
      opening: account.openingBalanceMinor,
      moves: figures.moves,
      rates: plan.rateList,
      from: from,
      now: now,
      due: due,
      deposit: plan.autoPay ? plan.paymentMinor ?? 0 : 0,
    ),
    months: months,
    done:
        ((now.year - from.year) * 12 +
                now.month -
                from.month +
                (now.day >= countsByDay ? 1 : 0))
            .clamp(0, math.max(0, months)),
    years: investYears(
      putInBefore: figures.openingPutIn,
      earnedBefore: plan.earnedBeforeMinor,
      deposits: figures.deposits,
      growth: figures.growth,
      building: building,
      now: now,
    ),
  );
}

/// What it was worth and what was in it, one point a month: the last ten
/// month ends, then today.
List<({int value, int putIn})> worthByMonth(
  AccountRow account,
  InvestFigures figures,
  DateTime now,
) => [
  for (var k = 9; k >= 0; k--)
    () {
      final d = k == 0 ? now : DateTime(now.year, now.month - k + 1, 0);
      return (
        value: balanceOn(account.openingBalanceMinor, figures.moves, d),
        putIn: balanceOn(figures.openingPutIn, figures.deposits, d),
      );
    }(),
];

/// An investment: what was put in, what it earned, and either the interest
/// building up or its value against what went in.
class InvestScreen extends ConsumerWidget {
  const InvestScreen({super.key, required this.account, required this.plan});

  final AccountRow account;
  final AccountPlanRow plan;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final id = this.account.id;
    final account = ref.watch(accountsByIdProvider)[id] ?? this.account;
    final balance = ref.watch(accountBalancesProvider)[id]?.minor ?? 0;
    final rows = ref.watch(accountRowsProvider(id));
    final canMove =
        (ref.watch(activeAccountsProvider).value ?? const []).length > 1;
    final lastValued = ref.watch(lastValuedProvider).value?[id];
    final now = DateTime.now();
    final steady = plan.kind == PlanKind.steady;

    final figures = investFigures(account, plan, balance, rows);
    final (:earned, :putIn, :moves, openingPutIn: _, deposits: _, growth: _) =
        figures;
    final white = inter(14, 20, color: Colors.white);
    final valuedOn = lastValued ?? plan.startDate;
    final estimate = plan.estimateBps == null
        ? null
        : estimateOf(balance, plan.estimateBps!, valuedOn, now);

    return InvestPage(
      account: account,
      plan: plan,
      setupLabel: 'How it grows',
      header: [
        Text(
          steady
              ? 'In it today'
              : DateUtils.isSameDay(valuedOn, now)
              ? 'Worth today'
              : 'Worth on ${dayLabel(valuedOn)}',
          style: white,
        ),
        AccountBalance(accountId: id, text: rupees(balance).show(), size: 44),
        if (estimate != null && estimate != balance)
          Text(
            'About ${rupees(estimate).show()} today, an '
            'estimate',
            style: white,
          ),
        const SizedBox(height: 16),
        SplitBar(putIn: putIn, earned: earned),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: Text('${rupees(putIn).show()} put in', style: white),
            ),
            Text(
              steady && earned >= 0
                  ? '${rupees(earned).show()} earned'
                  : '${earned < 0 ? 'Down' : 'Up'} '
                        '${rupees(earned.abs()).show()}',
              style: inter(
                14,
                20,
                weight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ],
      children: [
        if (steady)
          ..._steady(context, account, figures, now)
        else
          ..._market(
            context,
            ref,
            account,
            balance,
            figures,
            valuedOn,
            lastValued != null,
            now,
          ),
        if (canMove) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: UiCta(
                  label: 'Add money',
                  onTap: () =>
                      showTransferEditSheet(context, defaultToAccountId: id),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: UiButton(
                  label: 'Take out',
                  display: true,
                  background: ui.fill,
                  onTap: () =>
                      showTransferEditSheet(context, defaultFromAccountId: id),
                ),
              ),
            ],
          ),
        ],
        if (steady && rows != null) ...[
          const SizedBox(height: 12),
          AddInterestRow(
            account: account,
            plan: plan,
            rows: rows,
            color: accountColor(account),
            worked: (day) => rupeesOfInterest(
              steadyInterest(
                opening: account.openingBalanceMinor,
                moves: moves,
                rates: plan.rateList,
                from: plan.interestFrom ?? monthOf(plan.startDate),
                until: day,
              ),
            ),
          ),
        ],
        if (rows != null && !hasEarlierMonths(id, rows))
          PastInvite(account: account, plan: plan),
        if (rows != null)
          PlanHistory(
            accountId: id,
            rows: rows,
            onAll: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) =>
                    AccountDetailScreen(account: account, byYear: true),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _steady(
    BuildContext context,
    AccountRow account,
    InvestFigures figures,
    DateTime now,
  ) {
    final ui = context.ui;
    final (:due, :building, :expected, :months, :done, :years) = steadyOutlook(
      account,
      plan,
      figures,
      now,
    );
    final rate = rateLabel(plan.bpsOn(now));
    return [
      Rise(
        child: UiCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Interest building up',
                          style: inter(13, 18, color: ui.dim),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: RollingText(
                            rupees(building).show(),
                            style: sora(28, 38, color: ui.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'Added on ${dayLabel(due)}',
                          textAlign: TextAlign.right,
                          style: inter(13, 18, color: ui.text),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'about ${rupees(expected).show()}',
                            style: sora(15, 20, color: ui.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (months > 1 && months <= 24) ...[
                const SizedBox(height: 14),
                Semantics(
                  label: '$done of $months months done',
                  child: Row(
                    children: [
                      for (var i = 0; i < months; i++) ...[
                        if (i > 0) const SizedBox(width: 5),
                        Expanded(
                          child: MonthDash(
                            index: i,
                            filled: i < done,
                            latest: i == done - 1,
                            color: ui.icon(accountCardColor(account)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text(
                months > 1
                    ? '$rate a year on everything in it, $done of $months '
                          'months done'
                    : '$rate a year on everything in it',
                style: inter(13, 18, color: ui.dim),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      Rise(
        index: 1,
        child: InvestYears(
          years: years,
          color: ui.icon(accountCardColor(account)),
        ),
      ),
    ];
  }

  List<Widget> _market(
    BuildContext context,
    WidgetRef ref,
    AccountRow account,
    int balance,
    InvestFigures figures,
    DateTime valuedOn,
    bool everValued,
    DateTime now,
  ) {
    final ui = context.ui;
    final color = ui.icon(accountCardColor(account));
    final days = dayOf(now).difference(dayOf(valuedOn)).inDays;
    final fresh = everValued && days == 0;
    final (:putIn, :earned, moves: _, openingPutIn: _, deposits: _, growth: _) =
        figures;
    final percent = putIn <= 0 ? null : earned / putIn * 100;
    final points = worthByMonth(account, figures, now);
    return [
      Rise(
        child: UiCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
          onTap: () => _update(context, ref, balance, valuedOn),
          label: "Update today's value",
          child: UiRow(
            leading: UiIconBox(
              Icons.update_rounded,
              color,
              size: 46,
              radius: 16,
              solid: true,
            ),
            title: fresh ? 'Value is up to date' : "Update today's value",
            subtitle: !everValued
                ? 'Not updated yet'
                : fresh
                ? 'Updated today'
                : 'Last updated ${days == 1 ? 'yesterday' : '$days days ago'}',
            trailing: Icon(Icons.chevron_right_rounded, color: ui.dim),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Rise(
        index: 1,
        child: UiCard(
          padding: const EdgeInsets.fromLTRB(0, 18, 0, 14),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Worth against put in',
                        style: sora(
                          16,
                          22,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ),
                    if (percent != null)
                      Text(
                        '${percent < 0 ? '−' : '+'}'
                        '${percent.abs().toStringAsFixed(1)}%',
                        style: inter(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: percent < 0 ? ui.red : ui.green,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Semantics(
                label:
                    'Worth ${rupees(balance).show()}, put in '
                    '${rupees(putIn).show()}',
                child: WorthChart(points: points, color: color),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Dashed: what you put in',
                        style: inter(13, 18, color: ui.dim),
                      ),
                    ),
                    Text(
                      DateFormat('MMMM').format(now),
                      style: inter(13, 18, color: ui.dim),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ];
  }

  Future<void> _update(
    BuildContext context,
    WidgetRef ref,
    int balance,
    DateTime valuedOn,
  ) async {
    final repo = ref.read(planRepositoryProvider);
    final value = await showUiAmountSheet(
      context,
      initial: rupees(balance),
      title: 'What is ${account.name} worth today?',
      action: 'Update value',
    );
    if (value != null) await repo.setValue(account.id, value, DateTime.now());
  }
}

/// The page of an investment: its colour behind the balance, then a sheet of
/// cards.
class InvestPage extends StatelessWidget {
  const InvestPage({
    super.key,
    required this.account,
    required this.plan,
    required this.setupLabel,
    required this.header,
    required this.children,
  });

  final AccountRow account;
  final AccountPlanRow plan;

  /// Names the button that opens the form.
  final String setupLabel;
  final List<Widget> header;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiLightStatusBar(
      child: Scaffold(
        body: Chain(
          child: ListView(
            physics: const ClampingScrollPhysics(),
            padding: EdgeInsets.only(
              bottom: 24 + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              Stack(
                children: [
                  Positioned.fill(
                    bottom: 40,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: accountGradient(account, angle: 150),
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          uiGutter,
                          MediaQuery.paddingOf(context).top,
                          uiGutter,
                          20,
                        ),
                        child: Column(
                          children: [
                            UiTopBar(
                              title: account.name,
                              onColor: true,
                              actions: [
                                UiIconButton(
                                  icon: Icons.tune_rounded,
                                  label: setupLabel,
                                  background: glassOnColor,
                                  color: Colors.white,
                                  onTap: () => openPlanSetup(
                                    context,
                                    account,
                                    plan: plan,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ...header,
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(
                          uiGutter,
                          18,
                          uiGutter,
                          0,
                        ),
                        decoration: BoxDecoration(
                          color: ui.bg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(34),
                          ),
                        ),
                        child: Column(children: inLine(children)),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// White for what was put in, green for what it earned.
class SplitBar extends StatelessWidget {
  const SplitBar({
    super.key,
    required this.putIn,
    required this.earned,
    this.rest = const Color(0xFF86EFAC),
  });

  final int putIn;
  final int earned;
  final Color rest;

  @override
  Widget build(BuildContext context) {
    final total = math.max(1, putIn + math.max(0, earned));
    final share = (math.max(0, putIn) / total).clamp(0.0, 1.0);
    return ExcludeSemantics(
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: share),
        duration: context.calm
            ? Duration.zero
            : const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => Row(
          children: [
            Expanded(
              flex: (v * 1000).round().clamp(1, 1000),
              child: const _Bar(Colors.white),
            ),
            if (v < 1) ...[
              const SizedBox(width: 4),
              Expanded(
                flex: ((1 - v) * 1000).round().clamp(1, 1000),
                child: _Bar(rest),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar(this.color);

  final Color color;

  @override
  Widget build(BuildContext context) => Grow(
    child: Container(
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(7),
      ),
    ),
  );
}

/// One month of a yearly interest period. The latest one done breathes.
class MonthDash extends StatefulWidget {
  const MonthDash({
    super.key,
    required this.index,
    required this.filled,
    required this.latest,
    required this.color,
  });

  final int index;
  final bool filled;
  final bool latest;
  final Color color;

  @override
  State<MonthDash> createState() => _MonthDashState();
}

class _MonthDashState extends State<MonthDash>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
    lowerBound: 0.45,
    value: 1,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    widget.latest && !context.calm ? _c.repeat(reverse: true) : _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dash = Container(
      height: 12,
      decoration: BoxDecoration(
        color: widget.filled ? widget.color : context.ui.fill,
        borderRadius: BorderRadius.circular(5),
      ),
    );
    if (!widget.filled) return dash;
    return Grow(
      index: widget.index,
      child: widget.latest ? FadeTransition(opacity: _c, child: dash) : dash,
    );
  }
}

/// What went in and what was earned, year by year.
class InvestYears extends StatelessWidget {
  const InvestYears({super.key, required this.years, required this.color});

  final List<InvestYear> years;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final top = years
        .map((y) => math.max(0, y.putIn) + math.max(0, y.earned))
        .fold(1, math.max);
    Widget key(Color c, String text) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: c,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: inter(13, 20, color: ui.text)),
      ],
    );
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Each year',
            style: sora(16, 22, weight: FontWeight.w600, color: ui.text),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, y) in years.indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    label:
                        '${y.label}: ${rupees(y.putIn).show()} put in, '
                        '${rupees(y.earned).show()} earned',
                    excludeSemantics: true,
                    child: Column(
                      children: [
                        for (final (v, c) in [
                          (y.earned, UiPalette.greenFill),
                          (y.putIn, color),
                        ])
                          if (v > 0)
                            Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Grow(
                                axis: Axis.vertical,
                                alignment: Alignment.bottomCenter,
                                index: i,
                                child: Container(
                                  constraints: const BoxConstraints(
                                    maxWidth: 64,
                                  ),
                                  height: math.max(3, v / top * 112),
                                  decoration: BoxDecoration(
                                    color: c,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            y.label,
                            style: inter(12, 16, color: ui.dim),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            children: [
              key(color, 'Put in'),
              key(UiPalette.greenFill, 'Interest'),
            ],
          ),
        ],
      ),
    );
  }
}

/// The value as a green line over a dashed line of what was put in.
class WorthChart extends StatefulWidget {
  const WorthChart({super.key, required this.points, required this.color});

  final List<({int value, int putIn})> points;
  final Color color;

  @override
  State<WorthChart> createState() => _WorthChartState();
}

class _WorthChartState extends State<WorthChart>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late List<({int value, int putIn})> _from = widget.points;
  bool _started = false;

  /// Whether the running animation draws the line in, or bends it to new
  /// figures.
  bool _drawing = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm ? _c.value = 1 : _c.forward();
  }

  @override
  void didUpdateWidget(WorthChart old) {
    super.didUpdateWidget(old);
    var same = true;
    for (final (i, p) in widget.points.indexed) {
      same = same && p == old.points[i];
    }
    if (same) return;
    _from = old.points;
    _drawing = false;
    context.calm ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final t = Curves.easeInOutCubic.transform(_c.value);
      return CustomPaint(
        size: const Size(double.infinity, 170),
        painter: _WorthPainter(
          [
            for (final (i, p) in widget.points.indexed)
              if (_drawing)
                (value: p.value.toDouble(), putIn: p.putIn.toDouble())
              else
                (
                  value: _from[i].value + (p.value - _from[i].value) * t,
                  putIn: _from[i].putIn + (p.putIn - _from[i].putIn) * t,
                ),
          ],
          widget.color,
          context.ui.card,
          _drawing ? t : 1,
        ),
      );
    },
  );
}

class _WorthPainter extends CustomPainter {
  _WorthPainter(this.points, this.color, this.card, this.t);

  final List<({double value, double putIn})> points;
  final Color color;
  final Color card;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    var low = double.infinity, high = 1.0;
    for (final p in points) {
      low = math.min(low, math.min(p.value, p.putIn));
      high = math.max(high, math.max(p.value, p.putIn));
    }
    // From zero while that leaves the lines something to say; closer in once
    // both run along the top.
    final base = low > high * 0.7 ? low - (high - low) - high * 0.04 : 0.0;
    Offset xy(int i, double v) => Offset(
      14 + i / (points.length - 1) * (size.width - 28),
      160 - (v - base) / (high - base) * 142,
    );
    Path line(double Function(({double value, double putIn}) p) of) {
      final path = Path();
      for (final (i, p) in points.indexed) {
        final o = xy(i, of(p));
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      return path;
    }

    final putIn = line((p) => p.putIn);
    canvas.drawPath(
      Path.from(putIn)
        ..lineTo(size.width - 14, 160)
        ..lineTo(14, 160)
        ..close(),
      Paint()..color = color.withValues(alpha: 0.12 * t),
    );
    final dashed = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..color = color.withValues(alpha: t);
    for (final m in putIn.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 11) {
        canvas.drawPath(m.extractPath(d, d + 5), dashed);
      }
    }
    final value = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = UiPalette.greenFill;
    for (final m in line((p) => p.value).computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), value);
    }
    if (t > 0.9) {
      final end = xy(points.length - 1, points.last.value);
      canvas
        ..drawCircle(end, 8.5, Paint()..color = card)
        ..drawCircle(end, 5.5, Paint()..color = UiPalette.greenFill);
    }
  }

  @override
  bool shouldRepaint(_WorthPainter old) => true;
}
