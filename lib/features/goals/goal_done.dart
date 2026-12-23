import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_repository.dart';
import '../expenses/quick_add_screen.dart' show openQuickAddScreen;
import '../ledger/account_balance_provider.dart';
import '../plans/plan_look.dart' show monthsLabel;
import '../plans/plan_setup.dart' show pickPayFrom;
import 'goal_edit_screen.dart';
import 'goal_repository.dart';
import 'goals_screen.dart';

/// Asks what became of a reached goal's money, finishes the goal, and goes on
/// to what comes next.
Future<void> showUseGoal(BuildContext context, SavingsGoalRow goal) async {
  final navigator = Navigator.of(context);
  final spent = await showUiSheet<bool>(
    context,
    title: 'What did you do with ${goal.saved.show()}?',
    builder: (_) => _UseSheet(goal: goal),
  );
  if (spent == null || !navigator.mounted) return;
  if (spent) {
    await openQuickAddScreen(
      navigator.context,
      initialAmount: goal.saved,
      initialNote: goal.name,
    );
    if (!navigator.mounted) return;
  }
  openGoalDone(navigator.context, goal);
}

void openGoalDone(BuildContext context, SavingsGoalRow goal) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => GoalDoneScreen(goal: goal),
      ),
    );

class _UseSheet extends ConsumerStatefulWidget {
  const _UseSheet({required this.goal});

  final SavingsGoalRow goal;

  @override
  ConsumerState<_UseSheet> createState() => _UseSheetState();
}

class _UseSheetState extends ConsumerState<_UseSheet> {
  bool _spent = false;
  int? _from;
  late int? _to = widget.goal.toAccountId;
  bool _record = true;
  bool _log = false;
  bool _saving = false;
  bool _done = false;

  Future<void> _finish() async {
    final record = !_spent && _record;
    if (record && (_from == null || _to == null)) {
      showUiToast(context, 'Choose where it went');
      return;
    }
    if (record && _from == _to) {
      showUiToast(context, 'Pick two different accounts');
      return;
    }
    setState(() => _saving = true);
    await ref
        .read(goalRepositoryProvider)
        .achieve(
          widget.goal.id,
          _spent ? GoalOutcome.spent : GoalOutcome.moved,
          DateTime.now(),
          from: record ? _from : null,
          to: _spent ? null : _to,
        );
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick(context, _spent && _log);
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final accounts = ref.watch(activeAccountsProvider).value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final sources = accounts.where((a) => !a.isLiability).toList();
    _from ??=
        (sources.where((a) => a.isDefault && a.id != _to).firstOrNull ??
                sources.where((a) => a.id != _to).firstOrNull)
            ?.id;
    AccountRow? find(int? id) => accounts.where((a) => a.id == id).firstOrNull;
    final from = find(_from), to = find(_to);

    Widget pick(
      String label,
      AccountRow? account,
      List<AccountRow> choices,
      ValueChanged<int> then,
    ) => Squash(
      sx: 0.98,
      sy: 0.95,
      onTap: () async {
        final picked = await pickPayFrom(
          context,
          accounts: choices,
          balances: balances,
          selected: account?.id,
          title: label,
        );
        if (picked != null) setState(() => then(picked));
      },
      child: UiRow(
        leading: account == null
            ? UiIconBox(Icons.add_rounded, ui.dim, radius: 15)
            : AccountBox(account, radius: 15),
        title: label,
        subtitle: account?.name ?? 'Choose an account',
        amount: account == null ? null : balances[account.id]?.show(),
      ),
    );

    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiSegment(
            labels: const ['Moved it', 'Spent it'],
            index: _spent ? 1 : 0,
            onChanged: (i) => setState(() => _spent = i == 1),
          ),
          const SizedBox(height: 14),
          AnimatedSize(
            duration: context.calm
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
              decoration: BoxDecoration(
                color: ui.bg,
                borderRadius: BorderRadius.circular(24),
              ),
              child: UiDivided(
                children: _spent
                    ? [
                        UiSwitchRow(
                          title: 'Add it as an expense',
                          subtitle: 'Leave off if you already logged it',
                          value: _log,
                          onChanged: (v) => setState(() => _log = v),
                        ),
                      ]
                    : [
                        if (_record)
                          pick('From', from, sources, (v) => _from = v),
                        pick('To', to, accounts, (v) => _to = v),
                        UiSwitchRow(
                          title: 'Record the transfer',
                          subtitle: _record
                              ? 'So both balances stay right'
                              : 'You already logged it',
                          value: _record,
                          onChanged: (v) => setState(() => _record = v),
                        ),
                      ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          UiCta(
            label: 'Finish this goal',
            done: _done,
            onTap: _saving ? null : _finish,
          ),
        ],
      ),
    );
  }
}

