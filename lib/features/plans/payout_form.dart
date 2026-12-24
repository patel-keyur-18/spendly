import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_setup.dart';

/// What the user says about a plan that pays a fixed amount back, and what
/// follows from it. No interest anywhere: only payments and the amount at the
/// end.
class PayoutDraft {
  PayoutDraft(this.today, AccountPlanRow? was)
    : _was = was?.kind == PlanKind.payout ? was : null {
    final was = _was;
    if (was == null) return;
    start = dayOf(was.startDate);
    each = was.paymentMinor;
    every = was.paymentEveryMonths;
    if (every > 0 && was.paymentUntil != null) {
      final until = was.paymentUntil!;
      term = (until.year - start.year) * 12 + until.month - start.month + every;
    }
    maturesTyped = was.maturesOn;
    back = was.maturesMinor;
  }

  final AccountPlanRow? _was;
  final DateTime today;

  late DateTime start = today;
  int? each;

  /// Months between payments; 0 is a single one.
  int every = 12;

  /// How many months it is paid for.
  int term = 180;
  DateTime? maturesTyped;
  int? back;

  /// A payment due today that was made already.
  bool paidToday = false;

  static const choices = {
    0: 'Once',
    1: 'Every month',
    3: 'Every 3 months',
    6: 'Every 6 months',
    12: 'Every year',
  };

  DateTime get until =>
      every == 0 ? start : onDay(start, start.day, term - every);

  List<DateTime> get days =>
      paymentDays(start, day: start.day, every: every, until: until);

  /// When it comes back: as typed, or once the paying is over.
  DateTime get matures =>
      maturesTyped ?? onDay(start, start.day, every == 0 ? 12 : term);

  bool get dueToday => _was == null && days.contains(today);

  bool _made(DateTime d) =>
      d.isBefore(today) || (paidToday && d.isAtSameMomentAs(today));

  /// Payments made before Spendly takes over.
  List<DateTime> get made => [
    for (final d in days)
      if (_made(d)) d,
  ];

  /// The next one to pay. A plan whose days didn't change keeps the one it was
  /// waiting for.
  DateTime? get next {
    final was = _was;
    if (was != null &&
        dayOf(was.startDate) == start &&
        was.paymentEveryMonths == every &&
        was.paymentUntil == until) {
      return was.nextPaymentDate;
    }
    return days.where((d) => !_made(d)).firstOrNull;
  }

  int get total => days.length * (each ?? 0);

  /// Keeps the length a whole number of payments.
  void setEvery(int months) {
    every = months;
    if (months > 0) term = ((term / months).ceil() * months).clamp(months, 480);
  }

  void stepTerm(int by) {
    final step = every == 12 ? 12 : 6;
    term = ((term ~/ step + by) * step).clamp(step, 480);
  }

  /// What stops it from being saved, if anything.
  String? get missing => each == null || each! <= 0
      ? 'Enter how much you pay'
      : back == null || back! <= 0
      ? 'Enter how much you get back'
      : matures.isBefore(until)
      ? 'It can’t come back before the last payment'
      : null;
}

/// The questions a [PayoutDraft] needs answered, in the order a policy states
/// them.
class PayoutQuestions extends StatelessWidget {
  const PayoutQuestions({
    super.key,
    required this.draft,
    required this.onChanged,
    required this.askAmount,
  });

  final PayoutDraft draft;

  /// Runs its change inside the form's setState.
  final void Function(VoidCallback change) onChanged;
  final Future<void> Function(String title, int current, ValueChanged<int> then)
  askAmount;

  Future<DateTime?> _pick(
    BuildContext context,
    String help,
    DateTime day,
    DateTime first,
  ) => showDatePicker(
    context: context,
    helpText: help,
    initialDate: day,
    firstDate: first,
    lastDate: DateTime(draft.today.year + 60, 12, 31),
  );

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final d = draft;
    final once = d.every == 0;
    final count = d.days.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const UiFormLabel('What you pay'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(key: months, value: label)
                in PayoutDraft.choices.entries)
              UiChip(
                label: label,
                isToggle: true,
                selected: d.every == months,
                onTap: () => onChanged(() => d.setEvery(months)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        UiSettingsCard(
          children: [
            PlanRow(
              title: once ? 'You put in' : 'Each payment',
              subtitle: once ? 'All at once' : 'The premium or instalment',
              value: d.each == null ? 'Add it' : rupees(d.each!).show(),
              onTap: () => askAmount(
                once ? 'How much did you put in?' : 'How much each time?',
                d.each ?? 0,
                (v) => d.each = v,
              ),
            ),
            PlanRow(
              title: once ? 'Put in on' : 'First payment',
              subtitle: fullDay(d.start),
              onTap: () async {
                final day = await _pick(
                  context,
                  once ? 'When did you put it in?' : 'First payment',
                  d.start,
                  DateTime(d.today.year - 40),
                );
                if (day != null) onChanged(() => d.start = dayOf(day));
              },
            ),
          ],
        ),
        if (!once) ...[
          const SizedBox(height: 12),
          PlanStepper(
            label: 'You pay for',
            value: monthsLabel(d.term),
            wide: true,
            onStep: (by) => onChanged(() => d.stepTerm(by)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              '$count payment${count == 1 ? '' : 's'}, the last on '
              '${fullDay(d.until)}',
              style: inter(13, 18, color: ui.dim),
            ),
          ),
        ],
        if (d.dueToday) ...[
          UiFormLabel(once ? 'Is it paid already?' : 'Today’s payment'),
          UiSegment(
            labels: const ['Still to pay', 'Paid already'],
            index: d.paidToday ? 1 : 0,
            onChanged: (i) => onChanged(() => d.paidToday = i == 1),
          ),
        ],
        const UiFormLabel('What you get back'),
        UiSettingsCard(
          children: [
            PlanRow(
              title: 'You get back',
              subtitle: 'The maturity amount on your papers',
              value: d.back == null ? 'Add it' : rupees(d.back!).show(),
              onTap: () => askAmount(
                'How much do you get back?',
                d.back ?? 0,
                (v) => d.back = v,
              ),
            ),
            PlanRow(
              title: 'On',
              subtitle: fullDay(d.matures),
              onTap: () async {
                final day = await _pick(
                  context,
                  'When does it come back?',
                  d.matures.isBefore(d.until) ? d.until : d.matures,
                  d.until,
                );
                if (day != null) onChanged(() => d.maturesTyped = dayOf(day));
              },
            ),
          ],
        ),
      ],
    );
  }
}
