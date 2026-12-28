import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/accounts/account_repository.dart';
import '../../../features/goals/goal_repository.dart';
import '../../../features/goals/goals_screen.dart'
    show goalColor, goalOutcome, goalSpan;
import '../widgets/macos_page.dart';

/// Savings goals, each filling as it is saved for, then the ones still to
/// start and the ones achieved before.
class MacosGoalsScreen extends ConsumerWidget {
  const MacosGoalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goals = ref.watch(activeGoalsProvider);
    final (:now, :coming, :earlier) = sortGoals(
      goals.value ?? const [],
      DateTime.now(),
    );
    final aside = now
        .where((g) => g.achievedAt == null)
        .fold(Money.zero, (s, g) => s + g.saved);

    return MacPage(
      title: 'Savings goals',
      trailing: aside.minor <= 0 ? null : MacAside('${aside.show()} put aside'),
      builder: (context, room) {
        if (!goals.hasValue) {
          return const SizedBox(height: 320, child: UiLoading());
        }
        if (goals.value!.isEmpty) {
          return const MacEmpty(
            icon: Icons.flag_rounded,
            message:
                'No savings goals yet. Start one on your iPhone and it shows '
                'up here after a sync.',
          );
        }
        final accounts = ref.watch(accountsByIdProvider);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (now.isNotEmpty)
              MacGrid(
                across: now.length == 1
                    ? 1
                    : room.width >= 1300
                    ? 3
                    : 2,
                height: 236,
                children: [
                  for (final (i, g) in now.indexed)
                    Rise(
                      key: ValueKey(g.id),
                      index: i,
                      child: _GoalTile(goal: g, accounts: accounts),
                    ),
                ],
              ),
            if (coming.isNotEmpty)
              _Group(
                title: 'Coming up',
                index: now.length,
                children: [
                  for (final g in coming)
                    MacRow(
                      minHeight: 64,
                      leading: _box(g, Icons.schedule_rounded),
                      title: g.name,
                      subtitle:
                          'Starts ${DateFormat('d MMMM y').format(g.startDate!)}',
                      amount: g.target.show(),
                    ),
                ],
              ),
            if (earlier.isNotEmpty)
              _Group(
                title: 'Achieved earlier',
                index: now.length + 1,
                children: [
                  for (final g in earlier)
                    MacRow(
                      minHeight: 64,
                      leading: _box(g, Icons.check_rounded),
                      title: g.name,
                      subtitle:
                          '${goalOutcome(g, accounts)}, ${_day(g.achievedAt!)}',
                      amount: g.saved.show(),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }

  Widget _box(SavingsGoalRow g, IconData icon) =>
      UiIconBox(icon, goalColor(g), size: 42, solid: true);
}

String _day(DateTime d) =>
    DateFormat(d.year == DateTime.now().year ? 'd MMMM' : 'd MMMM y').format(d);

class _Group extends StatelessWidget {
  const _Group({
    required this.title,
    required this.index,
    required this.children,
  });

  final String title;
  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MacHeading(title),
        Rise(
          index: index,
          child: UiCard(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
            child: UiDivided(children: children),
          ),
        ),
      ],
    ),
  );
}

class _GoalTile extends StatelessWidget {
  const _GoalTile({required this.goal, required this.accounts});

  final SavingsGoalRow goal;
  final Map<int, AccountRow> accounts;

  @override
  Widget build(BuildContext context) {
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
    final span =
        goalSpan(goal.startDate, goal.endDate) ??
        'Started ${DateFormat('d MMMM y').format(goal.createdAt)}';
    final status = switch (stage) {
      GoalStage.achieved => goalOutcome(goal, accounts),
      GoalStage.reached => 'Reached',
      GoalStage.late => 'Ended ${left.show()} short',
      _ => '${left.show()} to go',
    };
    return MergeSemantics(
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: tint(color, 15),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.centerLeft,
                child: SmoothFraction(
                  width: done ? 1 : goal.progressRatio,
                  child: Grow(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: done ? color : tint(color, 24),
                        borderRadius: done || goal.isComplete
                            ? null
                            : const BorderRadius.horizontal(
                                right: Radius.circular(28),
                              ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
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
                            Text(
                              done
                                  ? 'Achieved on ${_day(goal.achievedAt!)}'
                                  : span,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: inter(14, 20, color: fg),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: done ? Colors.white : color,
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Icon(
                          goal.isComplete || done
                              ? Icons.check_rounded
                              : goalIcon(goal.name),
                          size: 26,
                          color: done ? color : Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Flexible(
                        fit: FlexFit.tight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            MacFigure(goal.saved.show(), 36, color: fg),
                            Text(
                              status,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: inter(14, 20, color: fg),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      if (need == null)
                        _target(null, fg)
                      else
                        // Wraps before it squeezes what is saved.
                        Expanded(child: _target(need, fg)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _target(Money? need, Color fg) => Column(
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      if (goal.achievedAt == null && !goal.isComplete)
        Text(
          '${(goal.progressRatio * 100).floor()}%',
          style: sora(20, 26, color: fg),
        ),
      Text(
        need == null
            ? 'of ${goal.target.show()}'
            : '${need.show()} a month gets you there',
        textAlign: TextAlign.right,
        style: inter(14, 20, color: fg),
      ),
    ],
  );
}

/// Goals have no icon of their own, so this goes by the name.
IconData goalIcon(String name) {
  final s = name.toLowerCase();
  bool has(List<String> words) => words.any(s.contains);
  if (has(['emergency', 'rainy', 'safety'])) return Icons.shield_rounded;
  if (has(['laptop', 'computer', 'macbook'])) return Icons.laptop_mac_rounded;
  if (has(['phone', 'iphone'])) return Icons.smartphone_rounded;
  if (has(['gift', 'wedding', 'birthday'])) return Icons.redeem_rounded;
  if (has(['trip', 'travel', 'holiday', 'vacation', 'flight'])) {
    return Icons.flight_rounded;
  }
  if (has(['car', 'bike', 'scooter'])) return Icons.directions_car_rounded;
  if (has(['house', 'home', 'flat', 'rent'])) return Icons.home_rounded;
  if (has(['school', 'college', 'course', 'education'])) {
    return Icons.school_rounded;
  }
  return Icons.flag_rounded;
}
