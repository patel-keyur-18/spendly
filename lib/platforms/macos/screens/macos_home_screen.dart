import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/accounts/account_repository.dart';
import '../../../features/budgets/budget_pace.dart';
import '../../../features/budgets/budget_repository.dart';
import '../../../features/expenses/expense_repository.dart';
import '../../../features/expenses/widgets/expense_tile.dart' show dayInline;
import '../../../features/home/dashboard_providers.dart';
import '../../../features/ledger/account_balance_provider.dart';
import '../../../features/ledger/ledger_repository.dart';
import '../../../features/profile/avatar.dart';
import '../../../features/profile/profile_provider.dart';
import '../../../features/reports/report_providers.dart';
import '../macos_nav.dart';
import '../macos_state.dart';
import '../macos_tab.dart';
import '../widgets/macos_calendar.dart';
import '../widgets/macos_page.dart';

/// Home: what is left to spend, the day, the month's income and balance, six
/// months of spending, where it went, and each day of this month.
///
/// Every figure comes from the same providers as the phone's Home.
class MacosHomeScreen extends ConsumerWidget {
  const MacosHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider).value;
    final hour = DateTime.now().hour;
    final hello =
        'Good ${hour < 12
            ? 'morning'
            : hour < 17
            ? 'afternoon'
            : 'evening'}';
    final name = (profile?.name ?? '').trim().split(RegExp(r'\s+')).first;
    return MacPage(
      title: name.isEmpty ? hello : name,
      over: name.isEmpty ? null : hello,
      trailing: name.isEmpty
          ? null
          : UiAvatar(profile: profile, size: 44, radius: 15, fontSize: 16),
      builder: (context, room) {
        // Home packs more side by side than other pages, so it stacks sooner.
        final wide = room.width >= 960;
        final side = room.width >= 1200 ? 340.0 : 300.0;
        // Taller windows give what is left over to the chart.
        final chart = (168 + room.height - 744).clamp(168.0, 420.0);
        final main = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 208,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(flex: 112, child: Rise(child: _Left())),
                  const SizedBox(width: macGap),
                  Expanded(
                    flex: 100,
                    child: MacGrid(
                      across: 2,
                      height: 98,
                      gap: 12,
                      children: const [
                        Rise(index: 1, child: _Today()),
                        Rise(index: 2, child: _Pace()),
                        Rise(index: 3, child: _Income()),
                        Rise(index: 4, child: _Balance()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: macGap),
            Rise(index: 4, child: _Months(height: chart)),
            const SizedBox(height: macGap + 4),
            const _WhereItWent(),
          ],
        );
        const days = Rise(index: 3, child: _Days());
        const recent = Rise(index: 6, child: _Recent());
        return wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: main),
                  const SizedBox(width: macGap),
                  SizedBox(
                    width: side,
                    child: const Column(
                      children: [
                        days,
                        SizedBox(height: macGap),
                        recent,
                      ],
                    ),
                  ),
                ],
              )
            : Column(
                children: [
                  main,
                  const SizedBox(height: macGap + 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: side, child: days),
                      const SizedBox(width: macGap),
                      const Expanded(child: recent),
                    ],
                  ),
                ],
              );
      },
    );
  }
}

