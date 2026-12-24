import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import 'entry_sheet.dart';
import 'plan_look.dart';
import 'plan_math.dart';
import 'plan_providers.dart';
import 'plan_repository.dart';

/// The day interest should have been added on, for this month or the last,
/// when nothing was. Null when nothing is missing.
DateTime? missedInterest(
  AccountPlanRow plan,
  AccountRows rows,
  DateTime today,
) {
  final next = plan.nextInterestDate;
  if (next == null || plan.kind != PlanKind.loan) return null;
  for (final back in [0, -1]) {
    final due = onDay(monthOf(today), plan.interestDay, back);
    if (due.isAfter(today) ||
        due.isBefore(dayOf(plan.startDate)) ||
        !monthOf(due).isBefore(monthOf(next))) {
      continue;
    }
    if (_interestIn(rows, due) == 0) return due;
  }
  return null;
}

int _interestIn(AccountRows rows, DateTime month) => [
  for (final l in rows.entries)
    if (l.kind == LedgerEntryKind.interest && monthOf(l.date) == monthOf(month))
      l.amountMinor.abs(),
].fold(0, (s, v) => s + v);

/// On a loan or an investment that earns interest: adds it by hand, for when
/// a month was missed or the bank did it on another day.
class AddInterestRow extends ConsumerWidget {
  const AddInterestRow({
    super.key,
    required this.account,
    required this.plan,
    required this.rows,
    required this.color,
    required this.worked,
  });

  final AccountRow account;
  final AccountPlanRow plan;
  final AccountRows rows;
  final Color color;

  /// What the interest would come to on a day.
  final int Function(DateTime day) worked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = dayOf(DateTime.now());
    final missed = missedInterest(plan, rows, today);
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: () => _open(context, ref, missed ?? today, today),
      label: 'Add interest',
      child: UiRow(
        leading: UiIconBox(Icons.percent_rounded, color),
        title: 'Add interest',
        subtitle: missed == null
            ? 'If your bank added some on its own'
            : 'Nothing added for ${DateFormat('MMMM').format(missed)} yet',
        subtitleColor: missed == null ? null : context.ui.primaryText,
        trailing: Icon(Icons.add_rounded, color: context.ui.dim),
      ),
    );
  }

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    DateTime date,
    DateTime today,
  ) async {
    final repo = ref.read(planRepositoryProvider);
    final answer = await showEntrySheet(
      context,
      title: 'Add interest',
      amount: rupees(worked(date)),
      date: date,
      first: DateTime(today.year - 40, today.month),
      last: today,
      action: 'Add interest',
      note: (day) {
        final had = _interestIn(rows, day);
        final month = DateFormat('MMMM').format(day);
        if (plan.isNextInterest(day)) {
          return 'Counts as the interest due '
              '${dayLabel(plan.nextInterestDate!)}, so it isn’t added twice';
        }
        return had == 0
            ? null
            : '$month already has ${rupees(had).show()}. This goes on top';
      },
    );
    if (answer == null || answer.amount.minor <= 0) return;
    await repo.addInterest(account.id, answer.amount, answer.date);
    if (context.mounted) {
      showUiToast(context, '${answer.amount.show()} interest added');
    }
  }
}
