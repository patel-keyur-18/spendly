import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import 'goal_done.dart';
import 'goal_edit_screen.dart';
import 'goal_repository.dart';

export 'goal_edit_screen.dart' show showGoalEditSheet;

/// Goals have no colour of their own, so each keeps one picked by its id —
/// it stays put when others are added or archived. One carried on keeps the
/// colour it had.
Color goalColor(SavingsGoalRow g) => const [
  Color(0xFF4F46E5),
  Color(0xFFDB2777),
  Color(0xFF0F766E),
  Color(0xFFB45309),
  Color(0xFF7C3AED),
  Color(0xFF0369A1),
][((g.carriedFromId ?? g.id) - 1) % 6];

/// "April 2026 to March 2027", or null for a goal without dates.
String? goalSpan(DateTime? start, DateTime? end, {bool short = false}) {
  if (start == null || end == null) return null;
  final f = DateFormat(short ? 'MMM y' : 'MMMM y');
  return monthsIn(start, end) == 1
      ? f.format(end)
      : '${f.format(start)} to ${f.format(end)}';
}

/// Adds to ([isAdd]) or takes from a goal's saved total.
Future<void> _adjust(
  BuildContext context,
  WidgetRef ref,
  SavingsGoalRow goal, {
  required bool isAdd,
}) async {
  final amount = await showUiAmountSheet(
    context,
    title: isAdd ? 'Add to ${goal.name}' : 'Take out of ${goal.name}',
    action: isAdd ? 'Add money' : 'Take money out',
  );
  if (amount == null || amount.minor <= 0) return;
  await ref
      .read(goalRepositoryProvider)
      .adjustSaved(goal.id, isAdd ? amount : Money.fromMinor(-amount.minor));
}

/// Savings goals (Phase 7) — a target amount the user is putting money
/// aside for, with a manually-adjusted running total. Reached from Profile.
class GoalsScreen extends ConsumerWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Savings goals';
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add a goal',
        background: context.ui.fill,
        onTap: () => showGoalEditSheet(context),
      ),
    ];
    return ref
        .watch(activeGoalsProvider)
        .when(
          loading: () => UiStatePage(
            title: title,
            actions: actions,
            white: true,
            child: const UiLoading(),
          ),
          error: (e, _) => UiStatePage(
            title: title,
            actions: actions,
            white: true,
            child: UiError(
              message: "Couldn't load goals.",
              onRetry: () => ref.invalidate(activeGoalsProvider),
            ),
          ),
          data: (goals) => goals.isEmpty
              ? UiStatePage(
                  title: title,
                  actions: actions,
                  white: true,
                  child: UiEmpty(
                    icon: Icons.flag_rounded,
                    message:
                        'No savings goals yet. Set one for a trip, a laptop '
                        'or a rainy day, and watch it fill up.',
                    action: 'Add a goal',
                    onAction: () => showGoalEditSheet(context),
                  ),
                )
              : UiPage(
                  title: title,
                  actions: actions,
                  white: true,
                  gutter: 20,
                  children: _sections(context, ref, goals),
                ),
        );
  }

  List<Widget> _sections(
    BuildContext context,
    WidgetRef ref,
    List<SavingsGoalRow> goals,
  ) {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final accounts = ref.watch(accountsByIdProvider);
    final carried = {for (final g in goals) ?g.carriedFromId: g};

    // An achieved goal keeps its tile until its own time is up, then joins
    // the ones before it.
    bool current(SavingsGoalRow g) => g.endDate != null
        ? !today.isAfter(g.endDate!)
        : today.difference(DateUtils.dateOnly(g.achievedAt!)).inDays < 30;
    final tiles = <SavingsGoalRow>[], coming = <SavingsGoalRow>[];
    final earlier = <SavingsGoalRow>[];
    for (final g in goals) {
      final stage = goalStage(g, now);
      (stage == GoalStage.coming
              ? coming
              : stage == GoalStage.achieved && !current(g)
              ? earlier
              : tiles)
          .add(g);
    }
    // What needs something from the user comes first.
    int rank(SavingsGoalRow g) => switch (goalStage(g, now)) {
      GoalStage.reached => 0,
      GoalStage.late => 1,
      GoalStage.achieved => 2,
      _ => 3,
    };
    final order = {for (final (i, g) in tiles.indexed) g.id: i};
    tiles.sort((a, b) {
      final r = rank(a) - rank(b);
      return r != 0 ? r : order[a.id]! - order[b.id]!;
    });
    earlier.sort((a, b) => b.achievedAt!.compareTo(a.achievedAt!));

    return [
      for (final (i, g) in tiles.indexed)
        Padding(
          key: ValueKey(g.id),
          padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
          child: Rise(
            index: i,
            child: GoalCard(goal: g, large: i == 0, next: carried[g.id]),
          ),
        ),
      if (coming.isNotEmpty) ...[
        const UiSection('Coming up'),
        _List(
          children: [
            for (final g in coming)
              _Row(
                goal: g,
                icon: Icons.schedule_rounded,
                under: 'Starts ${DateFormat('d MMMM y').format(g.startDate!)}',
              ),
          ],
        ),
      ],
      if (earlier.isNotEmpty) ...[
        const UiSection('Achieved earlier'),
        _List(
          children: [
            for (final g in earlier)
              _Row(
                goal: g,
                icon: Icons.check_rounded,
                under:
                    '${goalOutcome(g, accounts)}, '
                    '${_dayYear(g.achievedAt!)}',
              ),
          ],
        ),
      ],
    ];
  }
}

