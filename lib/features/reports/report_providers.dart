import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money/money.dart';
import '../expenses/expense_repository.dart';
import '../home/dashboard_providers.dart';
import 'report_model.dart';

/// Half-open [start, end) range — the family key for a report.
typedef DateRange = (DateTime start, DateTime end);

/// A report over any date range (FR-19). One in-range fetch derives total,
/// count, breakdown, top-5 and weekly trend; a second fetch gets the previous
/// period's total for the comparison line.
final reportProvider = StreamProvider.family<ReportData, DateRange>((
  ref,
  range,
) {
  final (start, end) = range;
  final repo = ref.watch(expenseRepositoryProvider);
  final categoriesById = ref.watch(categoriesByIdProvider);
  final (pStart, pEnd) = previousPeriod(start, end);
  return repo.watchInRange(start, end).asyncMap((expenses) async {
    final previousTotal = await repo.totalInRange(
      pStart,
      pEnd,
      excludeCategoryIds: ignoredCategoryIds(categoriesById),
    );
    return buildReport(
      start: start,
      end: end,
      expenses: expenses,
      previousTotal: previousTotal,
      now: DateTime.now(),
      categoriesById: categoriesById,
    );
  });
});

/// Six months of spending ending with [month] (its first day), leaving out
/// categories set to "ignore in totals" — so each bar's figure matches that
/// month's own report.
final monthsTrendProvider = StreamProvider.family<List<TrendBar>, DateTime>((
  ref,
  month,
) {
  final ignored = ignoredCategoryIds(ref.watch(categoriesByIdProvider));
  return ref
      .watch(expenseRepositoryProvider)
      .watchInRange(
        DateTime(month.year, month.month - 5),
        DateTime(month.year, month.month + 1),
      )
      .map(
        (expenses) => trendBuckets(
          [
            for (final e in expenses)
              if (!ignored.contains(e.categoryId)) e,
          ],
          6,
          month,
        ),
      );
});

/// Lifetime report for one tag/trip (FR — trip expense tracking): all
/// expenses carrying [tagId], spanning their own min/max date rather than a
/// fixed window. No previous-period comparison — a trip has no "last month".
final tagReportProvider = StreamProvider.family<ReportData, int>((ref, tagId) {
  final repo = ref.watch(expenseRepositoryProvider);
  final categoriesById = ref.watch(categoriesByIdProvider);
  return repo.watchByTag(tagId).map((expenses) {
    final now = DateTime.now();
    final start = expenses.isEmpty
        ? now
        : expenses.map((e) => e.date).reduce((a, b) => a.isBefore(b) ? a : b);
    final end =
        (expenses.isEmpty
                ? now
                : expenses
                      .map((e) => e.date)
                      .reduce((a, b) => a.isAfter(b) ? a : b))
            .add(const Duration(days: 1));
    return buildReport(
      start: start,
      end: end,
      expenses: expenses,
      previousTotal: Money.zero,
      categoriesById: categoriesById,
    );
  });
});
