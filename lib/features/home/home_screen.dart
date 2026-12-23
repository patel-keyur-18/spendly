import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../accounts/accounts_screen.dart';
import '../budgets/budget_pace.dart';
import '../budgets/budget_repository.dart';
import '../budgets/budget_setup_screen.dart';
import '../dev/debug_data_screen.dart';
import '../expenses/all_transactions_screen.dart';
import '../expenses/expense_repository.dart';
import '../expenses/recurring_repository.dart';
import '../expenses/recurring_screen.dart';
import '../expenses/widgets/expense_tile.dart';
import '../ledger/account_balance_provider.dart';
import '../ledger/ledger_repository.dart' show dueIncomeRecurringProvider;
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import '../profile/avatar.dart';
import '../profile/profile_provider.dart';
import '../reports/report_providers.dart';
import 'dashboard_providers.dart';
import 'landing.dart';
import 'widgets/category_tiles.dart';

/// Home dashboard (FR-12–16): what's left to spend, today, the pace, what
/// needs confirming, the balance, six months of spending, where it went, and
/// the latest expenses.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({
    super.key,
    this.onOpenReports,
    this.onOpenProfile,
    this.landing,
    this.todayKey,
  });

  /// Switch to the matching tab of the shell.
  final VoidCallback? onOpenReports;
  final VoidCallback? onOpenProfile;

  /// Holds the figures back while a new expense flies in.
  final ValueListenable<LandingPhase>? landing;
  final Key? todayKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountCount =
        (ref.watch(activeAccountsProvider).value ?? const []).length;
    final hasDue =
        ref.watch(dueRecurringProvider).isNotEmpty ||
        ref.watch(dueIncomeRecurringProvider).isNotEmpty;

    // Each of these can be absent, so they pair up two to a row and a lone
    // last one takes the full width. With the moment each catches up in when
    // an expense lands.
    final small = <(int, Widget)>[
      (0, _TodayTile(key: todayKey)),
      (330, const _PaceTile()),
      if (hasDue) (330, const _DueTile()),
      if (accountCount > 0) (330, const _BalanceTile()),
    ];
    Widget tile(int i) => Expanded(
      child: _enter(
        620 + 85 * i,
        i + 1,
        from: 0.92,
        Landing(
          phase: landing,
          after: small[i].$1,
          pops: i == 0,
          child: small[i].$2,
        ),
      ),
    );

    return Scaffold(
      body: Chain(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            uiGutter,
            MediaQuery.paddingOf(context).top,
            uiGutter,
            24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Rise(child: _Greeting(onOpenProfile: onOpenProfile)),
            _enter(
              90,
              0,
              from: 0.9,
              Landing(
                phase: landing,
                after: 170,
                child: const Beat(230, child: _BudgetTile()),
              ),
            ),
            for (var i = 0; i < small.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      tile(i),
                      if (i + 1 < small.length) ...[
                        const SizedBox(width: 12),
                        tile(i + 1),
                      ],
                    ],
                  ),
                ),
              ),
            // Nothing to move money between with only one account.
            if (accountCount > 1)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: _enter(
                  960,
                  5,
                  UiButton(
                    label: 'Transfer money',
                    icon: Icons.swap_horiz_rounded,
                    iconColor: context.ui.primaryText,
                    background: context.ui.card,
                    radius: 20,
                    raised: true,
                    onTap: () => showTransferEditSheet(context),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            _enter(
              1010,
              6,
              Landing(
                phase: landing,
                after: 330,
                child: const Beat(1040, child: _MonthsTile()),
              ),
            ),
            Landing(
              phase: landing,
              after: 330,
              child: _WhereItWent(onOpenReports: onOpenReports),
            ),
            Landing(phase: landing, after: 300, child: const _Recent()),
          ],
        ),
      ),
    );
  }
}

/// [child] coming in [at] milliseconds after Home opened, and [index] in line
/// when Home is returned to from another tab.
Widget _enter(int at, int index, Widget child, {double from = 0.97}) => Beat(
  at - 45 * index,
  child: Rise(index: index, from: from, child: child),
);

class _WhereItWent extends ConsumerWidget {
  const _WhereItWent({this.onOpenReports});

  final VoidCallback? onOpenReports;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final breakdown = ref.watch(categoryBreakdownProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _enter(
          1240,
          7,
          UiSection(
            'Where it went',
            action: breakdown.isEmpty ? null : 'See report',
            onAction: onOpenReports,
          ),
        ),
        if (breakdown.isEmpty)
          _enter(
            1280,
            8,
            const _Hint(
              'Your categories show up here once you add an expense.',
            ),
          )
        else
          // The tiles count on from 5 themselves.
          Beat(
            1080,
            child: CategoryTiles(
              slices: breakdown,
              onTap: (_) => onOpenReports?.call(),
            ),
          ),
      ],
    );
  }
}

