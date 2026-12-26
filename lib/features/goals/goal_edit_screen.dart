import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_picker_sheet.dart';
import '../accounts/account_repository.dart';
import '../ledger/account_balance_provider.dart';
import '../plans/plan_setup.dart' show PlanRow;
import 'goal_repository.dart';
import 'goals_screen.dart' show goalSpan;

/// Create (no [existing]) or edit a goal.
Future<void> showGoalEditSheet(
  BuildContext context, {
  SavingsGoalRow? existing,
}) => Navigator.of(context).push<void>(
  MaterialPageRoute(builder: (_) => GoalEditScreen(existing: existing)),
);

/// A goal's name, target, the months it is for, and what happens once it is
/// reached. [carryFrom] starts a new one from an achieved goal, for [start]
/// to [end].
class GoalEditScreen extends ConsumerStatefulWidget {
  const GoalEditScreen({
    super.key,
    this.existing,
    this.carryFrom,
    this.start,
    this.end,
  });

  final SavingsGoalRow? existing;
  final SavingsGoalRow? carryFrom;
  final DateTime? start;
  final DateTime? end;

  @override
  ConsumerState<GoalEditScreen> createState() => _GoalEditScreenState();
}

class _GoalEditScreenState extends ConsumerState<GoalEditScreen> {
  final _now = DateTime.now();
  late final SavingsGoalRow? _from = widget.existing ?? widget.carryFrom;
  late final _name = TextEditingController(text: _from?.name ?? '');
  late int _target = _from?.targetMinor ?? 0;
  late int? _to = _from?.toAccountId;
  late bool _repeats = _from?.repeats ?? false;

  /// First of the first month, and first of the last month. Null together for
  /// a goal without a time frame.
  DateTime? _start, _end;

  /// "My dates" was chosen, even while they still match one of the others.
  bool _own = false;
  bool _saving = false;
  bool _done = false;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final start = widget.start ?? widget.existing?.startDate;
    final end = widget.end ?? widget.existing?.endDate;
    if (start != null && end != null) {
      _start = DateTime(start.year, start.month);
      _end = DateTime(end.year, end.month);
    } else if (!_isEdit && widget.carryFrom == null) {
      _pick(1);
    }
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  (DateTime, DateTime) _span(int choice) {
    if (choice == 0) return (DateTime(_now.year), DateTime(_now.year, 12));
    final year = _now.month >= 4 ? _now.year : _now.year - 1;
    return (DateTime(year, 4), DateTime(year + 1, 3));
  }

  void _pick(int choice) {
    _own = choice == 2;
    if (_own) return;
    final (a, b) = _span(choice);
    _start = a;
    _end = b;
  }

  /// This year, April to March, or the user's own months.
  int get _choice {
    if (_own) return 2;
    for (final i in [0, 1]) {
      if (_span(i) == (_start, _end)) return i;
    }
    return 2;
  }

  void _step({required bool first, required int by}) => setState(() {
    _own = true;
    if (first) {
      final next = DateTime(_start!.year, _start!.month + by);
      if (!next.isAfter(_end!) && monthsIn(next, _end!) <= 60) _start = next;
    } else {
      final next = DateTime(_end!.year, _end!.month + by);
      final past = next.isBefore(DateTime(_now.year, _now.month));
      if (!next.isBefore(_start!) && !past && monthsIn(_start!, next) <= 60) {
        _end = next;
      }
    }
  });