/// "NPS goal achieved", and what should happen now.
class GoalDoneScreen extends ConsumerStatefulWidget {
  const GoalDoneScreen({super.key, required this.goal});

  final SavingsGoalRow goal;

  @override
  ConsumerState<GoalDoneScreen> createState() => _GoalDoneScreenState();
}

class _GoalDoneScreenState extends ConsumerState<GoalDoneScreen> {
  int _next = 0;
  bool _saving = false;
  bool _done = false;

  Future<void> _go(SavingsGoalRow goal, bool dated) async {
    final repo = ref.read(goalRepositoryProvider);
    if (_next == 1 && dated) {
      final navigator = Navigator.of(context);
      final next = nextStretch(goal.startDate, goal.endDate);
      navigator.pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => GoalEditScreen(
            carryFrom: goal,
            start: next?.start,
            end: next?.end,
          ),
        ),
      );
      return;
    }
    setState(() => _saving = true);
    if (_next == 0) await repo.carryOn(goal);
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  List<Widget> _started(BuildContext context, SavingsGoalRow next) => [
    Rise(
      index: 9,
      child: _Choice(
        icon: Icons.redo_rounded,
        color: const Color(0xFF0369A1),
        title: 'The next one is set',
        text: [
          next.target.show(),
          ?goalSpan(next.startDate, next.endDate),
        ].join(', '),
        selected: false,
        onTap: () => showGoalEditSheet(context, existing: next),
      ),
    ),
    const SizedBox(height: 16),
    UiCta(label: 'Done', onTap: () => Navigator.of(context).pop()),
  ];

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final goal =
        (ref.watch(activeGoalsProvider).value ?? const [])
            .where((g) => g.id == widget.goal.id)
            .firstOrNull ??
        widget.goal;
    // One set to repeat has already started again by now.
    final started = (ref.watch(activeGoalsProvider).value ?? const [])
        .where((g) => g.carriedFromId == goal.id)
        .firstOrNull;
    final accounts = ref.watch(accountsByIdProvider);
    final color = goalColor(goal);
    final at = goal.achievedAt ?? DateTime.now();
    final next = nextStretch(goal.startDate, goal.endDate);
    final dated = next != null;
    final from = goal.startDate ?? goal.createdAt;
    final months = monthsIn(from.isAfter(at) ? at : from, at);
    final early = goal.endDate == null
        ? 0
        : (goal.endDate!.year - at.year) * 12 + goal.endDate!.month - at.month;
    final outcome = goalOutcome(goal, accounts);
    final white = inter(14, 20, color: Colors.white);

    final choices = [
      (
        Icons.redo_rounded,
        const Color(0xFF0369A1),
        dated && monthsIn(goal.startDate!, goal.endDate!) == 12
            ? 'Carry on next year'
            : 'Start it again',
        dated
            ? '${goal.target.show()} again, '
                  '${goalSpan(next.start, next.end)}'
            : '${goal.target.show()} again, from nothing',
      ),
      if (dated)
        (
          Icons.tune_rounded,
          const Color(0xFF7C3AED),
          'Carry on with changes',
          'A new amount or new dates',
        ),
      (
        Icons.task_alt_rounded,
        const Color(0xFF15803D),
        'Leave it finished',
        'It stays under Achieved earlier',
      ),
    ];
    final labels = [
      choices.first.$3,
      if (dated) 'Change and carry on',
      'Finish',
    ];
    // Leaving it finished is always the last one.
    final last = choices.length - 1;

    return UiLightStatusBar(
      child: Scaffold(
        body: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Stack(
              children: [
                Positioned.fill(
                  bottom: 60,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AngleGradient(
                        150,
                        colors: [
                          Color.lerp(color, Colors.black, 0.16)!,
                          color,
                          UiPalette.primary,
                        ],
                        stops: const [0, 0.6, 1.25],
                      ),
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
                        24,
                      ),
                      child: Column(
                        children: [
                          const UiTopBar(title: '', onColor: true, close: true),
                          const SizedBox(height: 4),
                          _Badge(color: color),
                          const SizedBox(height: 18),
                          Rise(
                            index: 6,
                            child: Text(
                              '${goal.name} achieved',
                              textAlign: TextAlign.center,
                              style: sora(25, 34, color: Colors.white),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Rise(
                            index: 7,
                            child: Text(
                              goal.outcome == GoalOutcome.spent
                                  ? '${goal.saved.show()} put to use'
                                  : '${goal.saved.show()} '
                                        '${outcome[0].toLowerCase()}'
                                        '${outcome.substring(1)}',
                              textAlign: TextAlign.center,
                              style: white,
                            ),
                          ),
                          const SizedBox(height: 20),
                          Rise(
                            index: 8,
                            child: Row(
                              children: [
                                Expanded(
                                  child: _Stat(
                                    monthsLabel(months),
                                    'to save it',
                                  ),
                                ),
                                if (early > 0) ...[
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: _Stat(
                                      monthsLabel(early),
                                      'before the deadline',
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(
                        uiGutter,
                        20,
                        uiGutter,
                        0,
                      ),
                      decoration: BoxDecoration(
                        color: ui.bg,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(34),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
                            child: Text(
                              'What next?',
                              style: sora(
                                18,
                                24,
                                weight: FontWeight.w600,
                                color: ui.text,
                              ),
                            ),
                          ),
                          if (started != null)
                            ..._started(context, started)
                          else ...[
                            for (final (i, c) in choices.indexed)
                              Padding(
                                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                                child: Rise(
                                  index: 9 + i,
                                  child: _Choice(
                                    icon: c.$1,
                                    color: c.$2,
                                    title: c.$3,
                                    text: c.$4,
                                    selected: _next == (i == last ? 2 : i),
                                    onTap: () => setState(
                                      () => _next = i == last ? 2 : i,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 16),
                            UiCta(
                              label: labels[_next == 2 ? last : _next],
                              done: _done,
                              onTap: _saving ? null : () => _go(goal, dated),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label);

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0x29FFFFFF),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: sora(19, 26, color: Colors.white)),
        ),
        Text(
          label,
          textAlign: TextAlign.center,
          style: inter(13, 18, color: Colors.white),
        ),
      ],
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      selected: selected,
      sx: 0.97,
      sy: 0.92,
      child: AnimatedContainer(
        duration: context.calm
            ? Duration.zero
            : const Duration(milliseconds: 260),
        padding: const EdgeInsets.fromLTRB(14, 5, 14, 5),
        decoration: BoxDecoration(
          color: ui.card,
          borderRadius: BorderRadius.circular(26),
          boxShadow: ui.cardShadow,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          border: selected
              ? Border.all(color: UiPalette.primary, width: 2.5)
              : ui.cardBorder,
        ),
        child: UiRow(
          leading: UiIconBox(icon, color, size: 46, radius: 16, solid: true),
          title: title,
          subtitle: text,
        ),
      ),
    );
  }
}

/// The trophy, spinning up to size.
class _Badge extends StatefulWidget {
  const _Badge({required this.color});

  final Color color;

  @override
  State<_Badge> createState() => _BadgeState();
}

class _BadgeState extends State<_Badge> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: Container(
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(42),
      ),
      child: Icon(Icons.emoji_events_rounded, size: 58, color: widget.color),
    ),
    builder: (context, child) {
      final t = const Interval(
        0.14,
        1,
        curve: SpringCurve.bounce,
      ).transform(_c.value);
      return Transform.rotate(
        angle: -0.87 * (1 - t),
        child: Transform.scale(scale: t < 0 ? 0 : t, child: child),
      );
    },
  );
}
