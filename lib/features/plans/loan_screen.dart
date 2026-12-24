import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_detail_screen.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../ledger/account_balance_provider.dart';
import 'add_interest.dart';
import 'plan_history.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_past_screen.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';
import 'plan_setup.dart';

/// One point on a loan's road to zero.
typedef RoadPoint = ({DateTime date, int left, int interest});

/// Every month from the start of the plan to the last EMI: what really
/// happened up to [today], then what is ahead. [today]'s own point holds what
/// is owed right now.
({List<RoadPoint> points, int now}) loanRoad({
  required AccountPlanRow plan,
  required AccountHistory history,
  required List<Movement> interest,
  required List<LoanMonth> ahead,
  required DateTime today,
}) {
  int owedOn(DateTime d) =>
      math.max(0, -balanceOn(history.opening, history.moves, d));
  int interestBy(DateTime d) {
    final end = DateTime(d.year, d.month, d.day + 1);
    var sum = 0;
    for (final m in interest) {
      if (m.date.isBefore(end)) sum -= m.delta;
    }
    return sum;
  }

  final points = <RoadPoint>[
    (date: plan.startDate, left: plan.startBalanceMinor, interest: 0),
  ];
  for (
    var d = nextOnDay(plan.startDate, plan.interestDay);
    !d.isAfter(today);
    d = onDay(d, plan.interestDay, 1)
  ) {
    points.add((date: d, left: owedOn(d), interest: interestBy(d)));
  }
  final now = points.length - 1;
  points[now] = (
    date: points[now].date,
    left: owedOn(today),
    interest: interestBy(today),
  );
  for (final m in ahead) {
    points.add((date: m.date, left: m.left, interest: m.interestSoFar));
  }
  return (points: points, now: now);
}

/// A loan with an EMI: its road to zero, what paying extra would do, and the
/// next payment.
class LoanScreen extends ConsumerStatefulWidget {
  const LoanScreen({super.key, required this.account, required this.plan});

  final AccountRow account;
  final AccountPlanRow plan;

  @override
  ConsumerState<LoanScreen> createState() => _LoanScreenState();
}

class _LoanScreenState extends ConsumerState<LoanScreen> {
  int _extra = 0;

  /// The month being looked at; null follows today.
  int? _month;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final plan = widget.plan;
    final id = widget.account.id;
    final accounts = ref.watch(accountsByIdProvider);
    final account = accounts[id] ?? widget.account;
    final rows = ref.watch(accountRowsProvider(id));
    final balance = ref.watch(accountBalancesProvider)[id]?.minor ?? 0;
    final owed = math.max(0, -balance);
    final today = dayOf(DateTime.now());