  Future<void> _editTarget() async {
    final amount = await showUiAmountSheet(
      context,
      initial: Money.fromMinor(_target),
      title: 'How much to save?',
      action: 'Use this',
    );
    if (amount != null) setState(() => _target = amount.minor);
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      showUiToast(context, 'Enter a goal name');
      return;
    }
    if (_target <= 0) {
      showUiToast(context, 'Enter how much to save');
      return;
    }
    setState(() => _saving = true);
    final repo = ref.read(goalRepositoryProvider);
    final last = _end == null ? null : DateTime(_end!.year, _end!.month + 1, 0);
    if (_isEdit) {
      final id = widget.existing!.id;
      await repo.update(id, name: name, target: Money.fromMinor(_target));
      await repo.setPlan(
        id,
        startDate: _start,
        endDate: last,
        toAccountId: _to,
        repeats: _repeats,
      );
    } else {
      await repo.create(
        name: name,
        target: Money.fromMinor(_target),
        startDate: _start,
        endDate: last,
        toAccountId: _to,
        repeats: _repeats,
        carriedFromId: widget.carryFrom?.id,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick<void>(context);
  }

  Future<void> _archive() async {
    final goal = widget.existing!;
    final yes = await confirmUi(
      context,
      icon: Icons.archive_rounded,
      color: const Color(0xFFB45309),
      title: 'Archive ${goal.name}?',
      message: 'It leaves your goals, with ${goal.saved.show()} saved in it.',
      action: 'Archive',
    );
    if (!yes) return;
    await ref.read(goalRepositoryProvider).setArchived(goal.id, true);
    if (!mounted) return;
    Navigator.of(context)
      ..pop() // this form
      ..pop(); // the goal's page — nothing left to show for an archived goal
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final accounts = ref.watch(activeAccountsProvider).value ?? const [];
    final balances = ref.watch(accountBalancesProvider);
    final to = ref.watch(accountsByIdProvider)[_to];
    final start = _start, end = _end;
    final last = end == null ? null : DateTime(end.year, end.month + 1, 0);
    final left = _target - (widget.existing?.savedMinor ?? 0);
    final need = monthlyNeed(left, start, last, _now);
    final future =
        start != null && start.isAfter(DateTime(_now.year, _now.month));
    final months = end == null
        ? 0
        : monthsIn(future ? start : DateTime(_now.year, _now.month), end);
    final next = nextStretch(start, last);
    final month = DateFormat('MMMM y');
    String count(int n) => n == 1 ? '1 month' : '$n months';

    return UiFooterPage(
      title: _isEdit
          ? 'Edit goal'
          : widget.carryFrom != null
          ? 'Carry it on'
          : 'New goal',
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  end == null
                      ? 'No time frame'
                      : left <= 0 && _target > 0
                      ? 'Nothing left to put aside'
                      : future
                      ? 'Starts in ${month.format(start)}, ${count(months)}'
                      : 'To get there, ${count(months)} left',
                  style: inter(13, 18, color: ui.dim),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: need == null
                      ? Text(
                          left <= 0 && _target > 0
                              ? 'Already saved'
                              : Money.fromMinor(_target).show(),
                          style: sora(24, 32, color: ui.text),
                        )
                      : RollingText(
                          '${need.show()} a month',
                          fromZero: false,
                          style: sora(24, 32, color: ui.text),
                        ),
                ),
              ],
            ),
          ),
          UiCta(
            label: _isEdit ? 'Save goal' : 'Create goal',
            done: _done,
            onTap: _saving ? null : _save,
          ),
        ],
      ),
      children: [
        UiField(
          controller: _name,
          label: 'Name',
          hint: 'NPS for this year, New laptop',
          capitalization: TextCapitalization.sentences,
        ),
        const SizedBox(height: 12),
        UiCard(
          radius: 26,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          onTap: _editTarget,
          label:
              'Amount to save, ${Money.fromMinor(_target).show()}. '
              'Tap to change',
          child: Row(
            children: [
              to == null
                  ? const UiIconBox(
                      Icons.flag_rounded,
                      Color(0xFF0369A1),
                      size: 46,
                      radius: 16,
                      solid: true,
                    )
                  : AccountBox(to, size: 46, radius: 16, solid: true),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Amount to save', style: inter(13, 18, color: ui.dim)),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        Money.fromMinor(_target).show(),
                        style: sora(26, 34, color: ui.text),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Icon(Icons.edit_rounded, size: 20, color: ui.dim),
            ],
          ),
        ),
        const UiFormLabel('When is it for?'),
        if (start == null || end == null)
          UiSettingsCard(
            children: [
              PlanRow(
                title: 'Give it a time frame',
                subtitle: 'Shows what to save each month',
                onTap: () => setState(() => _pick(1)),
              ),
            ],
          )
        else ...[
          UiSegment(
            labels: const ['This year', 'April to March', 'My dates'],
            index: _choice,
            onChanged: (i) => setState(() => _pick(i)),
          ),
          const SizedBox(height: 12),
          UiCard(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
            child: Column(
              children: [
                _MonthStep(
                  label: 'From',
                  value: month.format(start),
                  onStep: (by) => _step(first: true, by: by),
                ),
                Divider(height: 1, color: ui.line),
                _MonthStep(
                  label: 'To',
                  value: month.format(end),
                  onStep: (by) => _step(first: false, by: by),
                ),
                const SizedBox(height: 12),
                _MonthBars(start: start, end: end, now: _now),
              ],
            ),
          ),
          UiTextButton(
            label: 'No time frame',
            color: ui.dim,
            height: 44,
            onTap: () => setState(() => _start = _end = null),
          ),
        ],
        UiFormLabel('When you reach it', top: start == null ? 18 : 6),
        UiSettingsCard(
          children: [
            PlanRow(
              title: 'Move it to',
              subtitle: to == null
                  ? 'You choose when you get there'
                  : '${to.name}. You confirm before anything moves',
              onTap: () async {
                final picked = await showAccountPickerSheet(
                  context,
                  accounts: accounts,
                  selected: _to,
                  balances: balances,
                  title: 'Move it to',
                );
                if (picked == null) return;
                setState(() => _to = picked == noAccountChoice ? null : picked);
              },
            ),
            UiSwitchRow(
              title: 'Start again after that',
              subtitle: next == null
                  ? 'The same amount, from nothing'
                  : 'Same amount, ${goalSpan(next.start, next.end, short: true)}',
              value: _repeats,
              onChanged: (v) => setState(() => _repeats = v),
            ),
          ],
        ),
        if (_isEdit)
          UiTextButton(
            label: 'Archive this goal',
            color: ui.dim,
            height: 56,
            onTap: _archive,
          ),
      ],
    );
  }
}

