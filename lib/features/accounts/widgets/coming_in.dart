import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../expenses/recurring_schedule.dart';
import '../../ledger/income_screen.dart';
import '../../ledger/ledger_repository.dart';
import '../../plans/plan_look.dart' show daysUntil;

/// One payday still to come. Only the earliest of each series can be ticked:
/// the series moves on in order.
typedef Coming = ({LedgerEntryRow template, DateTime day, bool next});

/// Recurring income expected in [accountId] by the end of [now]'s month,
/// including any whose day has passed without being confirmed.
List<Coming> comingInto(
  int accountId,
  Iterable<LedgerEntryRow> templates,
  DateTime now,
) {
  final monthEnd = DateTime(now.year, now.month + 1, 0);
  return [
    for (final t in templates)
      if (t.accountId == accountId && t.isRecurring)
        for (final (i, day) in pendingOccurrences(
          nextDueDate: t.nextDueDate,
          recurrence: t.recurrence,
          endDate: t.recurrenceEndDate,
          anchorDay: t.date.day,
          now: monthEnd,
        ).indexed)
          (template: t, day: day, next: i == 0),
  ]..sort((a, b) => a.day.compareTo(b.day));
}

/// "+₹30,000 by 31 December" under an account's balance, opening into what
/// makes it up. Nothing at all when nothing is expected.
class ComingIn extends ConsumerStatefulWidget {
  const ComingIn({super.key, required this.accountId, required this.fallback});

  final int accountId;

  /// Shown in its place when nothing is coming.
  final Widget fallback;

  @override
  ConsumerState<ComingIn> createState() => _ComingInState();
}

class _ComingInState extends ConsumerState<ComingIn>
    with SingleTickerProviderStateMixin {
  bool _open = false;

  /// Ticked, and about to be added.
  final Set<int> _ticked = {};

  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.calm ? _pulse.stop() : _pulse.repeat();
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _tick(Coming c) async {
    final t = c.template;
    if (!_ticked.add(t.id)) return;
    setState(() {});
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(ledgerRepositoryProvider);
    if (!context.calm) {
      await Future<void>.delayed(const Duration(milliseconds: 420));
    }
    final id = await repo.confirmIncome(
      t,
      c.day,
      amount: t.amount,
      date: confirmSheetInitialDate(
        confirmOccurrence: c.day,
        existingDate: null,
      ),
      accountId: t.accountId,
      sourceLabel: t.sourceLabel,
      note: t.note,
    );
    if (mounted) setState(() => _ticked.remove(t.id));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${_name(t)} added'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.undoConfirmIncome(id, t),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final series = ref.watch(incomeRecurringSeriesProvider).value ?? const [];
    final coming = comingInto(
      widget.accountId,
      series.map((s) => s.template),
      now,
    );
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 560);
    if (coming.isEmpty) {
      return AnimatedSize(duration: d, child: widget.fallback);
    }
    final ui = context.ui;
    final total = coming.fold(Money.zero, (s, c) => s + c.template.amount);
    final last = coming.last.day;
    final late = DateUtils.dateOnly(last).isBefore(DateUtils.dateOnly(now));
    final text = late
        ? '+${total.show()} expected'
        : '+${total.show()} by ${DateFormat('d MMMM').format(last)}';
    return Column(
      children: [
        const SizedBox(height: 10),
        Squash(
          onTap: () => setState(() => _open = !_open),
          label: '${total.show()} still to come this month',
          hint: _open ? 'Hides what makes it up' : 'Shows what makes it up',
          sy: 0.86,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: glassOnColor,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _Dot(_pulse),
                const SizedBox(width: 8),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingText(
                      text,
                      fromZero: false,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: d,
                  curve: SpringCurve.bounce,
                  child: const Icon(
                    Icons.expand_more_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: d,
          curve: SpringCurve.settle,
          alignment: Alignment.topCenter,
          child: !_open
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: 14, bottom: 2),
                  child: Rise(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: ui.card,
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: UiDivided(
                        children: [
                          for (final c in coming)
                            _Row(
                              key: ValueKey(
                                '${c.template.id}-${c.day.toIso8601String()}',
                              ),
                              coming: c,
                              now: now,
                              ticked: c.next && _ticked.contains(c.template.id),
                              onTick: () => _tick(c),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}

String _name(LedgerEntryRow t) =>
    t.sourceLabel?.isNotEmpty == true ? t.sourceLabel! : 'Income';

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.coming,
    required this.now,
    required this.ticked,
    required this.onTick,
  });

  final Coming coming;
  final DateTime now;
  final bool ticked;
  final VoidCallback onTick;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final t = coming.template;
    return Row(
      children: [
        Expanded(
          child: Squash(
            sx: 0.98,
            sy: 0.95,
            // A different amount this time is one tap away.
            onTap: () => showIncomeConfirmSheet(
              context,
              template: t,
              occurrence: coming.day,
            ),
            child: UiRow(
              leading: UiIconBox(
                incomeIcon(t.sourceLabel),
                UiPalette.greenFill,
                size: 42,
              ),
              title: _name(t),
              subtitle:
                  '${daysUntil(coming.day, now)}, '
                  '${DateFormat('d MMM').format(coming.day)}',
              amount: '+${t.amount.show()}',
              amountColor: ui.green,
            ),
          ),
        ),
        if (coming.next) ...[
          const SizedBox(width: 11),
          Squash(
            onTap: ticked ? null : onTick,
            label: '${_name(t)} has come in',
            sx: 0.84,
            sy: 0.8,
            child: AnimatedContainer(
              duration: context.calm
                  ? Duration.zero
                  : const Duration(milliseconds: 250),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ticked
                    ? const Color(0xFF16A34A)
                    : tint(UiPalette.greenFill, 18),
                borderRadius: BorderRadius.circular(ticked ? 22 : 16),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 20,
                color: ticked ? Colors.white : ui.green,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// A green dot sending out a slow ring.
class _Dot extends StatelessWidget {
  const _Dot(this.pulse);

  final Animation<double> pulse;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 9,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        AnimatedBuilder(
          animation: pulse,
          builder: (context, _) {
            final t = Curves.easeOut.transform(
              (pulse.value / 0.7).clamp(0.0, 1.0),
            );
            return Positioned(
              left: -10 * t,
              right: -10 * t,
              top: -10 * t,
              bottom: -10 * t,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color.fromRGBO(134, 239, 172, 0.5 * (1 - t)),
                ),
              ),
            );
          },
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF86EFAC),
          ),
          child: SizedBox.expand(),
        ),
      ],
    ),
  );
}
