import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/budgets/budget_pace.dart';
import '../../../features/budgets/budget_repository.dart';
import '../../../features/home/dashboard_providers.dart';
import '../widgets/macos_page.dart';

/// Budgets: what is left of the month, how many are over or close, and each
/// one as a tile that fills up.
class MacosBudgetsScreen extends ConsumerWidget {
  const MacosBudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final key = monthKeyFor(now);
    final byId = ref.watch(categoriesByIdProvider);
    final budgets = ref.watch(perCategoryBudgetsForMonthProvider(key));
    final spend =
        ref.watch(categorySpendForMonthProvider(key)).value ??
        const <int, Money>{};
    final overall = effectiveOverallBudget(
      ref.watch(overallBudgetForMonthProvider(key)).value,
      budgets,
      ignoredCategoryIds(byId),
    );
    // In the order the categories are kept in, so each tile stays put.
    final rows = [
      for (final b in budgets.entries)
        if (byId[b.key] case final c? when b.value.minor > 0)
          _Budget(c, b.value, spend[b.key] ?? Money.zero),
    ]..sort((a, b) => a.category.sortOrder.compareTo(b.category.sortOrder));

    return MacPage(
      title: 'Budgets',
      trailing: MacAside(DateFormat.yMMMM().format(now)),
      builder: (context, room) {
        if (rows.isEmpty && (overall == null || overall.minor <= 0)) {
          return const MacEmpty(
            icon: Icons.donut_large_rounded,
            message:
                'No budgets for this month. Set them on your iPhone, then '
                'sync.',
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 2, 4, 18),
              child: Rise(
                child: _Month(
                  spent: ref.watch(monthTotalProvider),
                  budget: overall,
                  rows: rows,
                  now: now,
                ),
              ),
            ),
            if (rows.isEmpty)
              const UiCard(child: Text('No budgets for single categories.'))
            else
              MacGrid(
                across: room.width >= 1300 ? 4 : 3,
                height: 262,
                children: [
                  for (final (i, r) in rows.indexed)
                    Rise(
                      key: ValueKey(r.category.id),
                      index: i + 1,
                      child: _BudgetTile(budget: r, index: i),
                    ),
                ],
              ),
          ],
        );
      },
    );
  }
}

class _Budget {
  _Budget(this.category, this.limit, this.spent);

  final CategoryRow category;
  final Money limit;
  final Money spent;

  double get ratio => spent.ratioOf(limit);
  int get percent => (ratio * 100).round();
  bool get over => spent.minor > limit.minor;

  /// The same mark the phone uses to say a budget is nearly gone.
  bool get close => !over && ratio >= 0.8;
}

class _Month extends StatelessWidget {
  const _Month({
    required this.spent,
    required this.budget,
    required this.rows,
    required this.now,
  });

  final Money spent;
  final Money? budget;
  final List<_Budget> rows;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final month = DateFormat.MMMM().format(now);
    final pace = budgetPace(spent: spent, budget: budget, now: now);
    final left = pace == null ? null : budget! - spent;
    final ratio = pace == null ? 0.0 : spent.ratioOf(budget!);
    final over = rows.where((r) => r.over).length;
    final close = rows.where((r) => r.close).length;
    Widget count(int n, String name, Color color, Color text) => MergeSemantics(
      child: Container(
        width: 112,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: tint(color, 14),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$n', style: sora(24, 32, color: ui.text)),
            Text(
              name,
              style: inter(13, 20, weight: FontWeight.w600, color: text),
            ),
          ],
        ),
      ),
    );
    return Row(
      children: [
        if (pace != null) ...[
          UiRing(
            slices: spent.minor > 0
                ? [
                    (
                      ratio.clamp(0.0, 1.0),
                      ratio > 1
                          ? UiPalette.redFill
                          : ratio >= 0.8
                          ? UiPalette.amberFill
                          : UiPalette.primary,
                    ),
                  ]
                : const [],
            total: 1,
            size: 132,
            stroke: 17,
            gap: 0,
            track: ui.fill,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RollingText(
                  '${(ratio * 100).round()}%',
                  style: sora(26, 34, color: ui.text),
                ),
                Text('used', style: inter(13, 18, color: ui.dim)),
              ],
            ),
          ),
          const SizedBox(width: 24),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                left == null
                    ? 'Spent in $month'
                    : left.minor < 0
                    ? 'Over budget in $month'
                    : 'Left in $month',
                style: inter(13, 18, color: ui.dim),
              ),
              MacFigure(
                (left?.abs() ?? spent).show(),
                42,
                color: (left?.minor ?? 0) < 0 ? ui.red : null,
              ),
              Text(
                pace == null
                    ? 'No budget for the whole month'
                    : 'of ${budget!.show()}, with '
                          '${pace.daysLeft == 1 ? '1 day' : '${pace.daysLeft} days'} '
                          'to go',
                style: inter(14, 20, color: ui.text),
              ),
            ],
          ),
        ),
        if (rows.isNotEmpty) ...[
          const SizedBox(width: 16),
          count(over, 'Over', UiPalette.redFill, ui.red),
          const SizedBox(width: 10),
          count(close, 'Close', UiPalette.amberFill, ui.amber),
          const SizedBox(width: 10),
          count(
            rows.length - over - close,
            'On track',
            UiPalette.greenFill,
            ui.green,
          ),
        ],
      ],
    );
  }
}

/// One budget, filling from the bottom as it is used.
class _BudgetTile extends StatelessWidget {
  const _BudgetTile({required this.budget, required this.index});

  final _Budget budget;
  final int index;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final b = budget;
    final own = b.category.color;
    final color = b.over ? UiPalette.redFill : own;
    final left = (b.limit - b.spent).abs().show();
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
                alignment: Alignment.bottomCenter,
                child: SmoothFraction(
                  height: b.ratio.clamp(0.0, 1.0),
                  child: Grow(
                    axis: Axis.vertical,
                    alignment: Alignment.bottomCenter,
                    index: index * 2,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tint(color, 34),
                        borderRadius: b.ratio >= 1
                            ? null
                            : const BorderRadius.vertical(
                                top: Radius.circular(28),
                              ),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CategoryIcon(
                        b.category.icon,
                        size: 28,
                        color: ui.icon(own),
                      ),
                      const Spacer(),
                      Text(
                        '${b.percent}%',
                        style: inter(
                          15,
                          20,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  MacFigure('$left ${b.over ? 'over' : 'left'}', 26),
                  Text(
                    b.category.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(14, 20, color: ui.text),
                  ),
                  Text(
                    '${b.over
                        ? 'Over budget'
                        : b.close
                        ? 'Close to the limit'
                        : 'On track'}, ${b.limit.show()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(13, 20, color: ui.text),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
