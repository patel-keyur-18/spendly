import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart' show CategoryRow, monthKeyFor;
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../budgets/budget_repository.dart';
import '../expenses/all_transactions_screen.dart';
import '../expenses/expense_repository.dart';
import '../expenses/receipt_repository.dart';
import '../expenses/widgets/expense_tile.dart';
import '../home/dashboard_providers.dart';
import '../home/widgets/category_tiles.dart' show showAllSlices;
import '../ledger/cashflow_math.dart';
import '../ledger/ledger_repository.dart';
import '../profile/profile_provider.dart';
import '../tags/events_screen.dart';
import '../tags/tag_repository.dart';
import 'custom_report_screen.dart';
import 'report_model.dart';
import 'report_providers.dart';
import 'report_widgets.dart';

/// Monthly report (FR-17, FR-20). Auto-notified at month end; also the Reports
/// tab. The header chart covers six months: tapping one opens that month's
/// report in place.
class MonthlyReportScreen extends ConsumerStatefulWidget {
  const MonthlyReportScreen({
    super.key,
    required this.month,
    this.isTab = false,
  });

  final DateTime month;

  /// Shown as a main tab: large title, no back button, room for the bar.
  final bool isTab;

  @override
  ConsumerState<MonthlyReportScreen> createState() =>
      _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends ConsumerState<MonthlyReportScreen> {
  late DateTime _anchor = DateTime(widget.month.year, widget.month.month);
  late DateTime _month = _anchor;

  /// Last loaded report, kept on screen while the next month loads so the
  /// page doesn't blink between months.
  ReportData? _shown;

  /// The tab stays alive as long as the app does, so a new month has to move
  /// it on.
  @override
  void didUpdateWidget(MonthlyReportScreen old) {
    super.didUpdateWidget(old);
    final month = DateTime(widget.month.year, widget.month.month);
    if (month == _anchor) return;
    _anchor = month;
    _month = month;
  }

  @override
  Widget build(BuildContext context) {
    final bounds = monthBounds(_month);
    final async = ref.watch(reportProvider(bounds));
    if (async.hasValue) _shown = async.value;
    final data = _shown;

    final actions = [
      UiIconButton(
        icon: Icons.local_activity_rounded,
        label: 'Events',
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const TagReportScreen())),
      ),
      UiIconButton(
        icon: Icons.calendar_month_rounded,
        label: 'Custom range',
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => const CustomReportScreen())),
      ),
    ];
    final title = widget.isTab
        ? 'Reports'
        : '${DateFormat('MMMM').format(_month)} report';

    if (data == null || async.hasError) {
      return UiStatePage(
        title: title,
        actions: actions,
        back: !widget.isTab,
        child: async.hasError
            ? UiError(
                message: 'Could not load this report.',
                onRetry: () => ref.invalidate(reportProvider(bounds)),
              )
            : const UiLoading(),
      );
    }

    final trend =
        ref.watch(monthsTrendProvider(_anchor)).value ?? const <TrendBar>[];
    return UiPage(
      title: title,
      actions: actions,
      back: !widget.isTab,
      children: [
        Rise(
          child: _MonthsHero(
            anchor: _anchor,
            month: _month,
            trend: trend,
            data: data,
            onSelect: (m) => setState(() => _month = m),
          ),
        ),
        if (data.txnCount == 0)
          const SizedBox(
            height: 320,
            child: UiEmpty(
              icon: Icons.receipt_long_rounded,
              message: 'No transactions in this month.',
            ),
          )
        else
          // Another month's figures, still up while this one loads: look, but
          // don't open or export them under the wrong name.
          IgnorePointer(
            ignoring: data.start != _month,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _details(context, data, bounds),
            ),
          ),
      ],
    );
  }

  List<Widget> _details(
    BuildContext context,
    ReportData data,
    (DateTime, DateTime) bounds,
  ) {
    final (start, end) = bounds;
    final byId = ref.watch(categoriesByIdProvider);
    final overall = effectiveOverallBudget(
      ref.watch(overallBudgetForMonthProvider(monthKeyFor(_month))).value,
      ref.watch(perCategoryBudgetsForMonthProvider(monthKeyFor(_month))),
      ignoredCategoryIds(byId),
    );
    final income =
        ref.watch(incomeTotalByRangeProvider((start, end))).value ?? Money.zero;
    final hasBudget = overall != null && overall.minor > 0;
    // Only shown once income has actually been logged for this month — most
    // users never touch Income, and a 0% on every report would be noise.
    final saved = income.minor > 0
        ? computeCashflow(
            income: income,
            expense: data.total,
          ).savingsRatePercent
        : null;
    final used = hasBudget
        ? '${(data.total.ratioOf(overall) * 100).round()}%'
        : null;

    void openList({Set<int> categories = const {}}) =>
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => AllTransactionsScreen(
              initialRange: bounds,
              title: 'All transactions',
              showRangeSwitcher: true,
              initialCategoryIds: categories,
            ),
          ),
        );

    final count = data.txnCount == 1 ? 'expense' : 'expenses';
    final perDay = Money.fromMinor(data.dailyAverage.minor ~/ 100 * 100);
    void figures() => _showFigures(
      context,
      data: data,
      budget: hasBudget ? overall : null,
      income: income,
      savedPercent: saved,
    );
    return [
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: _Stat(perDay.show(), 'a day', UiPalette.primary, 1, figures),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _Stat('${data.txnCount}', count, UiPalette.pink, 2, figures),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: saved != null
                ? _Stat('$saved%', 'saved', UiPalette.greenFill, 3, figures)
                : used != null
                ? _Stat(used, 'of budget', UiPalette.greenFill, 3, figures)
                : _Stat(
                    '${data.breakdown.length}',
                    data.breakdown.length == 1 ? 'category' : 'categories',
                    UiPalette.greenFill,
                    3,
                    figures,
                  ),
          ),
        ],
      ),
      const UiSection('By category'),
      _CategoryMosaic(
        slices: data.breakdown,
        onTap: (c) => openList(categories: {c.id}),
      ),
      UiSection('Top 5 expenses', action: 'View all', onAction: openList),
      for (final e in data.top5)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ExpenseTile(
            key: ValueKey('top-${e.id}'),
            expense: e,
            category: byId[e.categoryId],
            style: ExpenseTileStyle.solidCard,
            showDay: true,
          ),
        ),
      ExportRow(
        data: data,
        byId: byId,
        title: '${DateFormat('MMMM').format(_month)} Report',
        profile: ref.watch(profileProvider).value,
        tagById: ref.watch(tagsByIdProvider),
        accountById: ref.watch(accountsByIdProvider),
        expenseIdsWithReceipt:
            ref.watch(expenseIdsWithReceiptProvider).value ?? const {},
      ),
    ];
  }

  /// Everything behind the three tiles, in full.
  void _showFigures(
    BuildContext context, {
    required ReportData data,
    required Money? budget,
    required Money income,
    required int? savedPercent,
  }) {
    final month = DateFormat('MMMM').format(_month);
    final before = DateFormat(
      'MMMM',
    ).format(DateTime(_month.year, _month.month - 1));
    showUiSheet<void>(
      context,
      title: '$month in figures',
      builder: (_) => SingleChildScrollView(
        child: UiDivided(
          children: [
            UiFact('Spent', data.total.show()),
            if (data.previousTotal.minor > 0)
              UiFact('Spent in $before', data.previousTotal.show()),
            if (budget != null)
              UiFact(
                'Budget used',
                '${(data.total.ratioOf(budget) * 100).round()}% of '
                    '${budget.show()}',
              ),
            if (income.minor > 0) UiFact('Came in', income.show()),
            if (savedPercent != null)
              UiFact(
                'Saved',
                '${(income - data.total).show()}, $savedPercent%',
              ),
            // Categories set to be left out of totals still happened.
            if (data.ignoredTotal.minor > 0)
              UiFact('Left out of totals', data.ignoredTotal.show()),
          ],
        ),
      ),
    );
  }
}

