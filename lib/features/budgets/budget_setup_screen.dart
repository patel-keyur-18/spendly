import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../categories/category_repository.dart';
import '../expenses/expense_repository.dart';
import '../home/dashboard_providers.dart';
import '../reports/report_providers.dart';
import 'budget_recommendation.dart';
import 'budget_repository.dart';

/// Budgets (FR-23,24): the month's overall budget as a ring, and a tile per
/// category that fills up as it's spent. Scoped per month, with a manual
/// carry-forward and suggestions for next month.
class BudgetSetupScreen extends ConsumerStatefulWidget {
  const BudgetSetupScreen({super.key, this.initialMonth});

  /// Month to open on. Null (the default, every existing call site) opens on
  /// the current calendar month, same as before this param existed.
  final DateTime? initialMonth;

  @override
  ConsumerState<BudgetSetupScreen> createState() => _BudgetSetupScreenState();
}

class _BudgetSetupScreenState extends ConsumerState<BudgetSetupScreen> {
  late DateTime _month = widget.initialMonth != null
      ? DateTime(widget.initialMonth!.year, widget.initialMonth!.month, 1)
      : DateTime(DateTime.now().year, DateTime.now().month, 1);

  void _stepMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta, 1));
  }

  bool _isNextRealMonth() {
    final now = DateTime.now();
    final next = DateTime(now.year, now.month + 1, 1);
    return _month.year == next.year && _month.month == next.month;
  }

  String _name(DateTime m) => DateFormat(
    m.year == DateTime.now().year ? 'MMMM' : 'MMMM yyyy',
  ).format(m);

  @override
  Widget build(BuildContext context) {
    const title = 'Budgets';
    final monthKey = monthKeyFor(_month);
    final overallAsync = ref.watch(overallBudgetForMonthProvider(monthKey));
    final activeAsync = ref.watch(activeCategoriesProvider);
    if (overallAsync.hasError || activeAsync.hasError) {
      return UiStatePage(
        title: title,
        child: UiError(
          message: "Couldn't load budgets.",
          onRetry: () {
            ref.invalidate(overallBudgetForMonthProvider(monthKey));
            ref.invalidate(activeCategoriesProvider);
          },
        ),
      );
    }
    if (overallAsync.isLoading || activeAsync.isLoading) {
      return const UiStatePage(title: title, child: UiLoading());
    }

    final isNextRealMonth = _isNextRealMonth();
    final (recommendedByCategory, recommendedOverall) = isNextRealMonth
        ? ref.watch(budgetRecommendationsProvider)
        : (const <int, BudgetRecommendation>{}, null);
    final overall = overallAsync.value;
    final perCategory = ref.watch(perCategoryBudgetsForMonthProvider(monthKey));
    final catsById = ref.watch(categoriesByIdProvider);
    final monthTotal =
        ref.watch(reportProvider(monthBounds(_month))).value?.total ??
        Money.zero;
    // Raw per-category spend, unfiltered — so an ignored category still
    // shows its own real spent-vs-budget number even though it's dropped
    // from monthTotal above.
    final spentByCat =
        ref.watch(categorySpendForMonthProvider(monthKey)).value ??
        const <int, Money>{};
    // Ignored categories' own budget allocation is netted out of both the
    // overall target and the per-category sum, so the figures stay
    // meaningful once their spend is excluded from the numerator.
    final ignoredIds = ignoredCategoryIds(catsById);
    final effectiveOverall = effectiveOverallBudget(
      overall,
      perCategory,
      ignoredIds,
    );
    final categoryTotal = effectiveCategoryBudgetTotal(perCategory, ignoredIds);

    // Active categories that don't yet have a budget → the "Set a budget"
    // tile's picker.
    final budgetable = [
      for (final c in activeAsync.value ?? const <CategoryRow>[])
        if (!perCategory.containsKey(c.id)) c,
    ];
    final isEmpty = overall == null && perCategory.isEmpty;
    final suggested = [
      for (final c in budgetable)
        if (recommendedByCategory[c.id] != null) c,
    ];
    final previous = DateTime(_month.year, _month.month - 1);

    final entries = perCategory.entries.toList()
      ..sort((a, b) {
        int at(int id) => catsById[id]?.sortOrder ?? 1 << 30;
        return at(a.key).compareTo(at(b.key));
      });
    final tiles = <Widget>[
      for (final (i, e) in entries.indexed)
        Rise(
          index: i,
          child: _BudgetTile(
            category: catsById[e.key],
            spent: spentByCat[e.key] ?? Money.zero,
            budget: e.value,
            onTap: () => _openCategory(
              context,
              catsById[e.key],
              e.key,
              spentByCat[e.key] ?? Money.zero,
              e.value,
            ),
          ),
        ),
      if (budgetable.isNotEmpty)
        _AddTile(onTap: () => _addCategoryBudget(context, ref, budgetable)),
    ];

    return UiPage(
      title: title,
      actions: [
        UiIconButton(
          icon: Icons.calendar_month_rounded,
          label: 'Choose month, ${_name(_month)}',
          onTap: () => _openMonths(context),
        ),
        UiIconButton(
          icon: Icons.edit_rounded,
          label: overall == null ? 'Set monthly budget' : 'Edit monthly budget',
          onTap: () => _editOverall(context, ref, overall),
        ),
      ],
      children: [
        _Overall(
          month: _name(_month),
          spent: monthTotal,
          budget: effectiveOverall,
          suggestion: recommendedOverall,
          onSet: () => _editOverall(context, ref, overall),
          onUseSuggestion: recommendedOverall == null
              ? null
              : () => ref
                    .read(budgetRepositoryProvider)
                    .setOverall(_month, recommendedOverall),
        ),
        const SizedBox(height: 16),
        for (var r = 0; r < tiles.length; r += 2)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 12),
            child: Row(
              children: [
                Expanded(child: tiles[r]),
                const SizedBox(width: 12),
                Expanded(
                  child: r + 1 < tiles.length ? tiles[r + 1] : const SizedBox(),
                ),
              ],
            ),
          ),
        if (suggested.isNotEmpty) ...[
          UiSection('Suggested for ${_name(_month)}'),
          UiCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
            child: UiDivided(
              children: [
                for (final c in suggested)
                  _SuggestionRow(
                    category: c,
                    recommendation: recommendedByCategory[c.id]!,
                    onApply: () => ref
                        .read(budgetRepositoryProvider)
                        .setForCategory(
                          _month,
                          c.id,
                          recommendedByCategory[c.id]!.amount,
                        ),
                  ),
              ],
            ),
          ),
        ],
        if (perCategory.isNotEmpty) ...[
          const SizedBox(height: 16),
          _CategoryTotal(total: categoryTotal, overall: effectiveOverall),
        ],
        if (isEmpty) ...[
          const SizedBox(height: 16),
          UiButton(
            label: 'Copy from ${_name(previous)}',
            icon: Icons.content_copy_rounded,
            iconColor: context.ui.primaryText,
            background: context.ui.card,
            raised: true,
            onTap: () => _carryForward(context, ref),
          ),
        ],
      ],
    );
  }

  /// Other months, and copying last month's budgets into this one.
  void _openMonths(BuildContext context) => showUiSheet<void>(
    context,
    title: 'Month',
    builder: (sheet) => StatefulBuilder(
      builder: (_, setSheetState) {
        void step(int by) {
          _stepMonth(by);
          setSheetState(() {});
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UiMonthStepper(
              label: _name(_month),
              onPrevious: () => step(-1),
              onNext: () => step(1),
            ),
            const SizedBox(height: 12),
            UiOption(
              icon: Icons.content_copy_rounded,
              title:
                  'Copy from ${_name(DateTime(_month.year, _month.month - 1))}',
              subtitle: 'The same budgets as the month before',
              onTap: () {
                Navigator.of(sheet).pop();
                _carryForward(context, ref);
              },
            ),
            const SizedBox(height: 4),
            UiCta(
              label: 'Show ${_name(_month)}',
              onTap: () => Navigator.of(sheet).pop(),
            ),
          ],
        );
      },
    ),
  );

  void _openCategory(
    BuildContext context,
    CategoryRow? category,
    int id,
    Money spent,
    Money budget,
  ) {
    final name = category?.name ?? 'Category';
    var ignored = category?.isIgnoredForBudget ?? false;
    showUiSheet<void>(
      context,
      title: name,
      builder: (sheet) => StatefulBuilder(
        builder: (_, setSheetState) => SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${spent.show()} spent of ${budget.show()} in '
                '${_name(_month)}',
                style: inter(14, 20, color: sheet.ui.dim),
              ),
              const SizedBox(height: 8),
              UiSwitchRow(
                title: 'Leave out of totals',
                subtitle:
                    "Neither its budget nor its spending counts towards the "
                    "month's",
                value: ignored,
                onChanged: (v) async {
                  setSheetState(() => ignored = v);
                  await ref
                      .read(categoryRepositoryProvider)
                      .setIgnoredForBudget(id, v);
                },
              ),
              const SizedBox(height: 14),
              UiCta(
                label: 'Change amount',
                onTap: () {
                  Navigator.of(sheet).pop();
                  _editCategory(context, ref, id, name, budget);
                },
              ),
              UiTextButton(
                label: 'Remove this budget',
                color: sheet.ui.red,
                onTap: () {
                  Navigator.of(sheet).pop();
                  _deleteCategoryBudget(context, ref, id, name);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _carryForward(BuildContext context, WidgetRef ref) async {
    // Asked of the database rather than a provider: right after stepping to
    // another month one may still be loading and look empty, which would skip
    // the question and overwrite budgets silently.
    final existing = await ref
        .read(budgetRepositoryProvider)
        .watchAllForMonth(_month)
        .first;
    if (!context.mounted) return;
    if (existing.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Overwrite this month\'s budgets?'),
          content: const Text(
            'Carrying forward replaces the overall budget and every '
            'category budget already set for this month with last '
            'month\'s values.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Overwrite'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    final prevMonth = DateTime(_month.year, _month.month - 1, 1);
    await ref
        .read(budgetRepositoryProvider)
        .carryForward(fromMonth: prevMonth, toMonth: _month);
  }

  Future<void> _editOverall(
    BuildContext context,
    WidgetRef ref,
    Money? current,
  ) async {
    final amount = await showUiAmountSheet(
      context,
      initial: current,
      title: '${_name(_month)} budget',
      action: 'Save budget',
    );
    if (amount != null && amount.minor > 0) {
      await ref.read(budgetRepositoryProvider).setOverall(_month, amount);
    }
  }

  Future<void> _editCategory(
    BuildContext context,
    WidgetRef ref,
    int categoryId,
    String name,
    Money current,
  ) async {
    final amount = await showUiAmountSheet(
      context,
      initial: current,
      title: '$name budget',
      action: 'Save budget',
    );
    if (amount == null || !context.mounted) return;
    final repo = ref.read(budgetRepositoryProvider);
    if (amount.minor > 0) {
      await repo.setForCategory(_month, categoryId, amount);
      return;
    }
    // Zero clears an existing budget (FR-24) — confirm first, since typing
    // "0" while reconsidering an amount shouldn't silently delete it.
    if (current.minor > 0) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Clear this budget?'),
          content: const Text(
            'Setting the amount to zero removes the budget for this month.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep budget'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(backgroundColor: UiPalette.redFill),
              child: const Text('Clear'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }
    await repo.clearForCategory(_month, categoryId);
  }

  Future<void> _deleteCategoryBudget(
    BuildContext context,
    WidgetRef ref,
    int categoryId,
    String categoryName,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete budget?'),
        content: Text("Removes $categoryName's budget for this month."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: UiPalette.redFill),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref
        .read(budgetRepositoryProvider)
        .clearForCategory(_month, categoryId);
  }

  Future<void> _addCategoryBudget(
    BuildContext context,
    WidgetRef ref,
    List<CategoryRow> budgetable,
  ) async {
    final chosen = await showUiSheet<CategoryRow>(
      context,
      title: 'Budget for which category?',
      builder: (sheet) => ListView(
        shrinkWrap: true,
        padding: EdgeInsets.zero,
        children: [
          for (final c in budgetable)
            UiOption(
              leading: UiIconBox.category(c.icon, c.color, radius: 15),
              title: c.name,
              onTap: () => Navigator.of(sheet).pop(c),
            ),
        ],
      ),
    );
    if (chosen == null || !context.mounted) return;
    final amount = await showUiAmountSheet(
      context,
      title: '${chosen.name} budget',
      action: 'Save budget',
    );
    if (amount != null && amount.minor > 0) {
      await ref
          .read(budgetRepositoryProvider)
          .setForCategory(_month, chosen.id, amount);
    }
  }
}

/// Usage state (FR-25 thresholds mirrored visually).
enum _State {
  onTrack('On track'),
  near('Near limit'),
  over('Over budget');

  const _State(this.label);
  final String label;

  static _State of(int pct) => pct >= 100
      ? over
      : pct >= 80
      ? near
      : onTrack;
}

/// The month's budget as a ring, and what's left of it.
class _Overall extends StatelessWidget {
  const _Overall({
    required this.month,
    required this.spent,
    required this.budget,
    required this.suggestion,
    required this.onSet,
    required this.onUseSuggestion,
  });

  final String month;
  final Money spent;
  final Money? budget;
  final Money? suggestion;
  final VoidCallback onSet;

  /// Applies the amount immediately, without opening the amount sheet.
  final VoidCallback? onUseSuggestion;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final has = budget != null && budget!.minor > 0;
    final ratio = has ? spent.ratioOf(budget!) : 0.0;
    final pct = (ratio * 100).round();
    final over = has && spent.minor > budget!.minor;
    return Rise(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 2, 4, 0),
        child: Row(
          children: [
            UiRing(
              size: 104,
              stroke: 15,
              gap: 0,
              total: 1,
              track: ui.fill,
              slices: [
                if (has && ratio > 0)
                  (
                    ratio.clamp(0.0, 1.0),
                    over ? UiPalette.redFill : UiPalette.primary,
                  ),
              ],
              semanticLabel: has ? '$pct percent used' : 'No monthly budget',
              child: Text(
                has ? '$pct%' : '',
                style: sora(20, 28, color: ui.text),
              ),
            ),
            const SizedBox(width: 18),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    !has
                        ? 'Spent in $month'
                        : over
                        ? 'Over in $month'
                        : 'Left in $month',
                    style: inter(13, 18, color: ui.dim),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingText(
                      (!has ? spent : (budget! - spent).abs()).show(),
                      style: sora(32, 42, color: over ? ui.red : ui.text),
                    ),
                  ),
                  if (has)
                    Text(
                      'of ${budget!.show()}',
                      style: inter(14, 20, color: ui.text),
                    )
                  else ...[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        UiChip(
                          label: 'Set a budget',
                          icon: Icons.add_rounded,
                          iconColor: ui.primaryText,
                          onTap: onSet,
                        ),
                        if (suggestion != null)
                          UiChip(
                            label: 'Use ${suggestion!.show()}',
                            icon: Icons.auto_awesome_rounded,
                            iconColor: ui.primaryText,
                            semanticLabel:
                                'Use the suggested ${suggestion!.show()}',
                            onTap: onUseSuggestion,
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A category that fills from the bottom as its budget goes.
class _BudgetTile extends StatelessWidget {
  const _BudgetTile({
    required this.category,
    required this.spent,
    required this.budget,
    required this.onTap,
  });

  final CategoryRow? category;
  final Money spent;
  final Money budget;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = category?.color ?? ui.dim;
    final ratio = spent.ratioOf(budget);
    final pct = (ratio * 100).round();
    final over = spent.minor > budget.minor;
    final name = category?.name ?? 'Category';
    final left = over
        ? '${(spent - budget).show()} over'
        : '${(budget - spent).show()} left';
    final status = category?.isIgnoredForBudget ?? false
        ? 'Not in totals'
        : _State.of(pct).label;
    final small = inter(13, 18, color: ui.text);
    return Squash(
      onTap: onTap,
      label: '$name, $left, $pct percent of ${budget.show()} used, $status',
      sx: 0.95,
      sy: 0.91,
      child: Container(
        constraints: const BoxConstraints(minHeight: 164),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: tint(color),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  heightFactor: ratio.clamp(0.0, 1.0),
                  widthFactor: 1,
                  child: Grow(
                    axis: Axis.vertical,
                    alignment: Alignment.bottomCenter,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: tint(over ? UiPalette.redFill : color, 30),
                        borderRadius: BorderRadius.circular(over ? 0 : 18),
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CategoryIcon(
                        category?.icon ?? '📦',
                        size: 28,
                        color: ui.icon(color),
                      ),
                      const Spacer(),
                      Text(
                        '$pct%',
                        style: inter(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  UiFigure(left, style: sora(21, 28, color: ui.text)),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: small,
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('$status, ${budget.show()}', style: small),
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

class _AddTile extends StatelessWidget {
  const _AddTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: 'Set a budget for a category',
      sx: 0.95,
      sy: 0.91,
      child: Container(
        constraints: const BoxConstraints(minHeight: 164),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          border: Border.all(color: ui.line, width: 2),
          borderRadius: BorderRadius.circular(30),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_rounded, size: 30, color: ui.primaryText),
            const SizedBox(height: 8),
            Text(
              'Set a budget',
              textAlign: TextAlign.center,
              style: inter(
                14,
                20,
                weight: FontWeight.w600,
                color: ui.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The sum of the category budgets against the month's. The warning is
/// derived from live data on each rebuild, so it clears itself once the
/// numbers are fixed.
class _CategoryTotal extends StatelessWidget {
  const _CategoryTotal({required this.total, required this.overall});

  final Money total;
  final Money? overall;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final overrun = categoryBudgetOverrun(total, overall);
    final ratio = overall == null || overall!.minor <= 0
        ? null
        : total.ratioOf(overall!);
    return UiCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Set across categories',
                  style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                overall == null
                    ? total.show()
                    : '${total.show()} of ${overall!.show()}',
                style: inter(13, 18, color: ui.dim),
              ),
            ],
          ),
          if (ratio != null) ...[
            const SizedBox(height: 12),
            UiBar(
              value: ratio.clamp(0.0, 1.0),
              color: overrun != null
                  ? UiPalette.redFill
                  : ratio >= 0.8
                  ? UiPalette.amberFill
                  : UiPalette.primary,
            ),
          ],
          if (overrun != null) ...[
            const SizedBox(height: 10),
            Text(
              'That is ${overrun.show()} more than the monthly budget. Raise '
              'the monthly budget or lower a category.',
              style: inter(13, 18, weight: FontWeight.w500, color: ui.red),
            ),
          ] else if (overall == null) ...[
            const SizedBox(height: 4),
            Text(
              'Set a monthly budget to compare.',
              style: inter(13, 18, color: ui.dim),
            ),
          ],
        ],
      ),
    );
  }
}

/// A category with no budget yet and what its history suggests. "Use" applies
/// it there and then; it then shows as a normal tile, still editable.
class _SuggestionRow extends StatelessWidget {
  const _SuggestionRow({
    required this.category,
    required this.recommendation,
    required this.onApply,
  });

  final CategoryRow category;
  final BudgetRecommendation recommendation;
  final VoidCallback onApply;

  @override
  Widget build(BuildContext context) {
    final n = recommendation.monthsUsed;
    final amount = recommendation.amount.show();
    return UiRow(
      leading: UiIconBox.category(category.icon, category.color, radius: 15),
      title: category.name,
      subtitle:
          '$amount, from ${n == 1 ? 'your last month' : 'your last $n months'}',
      trailing: UiButton(
        label: 'Use',
        semanticLabel: 'Use $amount for ${category.name}',
        height: 44,
        radius: 15,
        color: context.ui.primaryText,
        onTap: onApply,
      ),
    );
  }
}