/// The big ring: how much of the month's budget is used and what is left.
class _Left extends ConsumerWidget {
  const _Left();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(monthTotalProvider);
    final budget = effectiveOverallBudget(
      ref.watch(overallBudgetProvider).value,
      ref.watch(perCategoryBudgetsProvider),
      ignoredCategoryIds(ref.watch(categoriesByIdProvider)),
    );
    final has = budget != null && budget.minor > 0;
    final ratio = has ? total.ratioOf(budget) : 0.0;
    final left = has ? budget - total : Money.zero;
    final (heading, figure, line) = !has
        ? ('Spent this month', total.show(), 'No monthly budget set')
        : (
            left.minor < 0 ? 'Over budget by' : 'Left to spend',
            left.abs().show(),
            '${total.show()} spent of ${budget.show()}',
          );
    final ring = ratio >= 1.0
        ? const Color(0xFFFCA5A5)
        : ratio >= 0.8
        ? const Color(0xFFFCD34D)
        : Colors.white;
    return Builder(
      builder: (card) => Squash(
        onTap: () => MacosNav.of(
          context,
        ).goTo(MacosTab.budgets, card: card, color: UiPalette.primaryDeep),
        label:
            '$heading, $figure. $line'
            '${has ? '. ${(ratio * 100).round()} percent used' : ''}',
        hint: 'Opens budgets',
        focusRadius: 28,
        sx: 0.98,
        sy: 0.96,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: UiPalette.primaryDeep,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              UiRing(
                slices: has && total.minor > 0
                    ? [(ratio.clamp(0.0, 1.0), ring)]
                    : const [],
                total: 1,
                size: 140,
                stroke: 17,
                gap: 0,
                track: const Color(0x3DFFFFFF),
                child: has
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RollingText(
                            '${(ratio * 100).round()}%',
                            style: sora(26, 34, color: Colors.white),
                          ),
                          Text(
                            'used',
                            style: inter(13, 20, color: Colors.white),
                          ),
                        ],
                      )
                    : const Icon(
                        Icons.wallet_rounded,
                        size: 46,
                        color: Colors.white,
                      ),
              ),
              const SizedBox(width: 24),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    MacFigure(figure, 34, color: Colors.white),
                    Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: inter(14, 20, color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One of the four small tiles.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.name,
    required this.figure,
    required this.line,
    required this.tab,
    this.fill,
    this.nameColor,
    this.figureColor,
  });

  final String name;
  final String figure;
  final String line;
  final MacosTab tab;

  /// Washes the tile in this colour; white without one.
  final Color? fill;
  final Color? nameColor;
  final Color? figureColor;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Builder(
      builder: (card) => Squash(
        onTap: () =>
            MacosNav.of(context).goTo(tab, card: card, color: fill ?? ui.card),
        label: '$name, $figure, $line',
        hint: 'Opens ${tab.label.toLowerCase()}',
        focusRadius: 24,
        sx: 0.97,
        sy: 0.93,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: fill ?? ui.card,
            borderRadius: BorderRadius.circular(24),
            boxShadow: fill == null ? ui.cardShadow : null,
            border: fill == null ? ui.cardBorder : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  name,
                  maxLines: 1,
                  style: inter(
                    13,
                    20,
                    weight: nameColor == null
                        ? FontWeight.w400
                        : FontWeight.w600,
                    color: nameColor ?? ui.dim,
                  ),
                ),
              ),
              MacFigure(figure, 24, color: figureColor),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  line,
                  maxLines: 1,
                  style: inter(13, 20, color: ui.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Today extends ConsumerWidget {
  const _Today();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final ignored = ignoredCategoryIds(ref.watch(categoriesByIdProvider));
    final today = [
      for (final e
          in ref.watch(currentMonthExpensesProvider).value ??
              const <ExpenseRow>[])
        if (DateUtils.isSameDay(e.date, now) && !ignored.contains(e.categoryId))
          e,
    ];
    return _Tile(
      name: 'Today',
      figure: sumMoney(today).show(),
      line: switch (today.length) {
        0 => 'Nothing yet',
        1 => '1 expense',
        final n => '$n expenses',
      },
      tab: MacosTab.transactions,
    );
  }
}

class _Pace extends ConsumerWidget {
  const _Pace();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final now = DateTime.now();
    final total = ref.watch(monthTotalProvider);
    final pace = budgetPace(
      spent: total,
      budget: effectiveOverallBudget(
        ref.watch(overallBudgetProvider).value,
        ref.watch(perCategoryBudgetsProvider),
        ignoredCategoryIds(ref.watch(categoriesByIdProvider)),
      ),
      now: now,
    );
    if (pace == null) {
      return _Tile(
        name: 'Daily average',
        figure: _perDay(total, now.day).show(),
        line: 'so far this month',
        tab: MacosTab.budgets,
      );
    }
    final (name, tone, fill) = switch (pace.status) {
      PaceStatus.onTrack => ('On track', ui.green, UiPalette.greenFill),
      PaceStatus.overPace => ('Over pace', ui.amber, UiPalette.amberFill),
      PaceStatus.overBudget => ('Over budget', ui.red, UiPalette.redFill),
    };
    return _Tile(
      name: name,
      nameColor: tone,
      // Whole rupees, rounded down: following the advice can't overshoot.
      figure: Money.fromMinor(pace.perDayLeft.minor ~/ 100 * 100).show(),
      line: pace.daysLeft == 1
          ? 'a day for 1 day'
          : 'a day for ${pace.daysLeft} days',
      fill: tint(fill, 16),
      tab: MacosTab.budgets,
    );
  }
}