class _Recent extends ConsumerWidget {
  const _Recent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentExpensesProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _enter(
          1320,
          9,
          UiSection(
            'Recent',
            action: 'View all',
            onAction: () =>
                _openTransactions(context, monthBounds(DateTime.now())),
          ),
        ),
        _enter(
          1400,
          10,
          recent.isEmpty
              ? const _Hint('No expenses yet. Tap + to add your first one.')
              : UiLiveRows(
                  rows: [
                    for (final (expense, category) in recent)
                      Padding(
                        key: ValueKey('recent-${expense.id}'),
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ExpenseTile(
                          expense: expense,
                          category: category,
                          showDay: true,
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

void _openTransactions(
  BuildContext context,
  (DateTime, DateTime) range, {
  String title = 'All transactions',
  bool today = false,
  bool grow = false,
}) {
  Widget page(BuildContext _) => AllTransactionsScreen(
    initialRange: range,
    title: title,
    showRangeSwitcher: !today,
  );
  if (grow) {
    pushGrowing<void>(context, page: page, color: context.ui.card, radius: 28);
  } else {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: page));
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => UiCard(
    radius: 22,
    child: Text(text, style: inter(14, 20, color: context.ui.dim)),
  );
}

class _Greeting extends ConsumerWidget {
  const _Greeting({this.onOpenProfile});
  final VoidCallback? onOpenProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final profile = ref.watch(profileProvider).value;
    final hour = DateTime.now().hour;
    final part = hour < 12
        ? 'morning'
        : hour < 17
        ? 'afternoon'
        : 'evening';
    final firstName = (profile?.name ?? '').trim().split(RegExp(r'\s+')).first;
    return Container(
      constraints: const BoxConstraints(minHeight: 84),
      padding: const EdgeInsets.only(top: 14),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              // Development builds only: the seeded-data tools.
              onLongPress: kDebugMode
                  ? () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DebugDataScreen(),
                      ),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (firstName.isNotEmpty)
                    Text('Good $part', style: inter(13, 18, color: ui.dim)),
                  Text(
                    firstName.isEmpty ? 'Good $part' : firstName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sora(22, 28, color: ui.text),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 12),
          Squash(
            onTap: onOpenProfile,
            label: 'Profile',
            child: UiAvatar(
              profile: profile,
              size: 46,
              radius: 17,
              fontSize: 17,
            ),
          ),
        ],
      ),
    );
  }
}

/// The big ring: how much of the month's budget is used and what's left.
class _BudgetTile extends ConsumerWidget {
  const _BudgetTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(monthTotalProvider);
    final budget = effectiveOverallBudget(
      ref.watch(overallBudgetProvider).value,
      ref.watch(perCategoryBudgetsProvider),
      ignoredCategoryIds(ref.watch(categoriesByIdProvider)),
    );
    final hasBudget = budget != null && budget.minor > 0;
    final ratio = hasBudget ? total.ratioOf(budget) : 0.0;
    final over = hasBudget && total.minor > budget.minor;
    final ringColor = ratio >= 1.0
        ? const Color(0xFFFCA5A5)
        : ratio >= 0.8
        ? const Color(0xFFFCD34D)
        : Colors.white;

    final (heading, figure, line) = !hasBudget
        ? ('Spent this month', total.show(), 'Tap to set a monthly budget')
        : over
        ? (
            'Over budget by',
            Money.fromMinor(total.minor - budget.minor).show(),
            '${total.show()} spent of ${budget.show()}',
          )
        : (
            'Left to spend',
            Money.fromMinor(budget.minor - total.minor).show(),
            '${total.show()} spent of ${budget.show()}',
          );