String _dayYear(DateTime d) =>
    DateFormat(d.year == DateTime.now().year ? 'd MMMM' : 'd MMMM y').format(d);

/// "Moved to NPS", "Moved", "Spent".
String goalOutcome(SavingsGoalRow g, Map<int, AccountRow> accounts) {
  if (g.outcome == GoalOutcome.spent) return 'Spent';
  final to = accounts[g.toAccountId]?.name;
  return to == null ? 'Moved' : 'Moved to $to';
}

class _List extends StatelessWidget {
  const _List({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
    decoration: BoxDecoration(
      color: context.ui.bg,
      borderRadius: BorderRadius.circular(26),
    ),
    child: UiDivided(children: children),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.goal, required this.icon, required this.under});

  final SavingsGoalRow goal;
  final IconData icon;
  final String under;

  @override
  Widget build(BuildContext context) => Squash(
    sx: 0.98,
    sy: 0.95,
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => GoalDetailScreen(goal: goal)),
    ),
    child: UiRow(
      leading: UiIconBox(icon, goalColor(goal), radius: 15, solid: true),
      title: goal.name,
      subtitle: under,
      amount: (goal.achievedAt == null ? goal.target : goal.saved).show(),
    ),
  );
}

/// A goal as a tile that fills from the left as it's saved for, and turns
/// solid once it is achieved.
class GoalCard extends ConsumerWidget {
  const GoalCard({
    super.key,
    required this.goal,
    required this.large,
    this.next,
    this.onTap,
  });

  final SavingsGoalRow goal;
  final bool large;

  /// The goal carried on from this one, if any.
  final SavingsGoalRow? next;