/// [total] over [days], in whole rupees.
Money _perDay(Money total, int days) =>
    Money.fromMinor(total.minor ~/ days ~/ 100 * 100);

class _Income extends ConsumerWidget {
  const _Income();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final income =
        ref
            .watch(incomeTotalByRangeProvider(monthBounds(DateTime.now())))
            .value ??
        Money.zero;
    final left = income - ref.watch(monthTotalProvider);
    return _Tile(
      name: 'Income this month',
      figure: income.show(),
      line: income.minor <= 0
          ? 'Nothing yet'
          : left.minor < 0
          ? '${left.abs().show()} overspent'
          : '${(left.ratioOf(income) * 100).round()}% still saved',
      fill: tint(const Color(0xFF14B8A6), 14),
      tab: MacosTab.insights,
    );
  }
}

class _Balance extends ConsumerWidget {
  const _Balance();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = (ref.watch(activeAccountsProvider).value ?? const []).length;
    final total = ref.watch(totalBalanceProvider);
    return _Tile(
      name: 'Balance',
      figure: total.show(),
      figureColor: total.minor < 0 ? context.ui.red : null,
      line: switch (count) {
        0 => 'No accounts',
        1 => '1 account',
        _ => '$count accounts',
      },
      tab: MacosTab.accounts,
    );
  }
}

/// Six months of spending on plum. Pick a month to read it.
class _Months extends ConsumerStatefulWidget {
  const _Months({required this.height});

  final double height;

  @override
  ConsumerState<_Months> createState() => _MonthsState();
}

