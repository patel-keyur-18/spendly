import '../../core/db/database.dart';
import '../../core/money/money.dart';

/// One category's current-month spend against its trailing average — the
/// raw material for [comparableCategoryTrends]. Pure data, no formatting.
class CategoryTrend {
  const CategoryTrend({
    required this.categoryName,
    required this.current,
    required this.priorAverage,
    this.category,
  });

  final String categoryName;

  /// For its icon and colour. Null in tests that only exercise the maths.
  final CategoryRow? category;
  final Money current;

  /// Average spend in this category over the trailing window (e.g. the
  /// prior 3 completed months). Zero if the category had no spend in that
  /// window at all — see [percentChange]'s null case for why that's treated
  /// as "nothing to compare against" rather than "infinite increase".
  final Money priorAverage;

  /// Percent change of [current] vs [priorAverage], rounded. Null when
  /// [priorAverage] is zero — a brand-new category has no baseline to be
  /// "up 400%" against, and reporting one would be noise, not insight.
  int? get percentChange {
    if (priorAverage.minor <= 0) return null;
    return ((current.minor - priorAverage.minor) * 100 / priorAverage.minor)
        .round();
  }
}

/// The categories worth comparing, from most above their average to most
/// below. Leaves out ones with no average to compare with, and ones too small
/// ([floorMinor] on both sides) for a percentage to mean anything: ₹10 to ₹20
/// is "100% more" and also nothing worth telling anyone about.
List<CategoryTrend> comparableCategoryTrends(
  List<CategoryTrend> trends, {
  int floorMinor = 50000, // ₹500
}) => [
  for (final t in trends)
    if (t.percentChange != null &&
        (t.current.minor >= floorMinor || t.priorAverage.minor >= floorMinor))
      t,
]..sort((a, b) => b.percentChange!.compareTo(a.percentChange!));

/// Monthly-equivalent total of every active recurring expense template —
/// "₹3,200/month in subscriptions". Daily/weekly cadences are normalized by
/// the average number of those periods per calendar month (365/12 days,
/// 365/12/7 weeks) rather than a flat ×30 or ×4, so the figure doesn't drift
/// depending on which month it happens to be computed in.
Money monthlySubscriptionsTotal(List<ExpenseRow> recurringTemplates) {
  var totalMinor = 0.0;
  for (final e in recurringTemplates) {
    final periodsPerMonth = switch (e.recurrence) {
      Recurrence.daily => 365.0 / 12,
      Recurrence.weekly => 365.0 / 12 / 7,
      Recurrence.monthly || null => 1.0,
    };
    totalMinor += e.amountMinor * periodsPerMonth;
  }
  return Money.fromMinor(totalMinor.round());
}