  /// Null opens the goal; the goal's own screen shows the same card, still.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final now = DateTime.now();
    final color = goalColor(goal);
    final stage = goalStage(goal, now);
    final done = stage == GoalStage.achieved;
    final fg = done ? Colors.white : ui.text;
    final left = goal.target - goal.saved;
    final need = stage == GoalStage.saving
        ? monthlyNeed(left.minor, goal.startDate, goal.endDate, now)
        : null;
    final accounts = ref.watch(accountsByIdProvider);
    final pct = '${(goal.progressRatio * 100).round()}%';
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 600);

    final under = switch (stage) {
      GoalStage.achieved => 'Achieved on ${_dayYear(goal.achievedAt!)}',
      _ =>
        goalSpan(goal.startDate, goal.endDate) ??
            'Started ${DateFormat('d MMMM y').format(goal.createdAt)}',
    };
    final status = switch (stage) {
      GoalStage.achieved =>
        next == null
            ? goalOutcome(goal, accounts)
            : next!.startDate == null
            ? 'Started again'
            : 'Next one from ${DateFormat('MMMM y').format(next!.startDate!)}',
      GoalStage.reached => 'Reached. Ready to use',
      GoalStage.late => 'Ended ${left.show()} short',
      _ => '${left.show()} to go',
    };
    final action = switch (stage) {
      GoalStage.reached => ('Use the money', () => showUseGoal(context, goal)),
      GoalStage.late => ('Give it more time', () => _extend(context, ref)),
      GoalStage.achieved when next == null => (
        'Carry on',
        () => openGoalDone(context, goal),
      ),
      _ => null,
    };
    final size = large ? 40.0 : 36.0;

    final card = Builder(
      builder: (tile) => Squash(
        onTap:
            onTap ??
            () => pushGrowing<void>(
              tile,
              page: (_) => GoalDetailScreen(goal: goal),
              color: done ? color : tint(color, 20),
              radius: 34,
            ),
        sx: 0.97,
        sy: 0.95,
        label:
            '${goal.name}, ${goal.saved.show()} of ${goal.target.show()}, $pct, '
            '$under, $status',
        child: Container(
          constraints: BoxConstraints(minHeight: large ? 212 : 196),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: tint(color, 16),
            borderRadius: BorderRadius.circular(34),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SmoothFraction(
                    width: done ? 1 : goal.progressRatio,
                    child: Grow(
                      child: AnimatedContainer(
                        duration: d,
                        decoration: BoxDecoration(
                          color: done ? color : tint(color, 24),
                          borderRadius: goal.isComplete || done
                              ? null
                              : const BorderRadius.horizontal(
                                  right: Radius.circular(26),
                                ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              if (done && now.difference(goal.achievedAt!).inSeconds < 20)
                const Positioned.fill(child: _Shine()),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                goal.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: sora(
                                  18,
                                  26,
                                  weight: FontWeight.w600,
                                  color: fg,
                                ),
                              ),
                              Text(under, style: inter(13, 20, color: fg)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        switch (stage) {
                          GoalStage.achieved => _Stamp(
                            icon: Icons.check_rounded,
                            background: Colors.white,
                            color: color,
                            round: true,
                          ),
                          GoalStage.reached => _Stamp(
                            icon: Icons.flag_rounded,
                            background: color,
                            color: Colors.white,
                          ),
                          // Its button sits on top, outside the card's own.
                          _ => const SizedBox.square(dimension: 54),
                        },
                      ],
                    ),
                    SizedBox(height: large ? 26 : 30),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RollingText(
                        goal.saved.show(),
                        fromZero: false,
                        style: sora(
                          size,
                          size * 1.3,
                          color: fg,
                          tracking: -0.04,
                        ),
                      ),
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: action == null ? 20 : 46,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              status,
                              style: inter(14, 20, color: fg),
                            ),
                          ),
                          if (need != null) ...[
                            const SizedBox(width: 10),
                            Text(
                              '${need.show()} a month',
                              style: inter(
                                14,
                                20,
                                weight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          ] else if (action == null && !done)
                            Text(
                              pct,
                              style: inter(
                                14,
                                20,
                                weight: FontWeight.w600,
                                color: fg,
                              ),
                            ),
                          // Room for the button laid over this corner.
                          if (action != null)
                            Visibility.maintain(
                              visible: false,
                              child: ExcludeSemantics(
                                child: _Action(label: action.$1, color: color),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    final canAdd = stage == GoalStage.saving || stage == GoalStage.late;
    // On top of the card rather than inside it, so a screen reader can reach
    // each by itself.
    return Stack(
      children: [
        card,
        if (canAdd)
          Positioned(
            top: 20,
            right: 20,
            child: Squash(
              onTap: () => _adjust(context, ref, goal, isAdd: true),
              label: 'Add money to ${goal.name}',
              sx: 0.84,
              sy: 0.8,
              child: UiIconBox(
                Icons.add_rounded,
                color,
                size: 54,
                radius: 20,
                solid: true,
                iconSize: 28,
              ),
            ),
          ),
        if (action != null)
          Positioned(
            right: 20,
            bottom: 20,
            child: _Action(
              label: action.$1,
              color: color,
              onColor: done,
              onTap: action.$2,
              name: '${action.$1}, ${goal.name}',
            ),
          ),
      ],
    );
  }

  Future<void> _extend(BuildContext context, WidgetRef ref) async {
    final next = nextStretch(goal.startDate, goal.endDate)!;
    final yes = await confirmUi(
      context,
      icon: Icons.more_time_rounded,
      color: goalColor(goal),
      title: 'Give it more time?',
      message:
          '${goal.saved.show()} stays saved. It will run from '
          '${goalSpan(next.start, next.end)}.',
      keep: 'Not now',
      action: 'More time',
    );
    if (yes) await ref.read(goalRepositoryProvider).extend(goal);
  }
}

class _Stamp extends StatelessWidget {
  const _Stamp({
    required this.icon,
    required this.background,
    required this.color,
    this.round = false,
  });

  final IconData icon;
  final Color background;
  final Color color;
  final bool round;

  @override
  Widget build(BuildContext context) => Container(
    width: 54,
    height: 54,
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(round ? 27 : 20),
    ),
    child: Icon(icon, size: 26, color: color),
  );
}

class _Action extends StatelessWidget {
  const _Action({
    required this.label,
    required this.color,
    this.onColor = false,
    this.onTap,
    this.name,
  });

  final String label;
  final Color color;
  final bool onColor;
  final VoidCallback? onTap;
  final String? name;

  @override
  Widget build(BuildContext context) => Squash(
    onTap: onTap,
    label: name ?? label,
    sy: 0.86,
    child: Container(
      height: 46,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: onColor ? Colors.white : color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.2,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: inter(
                14,
                20,
                weight: FontWeight.w600,
                color: onColor ? color : Colors.white,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// One pass of light across a goal that was just achieved.
class _Shine extends StatefulWidget {
  const _Shine();

  @override
  State<_Shine> createState() => _ShineState();
}

class _ShineState extends State<_Shine> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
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
  Widget build(BuildContext context) => IgnorePointer(
    child: AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = const Interval(
          0.35,
          1,
          curve: Curves.easeInOut,
        ).transform(_c.value);
        if (t == 0 || t == 1) return const SizedBox();
        return FractionalTranslation(
          translation: Offset(-0.7 + 1.8 * t, 0),
          child: Transform.rotate(
            angle: 0.24,
            child: const FractionallySizedBox(
              widthFactor: 0.28,
              heightFactor: 1.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0x00FFFFFF),
                      Color(0x66FFFFFF),
                      Color(0x00FFFFFF),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goal});
  final SavingsGoalRow goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Re-reads the live row from the active-goals stream so the screen
    // reflects contributions made from here without a manual refresh; falls
    // back to the row passed in until the stream's first emission arrives.
    final goals = ref.watch(activeGoalsProvider).value;
    final live = goals?.where((g) => g.id == goal.id).firstOrNull ?? goal;
    final next = goals?.where((g) => g.carriedFromId == live.id).firstOrNull;
    final accounts = ref.watch(accountsByIdProvider);
    final now = DateTime.now();
    final stage = goalStage(live, now);
    final achieved = stage == GoalStage.achieved;
    final span = goalSpan(live.startDate, live.endDate, short: true);
    final need = monthlyNeed(
      live.targetMinor - live.savedMinor,
      live.startDate,
      live.endDate,
      now,
    );
    final to = accounts[live.toAccountId];

    return UiPage(
      title: live.name,
      white: true,
      gutter: 20,
      actions: [
        if (!achieved)
          UiIconButton(
            icon: Icons.edit_rounded,
            label: 'Edit goal',
            background: context.ui.fill,
            onTap: () => showGoalEditSheet(context, existing: live),
          ),
      ],
      children: [
        Rise(
          child: GoalCard(goal: live, large: true, next: next, onTap: () {}),
        ),
        const SizedBox(height: 14),
        if (!achieved)
          Row(
            children: [
              Expanded(
                child: UiButton(
                  label: 'Add money',
                  icon: Icons.add_rounded,
                  background: UiPalette.primary,
                  color: Colors.white,
                  onTap: () => _adjust(context, ref, live, isAdd: true),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: UiButton(
                  label: 'Take out',
                  icon: Icons.remove_rounded,
                  onTap: live.savedMinor <= 0
                      ? null
                      : () => _adjust(context, ref, live, isAdd: false),
                ),
              ),
            ],
          ),
        const SizedBox(height: 10),
        UiDivided(
          children: [
            UiFact('Target', live.target.show()),
            if (!live.isComplete)
              UiFact('Still to save', (live.target - live.saved).show()),
            if (need != null && !achieved)
              UiFact('To get there', '${need.show()} a month'),
            if (span != null) UiFact('For', span),
            if (achieved)
              UiFact(
                goalOutcome(live, accounts),
                DateFormat('d MMMM y').format(live.achievedAt!),
              )
            else if (to != null)
              UiFact('Goes to', to.name),
            UiFact('Started', DateFormat('d MMMM y').format(live.createdAt)),
          ],
        ),
        if (achieved)
          UiTextButton(
            label: 'It isn’t finished after all',
            color: context.ui.dim,
            height: 56,
            onTap: () async {
              final yes = await confirmUi(
                context,
                icon: Icons.undo_rounded,
                color: const Color(0xFFB45309),
                title: 'Open it again?',
                message:
                    'It goes back to reached and ready to use. A transfer you '
                    'recorded with it stays.',
                keep: 'Leave it',
                action: 'Open it',
              );
              if (yes) await ref.read(goalRepositoryProvider).reopen(live.id);
            },
          ),
      ],
    );
  }
}