class _MonthsState extends ConsumerState<_Months> {
  /// Null follows this month.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    const quiet = Color(0xFFC9C4E4);
    final now = DateTime.now();
    final trend =
        ref.watch(monthsTrendProvider(DateTime(now.year, now.month))).value ??
        const <TrendBar>[];
    final at = trend.isEmpty
        ? 0
        : (_picked ?? trend.length - 1).clamp(0, trend.length - 1);
    DateTime month(int i) =>
        DateTime(now.year, now.month - (trend.length - 1 - i));
    String name(int i) => DateFormat.MMMM().format(month(i));
    final current = at == trend.length - 1;
    final days = current
        ? now.day
        : DateUtils.getDaysInMonth(month(at).year, month(at).month);
    final total = trend.isEmpty ? Money.zero : trend[at].$2;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
      decoration: BoxDecoration(
        color: context.ui.nav,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trend.isEmpty ? '' : name(at),
                      style: inter(14, 20, color: quiet),
                    ),
                    MacFigure(total.show(), 26, color: Colors.white),
                  ],
                ),
              ),
              Text(
                'About ${_perDay(total, days).show()} a day\n'
                '${current ? 'this month' : 'in ${name(at)}'}',
                textAlign: TextAlign.right,
                style: inter(13, 20, color: quiet),
              ),
            ],
          ),
          const SizedBox(height: 14),
          UiBars(
            height: widget.height,
            gap: 12,
            selected: at,
            onSelect: (i) => setState(() => _picked = i),
            barColor: const Color(0x2BFFFFFF),
            activeColor: UiPalette.pink,
            labelColor: quiet,
            activeLabelColor: Colors.white,
            data: [
              for (var i = 0; i < trend.length; i++)
                UiBarDatum(
                  label: trend[i].$1,
                  value: trend[i].$2.minor.toDouble(),
                  spoken: '${name(i)}, ${trend[i].$2.show()}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// This month's categories in one row; past six, the rest fold into "More".
class _WhereItWent extends ConsumerWidget {
  const _WhereItWent();

  static const _across = 6;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slices = ref.watch(categoryBreakdownProvider);
    final folds = slices.length > _across;
    final shown = folds ? slices.take(_across - 1) : slices;
    void open(BuildContext card, Color color, int? category) {
      if (category != null) {
        ref.read(insightCategoryProvider.notifier).set(category);
      }
      MacosNav.of(
        context,
      ).goTo(MacosTab.insights, card: card, color: tint(color, 16));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MacHeading(
          'Where it went',
          trailing: slices.isEmpty
              ? null
              : MacLink(
                  'See insights',
                  onTap: () => MacosNav.of(context).goTo(MacosTab.insights),
                ),
        ),
        if (slices.isEmpty)
          const Rise(
            index: 5,
            child: UiCard(child: _Quiet('Nothing spent yet this month.')),
          )
        else
          MacGrid(
            across: _across,
            height: 158,
            gap: 9,
            children: [
              for (final (i, (category, total, _)) in shown.indexed)
                Rise(
                  key: ValueKey(category.id),
                  index: 5 + i,
                  child: _Category(
                    name: category.name,
                    amount: total.show(),
                    color: category.color,
                    box: UiIconBox.category(
                      category.icon,
                      category.color,
                      size: 38,
                      radius: 13,
                      solid: true,
                    ),
                    onTap: (card) => open(card, category.color, category.id),
                  ),
                ),
              if (folds)
                Rise(
                  key: const ValueKey('more'),
                  index: 10,
                  child: _Category(
                    name: 'More',
                    amount: '+${slices.length - shown.length}',
                    color: UiPalette.primary,
                    box: const UiIconBox(
                      Icons.more_horiz_rounded,
                      UiPalette.primary,
                      size: 38,
                      radius: 13,
                      solid: true,
                    ),
                    onTap: (card) => open(card, UiPalette.primary, null),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: inter(14, 20, color: context.ui.dim));
}

class _Category extends StatelessWidget {
  const _Category({
    required this.name,
    required this.amount,
    required this.color,
    required this.box,
    required this.onTap,
  });

  final String name;
  final String amount;
  final Color color;
  final Widget box;
  final void Function(BuildContext card) onTap;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (card) => Squash(
      onTap: () => onTap(card),
      label: '$name, $amount',
      focusRadius: 24,
      sx: 0.96,
      sy: 0.93,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: tint(color, 16),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            box,
            const Spacer(),
            MacFigure(amount, 18),
            // A long name gets a little smaller rather than cut short.
            SizedBox(
              height: 20,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 120),
                  child: Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(13, 20, color: context.ui.text),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Days extends ConsumerWidget {
  const _Days();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    return UiCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        children: [
          const MacHeading('Day by day'),
          MacCalendar(
            today: now,
            totals: dailyTotals(
              ref.watch(currentMonthExpensesProvider).value ?? const [],
              now,
              leaveOut: ignoredCategoryIds(ref.watch(categoriesByIdProvider)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Recent extends ConsumerWidget {
  const _Recent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentExpensesProvider);
    void open([ExpenseRow? expense]) {
      ref.read(showExpenseProvider.notifier).show(expense);
      MacosNav.of(context).goTo(MacosTab.transactions);
    }

    return UiCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MacHeading('Recent', trailing: MacLink('View all', onTap: open)),
          if (recent.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: _Quiet('Nothing spent yet this month.'),
            )
          else
            UiDivided(
              children: [
                for (final (e, category) in recent)
                  MacRow(
                    leading: UiIconBox.category(
                      category?.icon ?? '💸',
                      category?.color ?? context.ui.dim,
                      size: 38,
                      radius: 13,
                    ),
                    title: e.note?.isNotEmpty == true
                        ? e.note!
                        : category?.name ?? 'Expense',
                    subtitle:
                        '${category?.name ?? 'Expense'}, ${dayInline(e.date)}',
                    amount: e.amount.show(),
                    onTap: () => open(e),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
