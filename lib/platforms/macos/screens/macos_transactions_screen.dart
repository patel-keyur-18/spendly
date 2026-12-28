import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/accounts/account_repository.dart';
import '../../../features/expenses/all_transactions_screen.dart'
    show groupExpensesByDay, transactionsQueryKey;
import '../../../features/expenses/expense_repository.dart';
import '../../../features/expenses/receipt_repository.dart';
import '../../../features/expenses/widgets/expense_tile.dart' show dayHeading;
import '../../../features/home/dashboard_providers.dart';
import '../../../features/tags/tag_repository.dart';
import '../macos_sidebar.dart' show clock;
import '../macos_state.dart';
import '../widgets/macos_page.dart';

/// A month of expenses by day, with the one picked shown in full beside it.
///
/// Read only: nothing here edits or deletes. The whole month loads at once,
/// since the copy on a Mac only changes when it is synced.
class MacosTransactionsScreen extends ConsumerStatefulWidget {
  const MacosTransactionsScreen({super.key});

  @override
  ConsumerState<MacosTransactionsScreen> createState() =>
      _MacosTransactionsScreenState();
}

class _MacosTransactionsScreenState
    extends ConsumerState<MacosTransactionsScreen> {
  late (DateTime, DateTime) _range = monthBounds(DateTime.now());

  /// Empty shows everything.
  Set<int> _categories = {};

  /// Null follows the first one listed.
  int? _picked;
  String _search = '';

  /// What was last listed, and the month it is of.
  ((DateTime, DateTime), List<ExpenseRow>)? _held;
  final _searchBox = TextEditingController();
  final _list = FocusNode(debugLabel: 'transactions');

  @override
  void initState() {
    super.initState();
    _showAsked(ref.read(showExpenseProvider));
  }

  @override
  void dispose() {
    _searchBox.dispose();
    _list.dispose();
    super.dispose();
  }

  /// Turns to the expense picked on another page, clear of any filter.
  void _showAsked(ExpenseRow? e) {
    if (e == null) return;
    _range = monthBounds(e.date);
    _categories = {};
    _search = '';
    _searchBox.clear();
    _picked = e.id;
  }

  void _step(int by) => setState(() {
    _range = monthBounds(DateTime(_range.$1.year, _range.$1.month + by));
    _categories = {};
    _picked = null;
  });

  /// Up and down the list with the arrow keys.
  void _move(List<ExpenseRow> shown, int? at, int by) {
    if (shown.isEmpty) return;
    final i = shown.indexWhere((e) => e.id == at);
    final to = shown[(i + by).clamp(0, shown.length - 1)].id;
    setState(() => _picked = to);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = GlobalObjectKey(('tx', to)).currentContext;
      if (row == null || !row.mounted) return;
      for (final policy in const [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        Scrollable.ensureVisible(row, alignmentPolicy: policy);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(showExpenseProvider, (_, e) => setState(() => _showAsked(e)));
    final now = DateTime.now();
    final month = _range.$1;
    final atNow = month.year == now.year && month.month == now.month;
    final key = transactionsQueryKey(
      searching: false,
      search: _search,
      range: _range,
      limit: 5000,
      categoryKey: (_categories.toList()..sort()).join(','),
      now: now,
    );
    final async = ref.watch(expensesInRangeProvider(key));
    // What is listed stays until the next search or month is ready.
    if (async.hasValue) _held = (_range, async.value!);
    final (listed, shown) = _held ?? (_range, const <ExpenseRow>[]);
    final picked =
        shown.where((e) => e.id == _picked).firstOrNull ?? shown.firstOrNull;
    final filtered = _categories.isNotEmpty || _search.trim().isNotEmpty;

    return MacPage(
      title: 'Transactions',
      fills: true,
      turn: listed,
      trailing: _MonthStep(
        month: month,
        onPrevious: () => _step(-1),
        onNext: atNow ? null : () => _step(1),
      ),
      builder: (context, room) {
        final list = async.hasError
            ? UiError(
                message: "Couldn't load transactions.",
                onRetry: () => ref.invalidate(expensesInRangeProvider(key)),
              )
            : _held == null
            ? const UiLoading()
            : _Listed(
                key: ValueKey(listed),
                range: listed,
                now: now,
                expenses: shown,
                categories: _categories,
                picked: picked?.id,
                focus: _list,
                empty: filtered
                    ? 'Nothing matches this month.'
                    : atNow
                    ? 'Nothing spent yet this month.'
                    : 'Nothing spent in ${DateFormat.MMMM().format(month)}.',
                onPick: (e) {
                  _list.requestFocus();
                  setState(() => _picked = e.id);
                },
              );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              // Room for the shadows of the search box and the chips.
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  SizedBox(
                    width: 250,
                    child: _Search(
                      controller: _searchBox,
                      hint: atNow
                          ? 'Search this month'
                          : 'Search ${DateFormat.MMMM().format(month)}',
                      onChanged: (v) => setState(() => _search = v),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _Filters(
                      all:
                          ref.watch(categoriesInRangeProvider(_range)).value ??
                          const [],
                      picked: _categories,
                      onChanged: (v) => setState(() => _categories = v),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SizedBox.expand(
                      child: CallbackShortcuts(
                        bindings: {
                          const SingleActivator(
                            LogicalKeyboardKey.arrowDown,
                          ): () =>
                              _move(shown, picked?.id, 1),
                          const SingleActivator(
                            LogicalKeyboardKey.arrowUp,
                          ): () =>
                              _move(shown, picked?.id, -1),
                        },
                        child: Focus(focusNode: _list, child: list),
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),
                  SizedBox(
                    width: 312,
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.only(bottom: 20),
                      child: picked == null
                          ? null
                          : _Details(key: ValueKey(picked.id), expense: picked),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// ‹ December 2026 ›
class _MonthStep extends StatelessWidget {
  const _MonthStep({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      UiIconButton(
        icon: Icons.chevron_left_rounded,
        label: 'Previous month',
        onTap: onPrevious,
      ),
      SizedBox(
        width: 150,
        child: Center(
          child: SlideText(
            DateFormat.yMMMM().format(month),
            order: month,
            style: sora(
              16,
              24,
              weight: FontWeight.w600,
              color: context.ui.text,
            ),
          ),
        ),
      ),
      UiIconButton(
        icon: Icons.chevron_right_rounded,
        label: 'Next month',
        onTap: onNext,
      ),
    ],
  );
}

class _Search extends StatefulWidget {
  const _Search({
    required this.controller,
    required this.hint,
    required this.onChanged,
  });

  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  late final _focus = FocusNode()..addListener(() => setState(() {}));

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _clear() {
    widget.controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          _clear();
          _focus.unfocus();
        },
      },
      child: Container(
        height: 44,
        padding: const EdgeInsets.only(left: 14),
        decoration: BoxDecoration(
          color: ui.card,
          borderRadius: BorderRadius.circular(15),
          boxShadow: ui.cardShadow,
          border: ui.cardBorder,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: _focus.hasFocus
              ? Border.all(color: UiPalette.primary, width: 2)
              : null,
        ),
        child: Row(
          children: [
            Icon(Icons.search_rounded, size: 20, color: ui.dim),
            const SizedBox(width: 9),
            Expanded(
              child: TextField(
                controller: widget.controller,
                focusNode: _focus,
                onChanged: widget.onChanged,
                cursorColor: UiPalette.primary,
                style: inter(14, 20, color: ui.text),
                decoration: uiInput(
                  context,
                  hint: widget.hint,
                  hintStyle: inter(14, 20, color: ui.dim),
                ),
              ),
            ),
            if (widget.controller.text.isEmpty)
              const SizedBox(width: 14)
            else
              Squash(
                onTap: _clear,
                label: 'Clear the search',
                focusRadius: 12,
                child: SizedBox.square(
                  dimension: 40,
                  child: Icon(Icons.close_rounded, size: 18, color: ui.dim),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// "All", then as many categories as fit; the rest are behind "More", where
/// several can be picked at once.
class _Filters extends StatelessWidget {
  const _Filters({
    required this.all,
    required this.picked,
    required this.onChanged,
  });

  /// Categories with something in this month.
  final List<CategoryRow> all;
  final Set<int> picked;
  final ValueChanged<Set<int>> onChanged;

  Future<void> _more(BuildContext context, BuildContext anchor) async {
    final chosen = await showCategoryFilter(
      context,
      anchor: anchor,
      categories: all,
      picked: picked,
    );
    if (chosen != null) onChanged(chosen);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fits = fitCount(
        [
          UiChip.measure(context, 'All'),
          for (final c in all) UiChip.measure(context, c.name, icon: true),
        ],
        box.maxWidth,
        gap: 8,
        moreWidth: 96,
      );
      final shown = all.take(math.max(0, fits - 1)).toList();
      final hidden = picked.difference({for (final c in shown) c.id}).length;
      return Row(
        children: [
          UiChip(
            label: 'All',
            isToggle: true,
            selected: picked.isEmpty,
            onTap: () => onChanged({}),
          ),
          for (final c in shown) ...[
            const SizedBox(width: 8),
            UiChip(
              label: c.name,
              icon: iconForEmoji(c.icon) ?? Icons.sell_rounded,
              isToggle: true,
              selected: picked.contains(c.id),
              // One at a time here; a second click takes it off again.
              onTap: () => onChanged(
                picked.length == 1 && picked.contains(c.id) ? {} : {c.id},
              ),
            ),
          ],
          if (shown.length < all.length) ...[
            const SizedBox(width: 8),
            UiMore(
              label: hidden == 0
                  ? 'More categories'
                  : 'More categories, $hidden picked',
              height: 40,
              radius: 20,
              color: hidden == 0 ? null : tint(UiPalette.primary, 22),
              onTap: (anchor) => _more(context, anchor),
            ),
          ],
        ],
      );
    },
  );
}

/// Every category of the month, to pick any number of. Null when closed
/// without choosing.
Future<Set<int>?> showCategoryFilter(
  BuildContext context, {
  required BuildContext anchor,
  required List<CategoryRow> categories,
  required Set<int> picked,
}) {
  final chosen = {...picked};
  return showUiPopup<Set<int>>(
    context,
    anchor: anchor,
    title: 'Show only',
    width: 500,
    height: 520,
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
    builder: (_) => StatefulBuilder(
      builder: (context, setState) => MacGrid(
        across: 3,
        height: 52,
        gap: 8,
        children: [
          for (final c in categories)
            _Choice(
              category: c,
              picked: chosen.contains(c.id),
              onTap: () => setState(() {
                if (!chosen.remove(c.id)) chosen.add(c.id);
              }),
            ),
        ],
      ),
    ),
    footer: Builder(
      builder: (context) => Row(
        children: [
          Expanded(
            child: UiDialogButton(
              label: 'Show all',
              onTap: () => Navigator.of(context).pop(<int>{}),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: UiCta(
              label: 'Show these',
              height: 54,
              onTap: () => Navigator.of(context).pop(chosen),
            ),
          ),
        ],
      ),
    ),
  );
}

class _Choice extends StatelessWidget {
  const _Choice({
    required this.category,
    required this.picked,
    required this.onTap,
  });

  final CategoryRow category;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = category.color;
    return Squash(
      onTap: onTap,
      label: category.name,
      selected: picked,
      focusRadius: 17,
      sx: 0.94,
      sy: 0.88,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: picked
              ? Color.alphaBlend(tint(color, 20), ui.popup)
              : ui.popupFill,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(
            color: picked ? color : Colors.transparent,
            width: 2.5,
          ),
        ),
        child: Row(
          children: [
            CategoryIcon(category.icon, size: 20, color: ui.icon(color)),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(13, 18, weight: FontWeight.w600, color: ui.text),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The days on plum, then every expense under its day.
class _Listed extends ConsumerWidget {
  const _Listed({
    super.key,
    required this.range,
    required this.now,
    required this.expenses,
    required this.categories,
    required this.picked,
    required this.focus,
    required this.empty,
    required this.onPick,
  });

  final (DateTime, DateTime) range;
  final DateTime now;
  final List<ExpenseRow> expenses;
  final Set<int> categories;
  final int? picked;
  final FocusNode focus;
  final String empty;
  final ValueChanged<ExpenseRow> onPick;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byId = ref.watch(categoriesByIdProvider);
    final accounts = ref.watch(accountsByIdProvider);
    final receipts =
        ref.watch(expenseIdsWithReceiptProvider).value ?? const <int>{};
    final items = <Object>[];
    final totals = <DateTime, Money>{};
    for (final day in groupExpensesByDay(expenses).entries) {
      items
        ..add(day.key)
        ..addAll(day.value);
      totals[day.key] = sumMoney(day.value);
    }
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: ListView.builder(
        padding: const EdgeInsets.only(bottom: 20),
        itemCount: 1 + math.max(1, items.length),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Rise(
              child: _DaysCard(
                range: range,
                now: now,
                expenses: expenses,
                // Categories left out of the totals are left out here too,
                // unless they were asked for.
                leaveOut: categories.isEmpty
                    ? ignoredCategoryIds(byId)
                    : const {},
              ),
            );
          }
          if (items.isEmpty) {
            return MacEmpty(
              icon: Icons.receipt_long_rounded,
              message: empty,
              height: 320,
            );
          }
          final item = items[i - 1];
          if (item is DateTime) {
            return Padding(
              padding: EdgeInsets.fromLTRB(6, i == 1 ? 14 : 6, 6, 6),
              child: Rise(
                index: math.min(i + 1, 9),
                child: _DayName(day: item, total: totals[item]!),
              ),
            );
          }
          final e = item as ExpenseRow;
          return Padding(
            key: ValueKey(e.id),
            padding: const EdgeInsets.only(bottom: 8),
            child: Rise(
              index: math.min(i + 1, 9),
              child: _Row(
                key: GlobalObjectKey(('tx', e.id)),
                expense: e,
                category: byId[e.categoryId],
                account: accounts[e.accountId],
                receipt: receipts.contains(e.id),
                picked: e.id == picked,
                onTap: () => onPick(e),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayName extends StatelessWidget {
  const _DayName({required this.day, required this.total});

  final DateTime day;
  final Money total;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          dayHeading(day),
          style: sora(16, 24, weight: FontWeight.w600, color: context.ui.text),
        ),
      ),
      Text(total.show(), style: inter(13, 18, color: context.ui.dim)),
    ],
  );
}

/// What each day of the month cost. Tap a bar to read that day.
class _DaysCard extends StatefulWidget {
  const _DaysCard({
    required this.range,
    required this.now,
    required this.expenses,
    required this.leaveOut,
  });

  final (DateTime, DateTime) range;
  final DateTime now;
  final List<ExpenseRow> expenses;
  final Set<int> leaveOut;

  @override
  State<_DaysCard> createState() => _DaysCardState();
}

class _DaysCardState extends State<_DaysCard> {
  /// Null follows today, or the month's last day.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    const quiet = Color(0xFFC9C4E4);
    final now = widget.now;
    final month = widget.range.$1;
    final current = month.year == now.year && month.month == now.month;
    final last = current
        ? now.day
        : DateUtils.getDaysInMonth(month.year, month.month);
    final counted = [
      for (final e in widget.expenses)
        if (!widget.leaveOut.contains(e.categoryId)) e,
    ];
    final totals = dailyTotals(counted, month);
    final at = math.min(_picked ?? last, last);
    DateTime date(int d) => DateTime(month.year, month.month, d);
    final n = counted.length;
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
                      dayHeading(date(at)),
                      style: inter(14, 20, color: quiet),
                    ),
                    MacFigure(
                      (totals[at] ?? Money.zero).show(),
                      26,
                      color: Colors.white,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Text(
                '${sumMoney(counted).show()} '
                '${current ? 'this month' : 'in ${DateFormat.MMMM().format(month)}'}, '
                '$n ${n == 1 ? 'expense' : 'expenses'}',
                style: inter(13, 20, color: quiet),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) => _bars(
              context,
              // Two digits need this much; with less, only some are named.
              few: box.maxWidth / last < 20,
              last: last,
              at: at,
              totals: totals,
              date: date,
            ),
          ),
        ],
      ),
    );
  }

  Widget _bars(
    BuildContext context, {
    required bool few,
    required int last,
    required int at,
    required Map<int, Money> totals,
    required DateTime Function(int) date,
  }) {
    const quiet = Color(0xFFC9C4E4);
    bool named(int d) =>
        !few || d == at || ((d == 1 || d % 5 == 0) && (d - at).abs() > 1);
    return UiBars(
      height: 104,
      gap: few ? 3 : 5,
      radius: few ? 5 : 7,
      looseLabels: few,
      selected: at - 1,
      onSelect: (i) => setState(() => _picked = i + 1),
      barColor: const Color(0x2BFFFFFF),
      activeColor: UiPalette.pink,
      labelColor: quiet,
      activeLabelColor: Colors.white,
      data: [
        for (var d = 1; d <= last; d++)
          UiBarDatum(
            label: named(d) ? '$d' : '',
            value: (totals[d]?.minor ?? 0).toDouble(),
            spoken:
                '${dayHeading(date(d))}, '
                '${(totals[d] ?? Money.zero).show()}',
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.expense,
    required this.category,
    required this.account,
    required this.receipt,
    required this.picked,
    required this.onTap,
  });

  final ExpenseRow expense;
  final CategoryRow? category;
  final AccountRow? account;
  final bool receipt;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = category?.color ?? ui.dim;
    final title = _nameOf(expense, category);
    final under = [category?.name ?? 'Expense', ?account?.name].join(', ');
    return Squash(
      onTap: onTap,
      label: '$title, ${expense.amount.show()}, $under',
      selected: picked,
      focusRadius: 20,
      lifts: false,
      sx: 0.985,
      sy: 0.93,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 0, 16, 0),
        decoration: BoxDecoration(
          color: Color.alphaBlend(tint(color, 15), ui.bg),
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: picked ? Border.all(color: ui.text, width: 2.5) : null,
        ),
        child: MacRow(
          minHeight: 60,
          amountSize: 15,
          leading: UiIconBox.category(
            category?.icon ?? '💸',
            color,
            size: 42,
            solid: true,
          ),
          title: title,
          subtitle: under,
          subtitleColor: ui.text,
          amount: expense.amount.show(),
          detail: _abroad(expense),
          mark: receipt
              ? Icon(Icons.receipt_long_rounded, size: 14, color: ui.dim)
              : null,
        ),
      ),
    );
  }
}

String _nameOf(ExpenseRow e, CategoryRow? category) =>
    e.note?.isNotEmpty == true ? e.note! : category?.name ?? 'Expense';

/// What was actually paid, for an expense in another currency.
String? _abroad(ExpenseRow e) => e.isForeign
    ? e.fxAmount!.formatAs(e.fxCurrency!).replaceFirst(RegExp(r'\.00$'), '')
    : null;

/// Everything about the one picked.
class _Details extends ConsumerWidget {
  const _Details({super.key, required this.expense});

  final ExpenseRow expense;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final e = expense;
    final category = ref.watch(categoriesByIdProvider)[e.categoryId];
    final accounts = ref.watch(accountsByIdProvider);
    final color = category?.color ?? ui.dim;
    final from = accounts[e.accountId]?.name;
    final to = accounts[e.toAccountId]?.name;
    final event = ref.watch(tagsByIdProvider)[e.tagId]?.name;
    final receipt =
        ref.watch(expenseIdsWithReceiptProvider).value?.contains(e.id) ?? false;
    return _FromSide(
      child: UiCard(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: Color.alphaBlend(tint(color, 17), ui.card),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiIconBox.category(
                      category?.icon ?? '💸',
                      color,
                      size: 52,
                      radius: 18,
                      solid: true,
                      iconSize: 24,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _nameOf(e, category),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        16,
                        20,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        e.amount.show(),
                        style: sora(34, 44, color: ui.text),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
                child: UiDivided(
                  children: [
                    MacFact('Category', category?.name ?? 'None'),
                    if (from != null) MacFact('Paid from', from),
                    if (to != null) MacFact('Paid to', to),
                    MacFact('Date', DateFormat('d MMMM y').format(e.date)),
                    MacFact('Time', clock(e.date)),
                    if (e.isForeign) MacFact('Paid abroad', _abroad(e)!),
                    if (event != null) MacFact('Event', event),
                    if (e.note?.isNotEmpty == true) MacFact('Note', e.note!),
                    if (e.paymentMethod?.isNotEmpty == true)
                      MacFact('Paid by', e.paymentMethod!),
                    if (receipt) _Receipt(expenseId: e.id),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
                child: Text(
                  'To change or delete it, use Spendly on your iPhone.',
                  style: inter(13, 18, color: ui.dim),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The photo kept with an expense, one click away.
class _Receipt extends ConsumerWidget {
  const _Receipt({required this.expenseId});

  final int expenseId;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final photo = await ref
        .read(receiptRepositoryProvider)
        .forExpense(expenseId);
    if (photo == null || !context.mounted) return;
    await showUiDialog<void>(
      context,
      builder: (context) => UiDialogCard(
        icon: Icons.receipt_long_rounded,
        title: 'Receipt',
        actions: [
          UiDialogButton(
            label: 'Close',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.55,
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: InteractiveViewer(
              child: Image.memory(photo, semanticLabel: 'Photo of the receipt'),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 46),
    child: Row(
      children: [
        Expanded(
          child: Text('Receipt', style: inter(14, 20, color: context.ui.dim)),
        ),
        MacLink('See the photo', onTap: () => _open(context, ref)),
      ],
    ),
  );
}

/// Slides in a little from the right, for the next one picked.
class _FromSide extends StatelessWidget {
  const _FromSide({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: context.calm ? 1 : 0, end: 1),
    duration: context.calm ? Duration.zero : const Duration(milliseconds: 420),
    curve: const Cubic(0.2, 0.9, 0.2, 1),
    child: child,
    builder: (context, t, child) => Opacity(
      opacity: 0.4 + 0.6 * t,
      child: Transform.translate(offset: Offset(26 * (1 - t), 0), child: child),
    ),
  );
}
