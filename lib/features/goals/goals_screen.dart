import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import 'goal_repository.dart';

/// Goals have no colour of their own, so each keeps one picked by its id —
/// it stays put when others are added or archived.
Color goalColor(SavingsGoalRow g) => const [
  Color(0xFF4F46E5),
  Color(0xFFDB2777),
  Color(0xFF0F766E),
  Color(0xFFB45309),
  Color(0xFF7C3AED),
  Color(0xFF0369A1),
][(g.id - 1) % 6];

String _remaining(SavingsGoalRow g) => g.isComplete
    ? 'Started ${DateFormat('d MMMM y').format(g.createdAt)}'
    : '${(g.target - g.saved).show()} to go';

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
                  children: [
                    for (final (i, g) in goals.indexed)
                      Padding(
                        padding: EdgeInsets.only(top: i == 0 ? 0 : 14),
                        child: Rise(
                          index: i,
                          child: _GoalCard(goal: g, large: i == 0),
                        ),
                      ),
                  ],
                ),
        );
  }
}

/// A goal as a tile that fills from the left as it's saved for.
class _GoalCard extends ConsumerWidget {
  const _GoalCard({required this.goal, required this.large, this.onTap});

  final SavingsGoalRow goal;
  final bool large;

  /// Null opens the goal; the goal's own screen shows the same card, still.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final color = goalColor(goal);
    final done = goal.isComplete;
    final pct = '${(goal.progressRatio * 100).round()}%';
    final text = inter(14, 20, color: ui.text);
    final card = Squash(
      onTap:
          onTap ??
          () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => GoalDetailScreen(goal: goal)),
          ),
      sx: 0.97,
      sy: 0.95,
      label:
          '${goal.name}, ${goal.saved.show()} of ${goal.target.show()}, $pct',
      child: Container(
        constraints: BoxConstraints(minHeight: large ? 248 : 176),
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
                child: FractionallySizedBox(
                  widthFactor: goal.progressRatio,
                  heightFactor: 1,
                  child: Grow(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tint(color, 24),
                        borderRadius: done
                            ? null
                            : const BorderRadius.horizontal(
                                right: Radius.circular(26),
                              ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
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
                                color: ui.text,
                              ),
                            ),
                            Text(
                              _remaining(goal),
                              style: inter(13, 20, color: ui.text),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (done)
                        UiIconBox(
                          Icons.check_rounded,
                          color,
                          size: 54,
                          radius: 20,
                          solid: true,
                          iconSize: 28,
                        )
                      else
                        // Its button sits on top, outside the card's own.
                        const SizedBox.square(dimension: 54),
                    ],
                  ),
                  SizedBox(height: large ? 74 : 23),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingText(
                      goal.saved.show(),
                      fromZero: false,
                      style: large
                          ? sora(46, 60, color: ui.text, tracking: -0.04)
                          : sora(30, 39, color: ui.text, tracking: -0.04),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          done ? 'Goal reached' : 'of ${goal.target.show()}',
                          style: text,
                        ),
                      ),
                      Text(
                        pct,
                        style: inter(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (done) return card;
    return Stack(
      children: [
        card,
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
      ],
    );
  }
}

class GoalDetailScreen extends ConsumerWidget {
  const GoalDetailScreen({super.key, required this.goal});
  final SavingsGoalRow goal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Re-reads the live row from the active-goals stream so the screen
    // reflects contributions made from here without a manual refresh; falls
    // back to the row passed in until the stream's first emission arrives.
    final live =
        ref
            .watch(activeGoalsProvider)
            .value
            ?.where((g) => g.id == goal.id)
            .cast<SavingsGoalRow?>()
            .firstOrNull ??
        goal;
    void edit() => showGoalEditSheet(context, existing: live);

    return UiPage(
      title: live.name,
      white: true,
      gutter: 20,
      actions: [
        UiIconButton(
          icon: Icons.edit_rounded,
          label: 'Edit goal',
          background: context.ui.fill,
          onTap: edit,
        ),
      ],
      children: [
        Rise(
          child: _GoalCard(goal: live, large: true, onTap: edit),
        ),
        const SizedBox(height: 14),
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
            UiFact('Started', DateFormat('d MMMM y').format(live.createdAt)),
          ],
        ),
      ],
    );
  }
}

/// Create (no [existing]) or edit a goal: name, target amount, archive.
Future<int?> showGoalEditSheet(
  BuildContext context, {
  SavingsGoalRow? existing,
}) => showUiSheet<int>(
  context,
  title: existing == null ? 'New savings goal' : 'Edit goal',
  builder: (_) => _GoalEditSheet(existing: existing),
);

class _GoalEditSheet extends ConsumerStatefulWidget {
  const _GoalEditSheet({this.existing});
  final SavingsGoalRow? existing;

  @override
  ConsumerState<_GoalEditSheet> createState() => _GoalEditSheetState();
}

class _GoalEditSheetState extends ConsumerState<_GoalEditSheet> {
  late final _name = TextEditingController(text: widget.existing?.name ?? '');
  final _nameFocusNode = FocusNode();
  late String _target = seedAmount(widget.existing?.target);
  bool _saving = false;
  bool _done = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    // The number pad gives way to the phone's keyboard while naming.
    _nameFocusNode.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _nameFocusNode.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showUiToast(context, 'Enter a goal name');
      return;
    }
    final target = Money.parse(_target);
    if (target.minor <= 0) {
      showUiToast(context, 'Enter a target amount');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(goalRepositoryProvider);
    final int id;
    if (_isEdit) {
      id = widget.existing!.id;
      await repo.update(id, name: name, target: target);
    } else {
      id = await repo.create(name: name, target: target);
    }
    if (!mounted) return;
    setState(() => _done = true);
    if (!context.calm) await Future<void>.delayed(UiCta.doneHold);
    if (!mounted) return;
    Navigator.of(context).pop(id);
  }

  Future<void> _archive() async {
    await ref
        .read(goalRepositoryProvider)
        .setArchived(widget.existing!.id, true);
    if (!mounted) return;
    Navigator.of(context)
      ..pop() // the edit sheet
      ..pop(); // the detail screen — nothing left to show for an archived goal
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final naming = _nameFocusNode.hasFocus;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          UiField(
            controller: _name,
            focusNode: _nameFocusNode,
            label: 'Name',
            hint: 'New laptop, Emergency fund',
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 16),
          Text(
            'Target',
            textAlign: TextAlign.center,
            style: inter(13, 18, color: ui.dim),
          ),
          Squash(
            onTap: _nameFocusNode.unfocus,
            label: 'Target amount, ₹${groupTyped(_target)}',
            child: UiAmount(_target),
          ),
          if (!naming) ...[
            const SizedBox(height: 8),
            UiKeypad(
              onKey: (k) =>
                  setState(() => _target = applyAmountKey(_target, k)),
            ),
          ],
          const SizedBox(height: 12),
          UiCta(
            label: _isEdit ? 'Save goal' : 'Add goal',
            done: _done,
            onTap: _saving ? null : _save,
          ),
          if (_isEdit)
            UiTextButton(
              label: 'Archive this goal',
              color: ui.dim,
              onTap: _archive,
            ),
        ],
      ),
    );
  }
}