    return Builder(
      builder: (card) => Squash(
        onTap: () => pushGrowing<void>(
          card,
          page: (_) => const BudgetSetupScreen(),
          color: UiPalette.primaryDeep,
          radius: 32,
        ),
        label:
            '$heading $figure. $line'
            '${hasBudget ? '. ${(ratio * 100).round()} percent used' : ''}',
        hint: 'Opens budgets',
        sx: 0.97,
        sy: 0.95,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: UiPalette.primaryDeep,
            borderRadius: BorderRadius.circular(32),
          ),
          child: Row(
            children: [
              UiRing(
                slices: hasBudget && total.minor > 0
                    ? [(ratio.clamp(0.0, 1.0), ringColor)]
                    : const [],
                total: 1,
                size: 136,
                stroke: 18,
                gap: 0,
                track: const Color(0x33FFFFFF),
                child: hasBudget
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          RollingText(
                            '${(ratio * 100).round()}%',
                            style: sora(27, 32, color: Colors.white),
                          ),
                          Text(
                            'used',
                            style: inter(13, 20, color: Colors.white),
                          ),
                        ],
                      )
                    : const Icon(
                        Icons.wallet_rounded,
                        size: 44,
                        color: Colors.white,
                      ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w500,
                        color: Colors.white,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RollingText(
                        figure,
                        style: sora(32, 42, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(line, style: inter(14, 20, color: Colors.white)),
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

/// Shared shape of the small tiles.
class _Tile extends StatelessWidget {
  const _Tile({
    required this.head,
    required this.figure,
    required this.line,
    this.background,
    this.lineColor,
    this.figureSize = 27,
    this.onTap,
    this.label,
    this.figureColor,
  });

  final Widget head;
  final String figure;
  final String line;
  final Color? background;
  final Color? lineColor;
  final double figureSize;

  /// Given the tile's own context, for its page to grow out of.
  final void Function(BuildContext card)? onTap;
  final String? label;
  final Color? figureColor;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final body = Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background ?? ui.card,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 18),
            child: head,
          ),
          const SizedBox(height: 4),
          UiFigure(
            figure,
            style: sora(figureSize, 36, color: figureColor ?? ui.text),
          ),
          const SizedBox(height: 4),
          Text(
            line,
            // Bigger text gets a second line before it gets cut.
            maxLines: MediaQuery.textScalerOf(context).scale(10) > 12 ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: inter(13, 18, color: lineColor ?? ui.dim),
          ),
        ],
      ),
    );
    if (onTap == null) return body;
    return Builder(
      builder: (card) =>
          Squash(onTap: () => onTap!(card), label: label, child: body),
    );
  }
}

class _TodayTile extends ConsumerWidget {
  const _TodayTile({super.key});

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
    final total = sumMoney(today).show();
    final line = switch (today.length) {
      0 => 'Nothing yet',
      1 => '1 expense',
      final n => '$n expenses',
    };
    return _Tile(
      head: Text('Today', style: inter(13, 18, color: context.ui.dim)),
      figure: total,
      line: line,
      label: 'Today, $total, $line',
      onTap: (card) => _openTransactions(
        card,
        dayBounds(now),
        title: 'Today',
        today: true,
        grow: true,
      ),
    );
  }
}

/// Turns "56% of budget" into something the user can act on today. Status is
/// carried by the words, never by colour alone. Without a budget it shows the
/// month's daily average instead.
class _PaceTile extends ConsumerWidget {
  const _PaceTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final now = DateTime.now();
    final total = ref.watch(monthTotalProvider);
    final budget = effectiveOverallBudget(
      ref.watch(overallBudgetProvider).value,
      ref.watch(perCategoryBudgetsProvider),
      ignoredCategoryIds(ref.watch(categoriesByIdProvider)),
    );
    final pace = budgetPace(spent: total, budget: budget, now: now);
    if (pace == null) {
      return _Tile(
        head: Text('Daily average', style: inter(13, 18, color: ui.dim)),
        figure: Money.fromMinor(total.minor ~/ now.day ~/ 100 * 100).show(),
        line: 'so far this month',
      );
    }
    final (name, tone, fill) = switch (pace.status) {
      PaceStatus.onTrack => ('On track', ui.green, UiPalette.greenFill),
      PaceStatus.overPace => ('Over pace', ui.amber, UiPalette.amberFill),
      PaceStatus.overBudget => ('Over budget', ui.red, UiPalette.redFill),
    };
    final days = pace.daysLeft == 1 ? '1 day' : '${pace.daysLeft} days';
    // Whole rupees, rounded down: following the advice can't overshoot.
    final perDay = Money.fromMinor(pace.perDayLeft.minor ~/ 100 * 100);
    return _Tile(
      head: Text(
        name,
        style: inter(13, 18, weight: FontWeight.w600, color: tone),
      ),
      figure: perDay.show(),
      line: 'a day for $days',
      lineColor: ui.text,
      background: tint(fill, 16),
    );
  }
}

/// "Waiting for you" nudge — shown only when a recurring payment has come due
/// (FR-7). Rent and EMIs are the largest expenses a person has and the easiest
/// to forget, so the reminder belongs above the fold rather than only in a
/// notification that may have been swiped away.
class _DueTile extends ConsumerWidget {
  const _DueTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final dueExpenses = ref.watch(dueRecurringProvider);
    final dueIncome = ref.watch(dueIncomeRecurringProvider);
    if (dueExpenses.isEmpty && dueIncome.isEmpty) {
      return const SizedBox.shrink();
    }
    final occurrences =
        dueExpenses.fold<int>(0, (n, s) => n + s.pending.length) +
        dueIncome.fold<int>(0, (n, s) => n + s.pending.length);
    final seriesCount = dueExpenses.length + dueIncome.length;