/// Six months on the brand gradient, with the chosen month's total above.
class _MonthsHero extends StatelessWidget {
  const _MonthsHero({
    required this.anchor,
    required this.month,
    required this.trend,
    required this.data,
    required this.onSelect,
  });

  final DateTime anchor;
  final DateTime month;
  final List<TrendBar> trend;
  final ReportData data;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) {
    DateTime monthAt(int i) =>
        DateTime(anchor.year, anchor.month - (trend.length - 1 - i));
    final at = [
      for (var i = 0; i < trend.length; i++) monthAt(i),
    ].indexOf(month);
    final name = DateFormat(
      month.year == DateTime.now().year ? 'MMMM' : 'MMMM yyyy',
    ).format(month);
    // The chart's own figure while that month's report is still loading.
    final loaded = data.start == month;
    final total = loaded || at < 0 ? data.total : trend[at].$2;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 20, 14, 16),
      decoration: BoxDecoration(
        gradient: UiGradients.hero,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: inter(14, 20, color: Colors.white)),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: RollingText(
                          total.show(),
                          style: sora(36, 46, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                if (loaded)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ChangeChip(
                      data: data,
                      against: DateFormat.MMMM().format(
                        DateTime(month.year, month.month - 1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 136,
            child: trend.isEmpty
                ? null
                : UiBars(
                    height: 136,
                    selected: at,
                    onSelect: (i) => onSelect(monthAt(i)),
                    barColor: const Color(0x4DFFFFFF),
                    activeColor: Colors.white,
                    labelColor: Colors.white,
                    activeLabelColor: Colors.white,
                    data: [
                      for (var i = 0; i < trend.length; i++)
                        UiBarDatum(
                          label: trend[i].$1,
                          value: trend[i].$2.minor.toDouble(),
                          spoken:
                              '${DateFormat.MMMM().format(monthAt(i))}, '
                              '${trend[i].$2.show()}',
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color, this.index, this.onTap);

  final String value;
  final String label;
  final Color color;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Rise(
    index: index,
    child: Squash(
      onTap: onTap,
      label: '$value $label',
      hint: 'All figures',
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tint(color, 15),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UiFigure(value, style: sora(20, 28, color: context.ui.text)),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 20, color: context.ui.text),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Categories as tiles that shrink with their share: the biggest across the
/// full width, then two, then three. More than six fold into "More".
class _CategoryMosaic extends StatelessWidget {
  const _CategoryMosaic({required this.slices, required this.onTap});

  final List<CategorySlice> slices;
  final ValueChanged<CategoryRow> onTap;

  @override
  Widget build(BuildContext context) {
    final folds = slices.length > 6;
    final shown = folds ? slices.take(5).toList() : slices;
    Widget tile(int i, double height, double size) {
      if (i >= shown.length) {
        return Builder(
          builder: (anchor) => _MosaicTile(
            icon: const Icon(
              Icons.more_horiz_rounded,
              size: 26,
              color: UiPalette.primary,
            ),
            color: UiPalette.primary,
            amount: '+${slices.length - shown.length}',
            name: 'More',
            share: '',
            height: height,
            size: size,
            label: 'More categories',
            onTap: () => showAllSlices(context, anchor, slices),
          ),
        );
      }
      final (category, total, fraction) = shown[i];
      final pct = '${(fraction * 100).round()}%';
      return _MosaicTile(
        icon: CategoryIcon(
          category.icon,
          size: 26,
          color: context.ui.icon(category.color),
        ),
        color: category.color,
        amount: total.show(),
        name: category.name,
        share: pct,
        height: height,
        size: size,
        label: '${category.name}, ${total.show()}, $pct',
        onTap: () => onTap(category),
      );
    }

    final n = folds ? 6 : shown.length;
    final rows = <List<Widget>>[
      if (n > 0) [tile(0, 116, 30)],
      if (n > 1) [for (var i = 1; i < n && i < 3; i++) tile(i, 128, 21)],
      if (n > 3) [for (var i = 3; i < n; i++) tile(i, 112, 17)],
    ];
    var index = 2;
    return Column(
      children: [
        for (final (r, row) in rows.indexed)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 8),
            child: Row(
              children: [
                for (final (i, t) in row.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Rise(index: index++, child: t),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _MosaicTile extends StatelessWidget {
  const _MosaicTile({
    required this.icon,
    required this.color,
    required this.amount,
    required this.name,
    required this.share,
    required this.height,
    required this.size,
    required this.label,
    required this.onTap,
  });

  final Widget icon;
  final Color color;
  final String amount;
  final String name;
  final String share;
  final double height;
  final double size;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: label,
      sx: 0.96,
      sy: 0.92,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tint(color, 18),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                icon,
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      share,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(
              height: (height - 28 - 26 - size * 1.35 - 20).clamp(0, 60),
            ),
            UiFigure(amount, style: sora(size, size * 1.35, color: ui.text)),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 20, color: ui.text),
            ),
          ],
        ),
      ),
    );
  }
}