    final growth = growthOf(id, rows?.entries ?? const []);
    final paidInterest = -growth.fold(0, (s, m) => s + m.delta);
    final base = loanAhead(plan, owed, interestSoFar: paidInterest);
    final ahead = _extra == 0
        ? base
        : loanAhead(plan, owed, extra: _extra, interestSoFar: paidInterest);
    final history = (
      opening: account.openingBalanceMinor,
      moves: movementsOf(
        id,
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
    final sooner = base.length - ahead.length;
    final saved = base.isEmpty
        ? 0
        : base.last.interestSoFar - ahead.last.interestSoFar;
    final emi = plan.paymentMinor ?? 0;
    final next = plan.nextPaymentDate;
    final maxExtra = math.max(5000, (emi / 100 / 5000).round() * 5000);
    final quiet = inter(13, 18, color: const Color(0xFFC9C4E4));

    return UiPage(
      title: account.name,
      actions: [
        UiIconButton(
          icon: Icons.tune_rounded,
          label: 'Loan details',
          onTap: () => openPlanSetup(context, account, plan: plan),
        ),
      ],
      children: [
        Rise(
          child: Container(
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.only(top: 20, bottom: 14),
            decoration: BoxDecoration(
              color: ui.nav,
              borderRadius: BorderRadius.circular(34),
            ),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              at == shown.now
                                  ? 'Left today'
                                  : at < shown.now
                                  ? 'Left in ${monthLabel(point.date)}'
                                  : 'Left by ${monthLabel(point.date)}',
                              style: inter(
                                14,
                                20,
                                color: const Color(0xFFC9C4E4),
                              ),
                            ),
                            AccountFigure(
                              accountId: id,
                              text: rupees(point.left).show(),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.sizeOf(context).width * 0.32,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.bottomRight,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text('Interest so far', style: quiet),
                              Text(
                                rupees(point.interest).show(),
                                style: sora(16, 22, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                RoadChart(
                  points: shown.points,
                  ghost: plain.points,
                  now: shown.now,
                  at: at,
                  onChanged: (i) => setState(() => _month = i),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(monthLabel(plan.startDate), style: quiet),
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (owed == 0 || ahead.isNotEmpty)
                        Flexible(
                          flex: 2,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              owed == 0
                                  ? 'Paid off'
                                  : 'Done by ${monthLabel(ahead.last.date)}',
                              style: quiet,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (owed > 0 && base.isEmpty) ...[
          const SizedBox(height: 12),
          UiCard(
            onTap: () => openPlanSetup(context, account, plan: plan),
            child: Text(
              "The EMI doesn't cover each month's interest, so this loan "
              'would never end. Tap to change it.',
              style: inter(14, 20, color: ui.red),
            ),
          ),
        ],
        if (ahead.isNotEmpty) ...[
          const SizedBox(height: 12),
          Rise(
            index: 1,
            child: UiCard(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'What if I pay extra each month?',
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
                        style: sora(17, 24, color: ui.text),
                      ),
                    ],
                  ),
                  UiSlider(
                    value: _extra / 100 / maxExtra,
                    divisions: maxExtra ~/ 500,
                    color: UiPalette.pink,
                    label: 'Extra each month',
                    text: rupees(_extra).show(),
                    onChanged: (v) => setState(() {
                      _extra = (v * maxExtra / 500).round() * 50000;
                    }),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: _Effect(
                          'Done sooner by',
                          monthsLabel(sooner),
                          tint(UiPalette.primary, 12),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _Effect(
                          'Interest saved',
                          rupees(saved).show(),
                          tint(UiPalette.greenFill, 14),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        if (owed > 0 && next != null) ...[
          const SizedBox(height: 12),
          Rise(
            index: 2,
            child: UiCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: UiRow(
                leading: UiIconBox(
                  Icons.calendar_month_rounded,
                  accountColor(account),
                ),
                title: next.isBefore(today) ? 'EMI waiting' : 'Next EMI',
                subtitle: next.isBefore(today)
                    ? 'Was due ${dayLabel(next)}'
                    : '${daysUntil(next, today)}, ${dayLabel(next)}',
                subtitleColor: next.isBefore(today) ? ui.red : null,
                amount: rupees(
                  math.min(
                    emi,
                    owed + (base.isEmpty ? 0 : base.first.interest),
                  ),
                ).show(),
                detail: base.isEmpty
                    ? null
                    : '${rupees(base.first.interest).show()} interest',
              ),
            ),
          ),
        ],
        if (owed > 0) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: UiCta(
                  label: 'Pay now',
                  onTap: () => payLoan(context, ref, account, plan),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: UiButton(
                  label: 'Pay extra',
                  display: true,
                  background: ui.fill,
                  onTap: () =>
                      payLoan(context, ref, account, plan, extra: true),
                ),
              ),
            ],
          ),
        ],
        if (rows != null && owed > 0) ...[
          const SizedBox(height: 12),
          AddInterestRow(
            account: account,
            plan: plan,
            rows: rows,
            color: accountColor(account),
            worked: (day) => plan
                .loanInterest(
                  math.max(
                    0,
                    -balanceOn(
                      history.opening,
                      history.moves,
                      DateTime(day.year, day.month, day.day - 1),
                    ),
                  ),
                  day,
                )
                .amount,
          ),
        ],
        if (rows != null && !hasEarlierMonths(id, rows))
          PastInvite(account: account, plan: plan),
        if (rows != null)
          PlanHistory(
            accountId: id,
            rows: rows,
            asDebt: true,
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
}

/// The balance on a loan's plum card, flying in from its wallet card.
class AccountFigure extends StatelessWidget {
  const AccountFigure({super.key, required this.accountId, required this.text});

  final int accountId;
  final String text;

  @override
  Widget build(BuildContext context) => Hero(
    tag: 'account-$accountId',
    child: Material(
      type: MaterialType.transparency,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          maxLines: 1,
          style: sora(34, 44, color: Colors.white),
        ),
      ),
    ),
  );
}

class _Effect extends StatelessWidget {
  const _Effect(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: inter(13, 18, color: context.ui.text)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: sora(19, 28, color: context.ui.text)),
        ),
      ],
    ),
  );
}

/// What is left, month by month, down to nothing. Drag along it to read any
/// month; [ghost] is the same road without paying extra.
class RoadChart extends StatefulWidget {
  const RoadChart({
    super.key,
    required this.points,
    required this.ghost,
    required this.now,
    required this.at,
    required this.onChanged,
  });

  final List<RoadPoint> points;
  final List<RoadPoint> ghost;
  final int now;
  final int at;
  final ValueChanged<int> onChanged;

  @override
  State<RoadChart> createState() => _RoadChartState();
}

class _RoadChartState extends State<RoadChart>
    with SingleTickerProviderStateMixin {
  late final _draw = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm ? _draw.value = 1 : _draw.forward();
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  static const _inset = 16.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final span = math.max(1, widget.ghost.length - 1);
      final reach = box.maxWidth - _inset * 2;
      void read(double x) => widget.onChanged(
        ((x - _inset) / reach * span).round().clamp(
          0,
          widget.points.length - 1,
        ),
      );
      final p = widget.points[widget.at];
      return Semantics(
        slider: true,
        label: 'What is left, by month',
        value: '${monthLabel(p.date)}, ${rupees(p.left).show()}',
        increasedValue: 'Next month',
        decreasedValue: 'Previous month',
        onIncrease: widget.at < widget.points.length - 1
            ? () => widget.onChanged(widget.at + 1)
            : null,
        onDecrease: widget.at > 0
            ? () => widget.onChanged(widget.at - 1)
            : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => read(d.localPosition.dx),
          onHorizontalDragStart: (d) => read(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => read(d.localPosition.dx),
          child: AnimatedBuilder(
            animation: _draw,
            builder: (context, _) => CustomPaint(
              size: Size(box.maxWidth, 190),
              painter: _RoadPainter(
                points: widget.points,
                ghost: widget.ghost,
                at: widget.at,
                t: Curves.easeInOutCubic.transform(_draw.value),
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _RoadPainter extends CustomPainter {
  _RoadPainter({
    required this.points,
    required this.ghost,
    required this.at,
    required this.t,
  });

  final List<RoadPoint> points;
  final List<RoadPoint> ghost;
  final int at;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = _RoadChartState._inset;
    final span = math.max(1, ghost.length - 1);
    final top = [
      for (final p in [...points, ...ghost]) p.left,
    ].fold(1, math.max);
    Offset xy(int i, int left) => Offset(
      inset + i / span * (size.width - inset * 2),
      size.height - 12 - left / top * (size.height - 26),
    );
    Path line(List<RoadPoint> road) {
      final path = Path();
      for (final (i, p) in road.indexed) {
        final o = xy(i, p.left);
        i == 0 ? path.moveTo(o.dx, o.dy) : path.lineTo(o.dx, o.dy);
      }
      return path;
    }

    final road = line(points);
    if (!identical(points, ghost)) {
      final dashed = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..color = const Color(0x59FFFFFF);
      for (final m in line(ghost).computeMetrics()) {
        for (var d = 0.0; d < m.length; d += 10) {
          canvas.drawPath(m.extractPath(d, d + 4), dashed);
        }
      }
    }
    final last = xy(points.length - 1, points.last.left);
    canvas.drawPath(
      Path.from(road)
        ..lineTo(last.dx, size.height)
        ..lineTo(inset, size.height)
        ..close(),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFEC4899).withValues(alpha: 0.55 * t),
            const Color(0xFF6366F1).withValues(alpha: 0.05 * t),
          ],
        ).createShader(Offset.zero & size),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    for (final m in road.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * t), stroke);
    }

    final here = xy(at, points[at].left);
    canvas.drawRect(
      Rect.fromLTWH(here.dx - 1, 0, 2, size.height),
      Paint()..color = Color.fromRGBO(255, 255, 255, 0.35 * t),
    );
    final knob = RRect.fromRectAndRadius(
      Rect.fromCenter(center: here, width: 26 * t, height: 26 * t),
      Radius.circular(10 * t),
    );
    canvas
      ..drawShadow(Path()..addRRect(knob), Colors.black, 4, true)
      ..drawRRect(knob, Paint()..color = UiPalette.pink)
      ..drawRRect(knob.deflate(6 * t), Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_RoadPainter old) => true;
}

/// Records a payment on a loan: the next EMI, or something extra.
Future<void> payLoan(
  BuildContext context,
  WidgetRef ref,
  AccountRow account,
  AccountPlanRow plan, {
  bool extra = false,
}) => showUiSheet<void>(
  context,
  title: extra
      ? 'Pay extra'
      : plan.kind == PlanKind.loan
      ? 'Pay this EMI'
      : 'Pay this one',
  builder: (_) => _PaySheet(account: account, plan: plan, extra: extra),
);

class _PaySheet extends ConsumerStatefulWidget {
  const _PaySheet({
    required this.account,
    required this.plan,
    required this.extra,
  });

  final AccountRow account;
  final AccountPlanRow plan;
  final bool extra;

  @override
  ConsumerState<_PaySheet> createState() => _PaySheetState();
}

class _PaySheetState extends ConsumerState<_PaySheet> {
  late String _amount = widget.extra
      ? '0'
      : seedAmount(rupees(widget.plan.paymentMinor ?? 0));
  late int? _from = widget.plan.payFromAccountId;
  bool _saving = false;
  bool _done = false;

  bool get _loan => widget.plan.kind == PlanKind.loan;

  Future<void> _pay(int owed) async {
    final amount = Money.parse(_amount);
    if (amount.minor <= 0) {
      showUiToast(context, 'Enter an amount');
      return;
    }
    if (_loan && amount.minor > owed) {
      showUiToast(context, 'Only ${rupees(owed).show()} is left to pay');
      return;
    }
    if (_from == null) {
      showUiToast(context, 'Choose the account it is paid from');
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(planRepositoryProvider)
        .payNow(
          widget.account.id,
          amount,
          DateTime.now(),
          from: _from,
          countsAsNext: !widget.extra,
        );
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final balances = ref.watch(accountBalancesProvider);
    final owed = math.max(0, -(balances[widget.account.id]?.minor ?? 0));
    final others = (ref.watch(activeAccountsProvider).value ?? const [])
        .where((a) => a.id != widget.account.id && !a.isLiability)
        .toList();
    _from ??=
        (others.where((a) => a.isDefault).firstOrNull ?? others.firstOrNull)
            ?.id;
    final from = ref.watch(accountsByIdProvider)[_from];
    final next = widget.plan.nextPaymentDate;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.extra || next == null
                ? 'Comes straight off what you owe'
                : "Counts as the ${_loan ? 'EMI' : 'payment'} due "
                      "${dayLabel(next)}, so it isn't paid twice",
            textAlign: TextAlign.center,
            style: inter(13, 18, color: ui.dim),
          ),
          UiAmount(_amount),
          const SizedBox(height: 4),
          UiKeypad(
            onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: ui.fill,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Squash(
              sx: 0.98,
              sy: 0.95,
              onTap: () async {
                final picked = await pickPayFrom(
                  context,
                  accounts: others,
                  balances: balances,
                  selected: _from,
                );
                if (picked != null) setState(() => _from = picked);
              },
              child: UiRow(
                minHeight: 60,
                leading: from == null ? null : AccountBox(from, size: 40),
                title: from?.name ?? 'Choose an account',
                subtitle: from == null
                    ? null
                    : '${balances[from.id]?.show() ?? ''} in it',
                trailing: Icon(Icons.expand_more_rounded, color: ui.dim),
              ),
            ),
          ),
          const SizedBox(height: 12),
          UiCta(
            label: widget.extra
                ? 'Pay extra'
                : _loan
                ? 'Pay EMI'
                : 'Record payment',
            done: _done,
            onTap: _saving ? null : () => _pay(owed),
          ),
        ],
      ),
    );
  }
}