    // Whichever kind's oldest pending occurrence is actually earliest names
    // the card — not just whichever kind happens to be non-empty first.
    final byId = ref.watch(categoriesByIdProvider);
    final earliestExpense = dueExpenses.isEmpty ? null : dueExpenses.first;
    final earliestIncome = dueIncome.isEmpty ? null : dueIncome.first;
    final expenseIsEarliest =
        earliestExpense != null &&
        (earliestIncome == null ||
            earliestExpense.pending.first.isBefore(
              earliestIncome.pending.first,
            ));
    final title = expenseIsEarliest
        ? (earliestExpense.template.note?.isNotEmpty == true
              ? earliestExpense.template.note!
              : (byId[earliestExpense.template.categoryId]?.name ??
                    'An expense'))
        : (earliestIncome!.template.sourceLabel?.isNotEmpty == true
              ? earliestIncome.template.sourceLabel!
              : 'Income');
    final line = seriesCount == 1
        ? title
        : '$title and ${seriesCount - 1} more';

    return _Tile(
      head: Row(
        children: [
          Icon(Icons.repeat_rounded, size: 17, color: ui.amber),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'To confirm',
                maxLines: 1,
                style: inter(13, 20, weight: FontWeight.w600, color: ui.amber),
              ),
            ),
          ),
        ],
      ),
      figure: '$occurrences',
      line: line,
      lineColor: ui.text,
      background: tint(UiPalette.amberFill, 20),
      label:
          '${occurrences == 1 ? '1 payment' : '$occurrences payments'} '
          'to confirm, $line',
      onTap: (card) => pushGrowing<void>(
        card,
        page: (_) => const RecurringScreen(),
        color: tint(UiPalette.amberFill, 20),
        radius: 28,
      ),
    );
  }
}

/// Total balance across every active account (Phase 6). Only shown when there
/// are accounts, and masked by default so the figure never shows in public.
class _BalanceTile extends ConsumerWidget {
  const _BalanceTile();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final accounts = ref.watch(activeAccountsProvider).value ?? const [];
    final total = ref.watch(totalBalanceProvider);
    final hidden = ref.watch(balanceHiddenProvider);
    final count = accounts.length == 1
        ? '1 account'
        : '${accounts.length} accounts';
    void open(BuildContext card) => pushGrowing<void>(
      card,
      page: (_) => const AccountsScreen(),
      color: ui.card,
      radius: 28,
    );

    return Stack(
      children: [
        Positioned.fill(
          child: _Tile(
            head: Text('Balance', style: inter(13, 18, color: ui.dim)),
            figure: hidden ? MoneyShow.masked : total.show(),
            figureSize: 23,
            // Red against black alone would leak the sign, so only once shown.
            figureColor: !hidden && total.minor < 0 ? ui.red : null,
            line: count,
            label: hidden
                ? 'Balance hidden, $count'
                : 'Balance ${total.show()}, $count',
            onTap: open,
          ),
        ),
        // Sizes the row when this is the tallest tile; the visible one fills.
        const Opacity(
          opacity: 0,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: _Tile(head: SizedBox(), figure: '0', line: '0'),
            ),
          ),
        ),
        Positioned(
          top: 3,
          right: 10,
          child: Squash(
            onTap: () => ref.read(balanceHiddenProvider.notifier).toggle(),
            label: hidden ? 'Show balance' : 'Hide balance',
            child: SizedBox.square(
              dimension: 44,
              child: Icon(
                hidden
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded,
                size: 19,
                color: ui.dim,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Six months of spending on plum. Tap a month to read its total.
class _MonthsTile extends ConsumerStatefulWidget {
  const _MonthsTile();

  @override
  ConsumerState<_MonthsTile> createState() => _MonthsTileState();
}

class _MonthsTileState extends ConsumerState<_MonthsTile> {
  /// Null follows the current month, so a new month needs no reset.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final trend =
        ref.watch(monthsTrendProvider(DateTime(now.year, now.month))).value ??
        const <TrendBar>[];
    if (trend.isEmpty) return const SizedBox(height: 182);
    final at = (_picked ?? trend.length - 1).clamp(0, trend.length - 1);
    String name(int i) => DateFormat.MMMM().format(
      DateTime(now.year, now.month - (trend.length - 1 - i)),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.ui.nav,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name(at),
                  style: inter(14, 20, color: Colors.white),
                ),
              ),
              RollingText(
                trend[at].$2.show(),
                fromZero: false,
                style: sora(
                  17,
                  20,
                  weight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          UiBars(
            height: 112,
            selected: at,
            onSelect: (i) => setState(() => _picked = i),
            barColor: const Color(0x2EFFFFFF),
            activeColor: UiPalette.pink,
            labelColor: const Color(0xFFB9B3D9),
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