class _MonthStep extends StatelessWidget {
  const _MonthStep({
    required this.label,
    required this.value,
    required this.onStep,
  });

  final String label;
  final String value;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 58),
      child: Row(
        children: [
          UiIconButton(
            icon: Icons.chevron_left_rounded,
            label: '$label, a month earlier',
            background: ui.fill,
            onTap: () => onStep(-1),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Column(
                children: [
                  Text(label, style: inter(13, 18, color: ui.dim)),
                  Pop(
                    trigger: value,
                    amount: 1.06,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        value,
                        style: sora(
                          17,
                          24,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          UiIconButton(
            icon: Icons.chevron_right_rounded,
            label: '$label, a month later',
            background: ui.fill,
            onTap: () => onStep(1),
          ),
        ],
      ),
    );
  }
}

/// One bar a month: gone, this one, still to come.
class _MonthBars extends StatelessWidget {
  const _MonthBars({required this.start, required this.end, required this.now});

  final DateTime start;
  final DateTime end;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    const color = Color(0xFF0369A1);
    final n = monthsIn(start, end);
    final here = monthsIn(start, DateTime(now.year, now.month)) - 1;
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 420);
    return ExcludeSemantics(
      child: SizedBox(
        height: 26,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < n; i++) ...[
              if (i > 0) SizedBox(width: n > 30 ? 1 : 3),
              Expanded(
                child: AnimatedContainer(
                  duration: d,
                  curve: Curves.easeOutCubic,
                  height: i == here
                      ? 26
                      : i < here
                      ? 16
                      : 10,
                  decoration: BoxDecoration(
                    color: i == here
                        ? ui.icon(color)
                        : i < here
                        ? tint(ui.icon(color), 35)
                        : ui.fill,
                    borderRadius: BorderRadius.circular(n > 30 ? 2 : 5),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
