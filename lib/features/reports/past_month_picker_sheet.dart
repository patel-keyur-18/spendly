import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../expenses/expense_repository.dart';
import '../home/dashboard_providers.dart' show sumMoney;

/// One row in the past-month picker: a calendar month plus its already-
/// bucketed totals, so the sheet can preview spend before the user commits
/// to opening the full report.
class MonthSummary {
  MonthSummary(this.month, this.total, this.count);
  final DateTime month;
  final Money total;
  final int count;
}

/// Expenses for the 12 calendar months before the current one (current month
/// excluded — it already has its own export path from the Reports tab).
final _pastTwelveMonthsExpensesProvider = StreamProvider<List<ExpenseRow>>((
  ref,
) {
  final now = DateTime.now();
  final start = DateTime(now.year, now.month - 12, 1);
  final end = DateTime(now.year, now.month, 1);
  return ref.watch(expenseRepositoryProvider).watchInRange(start, end);
});

/// Buckets [expenses] into the 12 months before [now], most recent first.
List<MonthSummary> bucketPastMonths(List<ExpenseRow> expenses, DateTime now) {
  return [
    for (var i = 1; i <= 12; i++)
      () {
        final m = DateTime(now.year, now.month - i, 1);
        final inMonth = expenses
            .where((e) => e.date.year == m.year && e.date.month == m.month)
            .toList();
        return MonthSummary(m, sumMoney(inMonth), inMonth.length);
      }(),
  ];
}

/// Sheet for picking one of the last 12 months to export. Returns the picked
/// month's first-of-month [DateTime], or null if dismissed.
Future<DateTime?> showPastMonthPickerSheet(BuildContext context) {
  return showUiSheet<DateTime>(
    context,
    title: 'Export a past month',
    builder: (_) => const _PastMonthPickerSheet(),
  );
}

class _PastMonthPickerSheet extends ConsumerWidget {
  const _PastMonthPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    return ref
        .watch(_pastTwelveMonthsExpensesProvider)
        .when(
          loading: () => const SizedBox(height: 240, child: UiLoading()),
          error: (e, _) => UiError(
            message: "Couldn't load past months.",
            onRetry: () => ref.invalidate(_pastTwelveMonthsExpensesProvider),
          ),
          data: (expenses) => ListView(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            children: [
              for (final m in bucketPastMonths(expenses, DateTime.now()))
                UiOption(
                  icon: Icons.calendar_month_rounded,
                  color: m.count == 0
                      ? const Color(0xFF64748B)
                      : UiPalette.primary,
                  title: DateFormat('MMMM yyyy').format(m.month),
                  subtitle: switch (m.count) {
                    0 => 'Nothing spent',
                    1 => '1 expense',
                    final n => '$n expenses',
                  },
                  trailing: Text(
                    m.total.show(),
                    style: sora(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: m.count == 0 ? ui.dim : ui.text,
                    ),
                  ),
                  onTap: () => Navigator.of(context).pop<DateTime>(m.month),
                ),
            ],
          ),
        );
  }
}
