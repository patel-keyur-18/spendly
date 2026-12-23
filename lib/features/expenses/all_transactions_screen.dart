import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../home/dashboard_providers.dart';
import '../reports/report_providers.dart';
import 'expense_repository.dart';
import 'widgets/expense_tile.dart';

/// Groups a newest-first expense list into calendar-day buckets, preserving
/// order (most recent day first, newest-within-day first).
Map<DateTime, List<ExpenseRow>> groupExpensesByDay(List<ExpenseRow> expenses) {
  final groups = <DateTime, List<ExpenseRow>>{};
  for (final e in expenses) {
    final day = DateTime(e.date.year, e.date.month, e.date.day);
    groups.putIfAbsent(day, () => []).add(e);
  }
  return groups;
}

bool _isCalendarMonth((DateTime, DateTime) range) {
  final bounds = monthBounds(range.$1);
  return bounds.$1 == range.$1 && bounds.$2 == range.$2;
}

/// The `(start, end, limit, categoryKey, search)` key that drives
/// [expensesInRangeProvider]. Pulled out as a free function, same reason as
/// [backdatePickerBounds] — and specifically so its stability can be
/// unit-tested, after a real bug where it wasn't stable.
///
/// A search escapes [range] and looks across all history — see
/// [AllTransactionsScreen]'s search chip. The upper bound for that is derived
/// from [now] truncated to the DAY, never a raw `DateTime.now()` evaluated on
/// the fly: a `StreamProvider.family` key is compared by value, and
/// `DateTime` equality is exact to the microsecond, so a fresh
/// `DateTime.now()` produces a NEW key on every rebuild — not just when the
/// search text changes, but on cursor blinks, focus changes, anything that
/// triggers `build()`. Riverpod then tears down whatever query was in flight
/// for the previous key and restarts a brand-new one from scratch, which
/// starved every query of the time it needed to ever deliver a result: the
/// search box got stuck on a permanent loading spinner. Truncating to the day
/// means the key is stable for an entire session — today's date can't be
/// earlier than any possible expense, since Quick Add never allows a
/// future-dated one.
(DateTime, DateTime, int, String, String) transactionsQueryKey({
  required bool searching,
  required String search,
  required (DateTime, DateTime) range,
  required int limit,
  required String categoryKey,
  required DateTime now,
}) {
  final effectiveRange = searching
      ? (
          // Comfortably before any possible expense: entry is capped at 90
          // days of backdating and the app has no pre-2000 history to import.
          DateTime(2000),
          DateTime(now.year, now.month, now.day).add(const Duration(days: 1)),
        )
      : range;
  return (effectiveRange.$1, effectiveRange.$2, limit, categoryKey, search);
}

/// Full transaction list for a date range, grouped by day, under a chart of
/// what each day cost. Opened either locked to today (from Home's Today tile)
/// or with a month/custom-range switcher.
class AllTransactionsScreen extends ConsumerStatefulWidget {
  const AllTransactionsScreen({
    super.key,
    required this.initialRange,
    required this.title,
    this.showRangeSwitcher = false,
    this.initialCategoryIds = const {},
  });

  final (DateTime, DateTime) initialRange;
  final String title;
  final bool showRangeSwitcher;

  /// Categories already filtered to when the list opens, e.g. from a report.
  final Set<int> initialCategoryIds;

  @override
  ConsumerState<AllTransactionsScreen> createState() =>
      _AllTransactionsScreenState();
}

/// Page size for the transactions list — how many rows load up front and how
/// many each scroll-to-bottom adds. Keeps memory/build bounded on huge ranges.
const _pageSize = 100;

class _AllTransactionsScreenState extends ConsumerState<AllTransactionsScreen> {
  late (DateTime, DateTime) _range = widget.initialRange;
  int _limit = _pageSize;
  late Set<int> _selectedCategoryIds = {...widget.initialCategoryIds};

  /// Day picked in the chart; null reads out the latest one.
  DateTime? _day;
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  bool _searching = false;

  /// The page already on screen and what it was for, kept up while a longer
  /// one loads. Falling back to a spinner would throw the scroll position away.
  ((DateTime, DateTime, String, String), List<ExpenseRow>)? _loaded;
  String _search = '';

  String get _categoryKey => (_selectedCategoryIds.toList()..sort()).join(',');

  bool get _isSearching => _search.trim().isNotEmpty;

  (DateTime, DateTime, int, String, String) _key(DateTime now) =>
      transactionsQueryKey(
        searching: _isSearching,
        search: _search,
        range: _range,
        limit: _limit,
        // A search looks across everything; the filter row isn't on screen
        // then, so it must not narrow the results unseen.
        categoryKey: _isSearching ? '' : _categoryKey,
        now: now,
      );

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    // Back to page one: results the user hasn't seen shouldn't inherit a
    // scroll-grown limit from the previous query.
    setState(() {
      _search = value;
      _limit = _pageSize;
    });
  }

  void _toggleSearch() {
    setState(() {
      _searching = !_searching;
      if (!_searching) {
        _searchController.clear();
        _search = '';
        _limit = _pageSize;
      }
    });
    if (_searching) _searchFocusNode.requestFocus();
  }

  /// Grow the limit when the user nears the bottom and the current page is full
  /// (a short page means the range is exhausted — nothing more to load).
  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 400) return;
    // staleness-ok: reads the same page build() already watches, for pagination bookkeeping.
    final loaded = ref
        .read(expensesInRangeProvider(_key(DateTime.now())))
        .asData
        ?.value
        .length;
    if (loaded != null && loaded >= _limit) {
      setState(() => _limit += _pageSize);
    }
  }

  void _stepMonth(int delta) {
    final anchor = DateTime(_range.$1.year, _range.$1.month + delta, 1);
    setState(() {
      _range = monthBounds(anchor);
      _limit = _pageSize;
      _selectedCategoryIds = {};
      _day = null;
    });
  }

  static DateTime _earlier(DateTime a, DateTime b) => a.isBefore(b) ? a : b;

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(
        start: _range.$1,
        // This month's range runs past today, which the picker won't accept.
        end: _earlier(
          _range.$2.subtract(const Duration(days: 1)),
          DateTime(now.year, now.month, now.day),
        ),
      ),
    );
    if (picked == null) return;
    final start = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
    );
    final end = DateTime(
      picked.end.year,
      picked.end.month,
      picked.end.day,
    ).add(const Duration(days: 1));
    setState(() {
      _range = (start, end);
      _limit = _pageSize;
      _selectedCategoryIds = {};
      _day = null;
    });
  }

  /// Months and custom ranges. Stays open while stepping, so moving back a few
  /// months is a few taps in one place.
  Future<void> _openPeriodSheet() => showUiSheet<void>(
    context,
    title: 'Period',
    builder: (sheetContext) => StatefulBuilder(
      builder: (_, setSheetState) {
        final now = DateTime.now();
        final month = _isCalendarMonth(_range);
        final current =
            month && _range.$1.year == now.year && _range.$1.month == now.month;
        void step(int delta) {
          _stepMonth(delta);
          setSheetState(() {});
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UiMonthStepper(
              label: _periodLabel(now),
              onPrevious: () => step(-1),
              onNext: current ? null : () => step(1),
            ),
            const SizedBox(height: 12),
            UiOption(
              icon: Icons.date_range_rounded,
              title: 'Custom range',
              subtitle: month ? 'Any start and end day' : _periodLabel(now),
              selected: !month,
              onTap: () async {
                await _pickCustomRange();
                if (sheetContext.mounted) Navigator.of(sheetContext).pop();
              },
            ),
            if (!current)
              UiOption(
                icon: Icons.today_rounded,
                color: UiPalette.pink,
                title: 'Back to this month',
                onTap: () {
                  setState(() {
                    _range = monthBounds(now);
                    _limit = _pageSize;
                    _selectedCategoryIds = {};
                    _day = null;
                  });
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: 4),
            UiCta(
              label: 'Show expenses',
              onTap: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        );
      },
    ),
  );

  String _periodLabel(DateTime now) {
    if (_isCalendarMonth(_range)) {
      return DateFormat(
        _range.$1.year == now.year ? 'MMMM' : 'MMMM yyyy',
      ).format(_range.$1);
    }
    final last = _range.$2.subtract(const Duration(days: 1));
    final df = DateFormat('d MMM');
    return DateUtils.isSameDay(_range.$1, last)
        ? df.format(last)
        : '${df.format(_range.$1)} to ${df.format(last)}';
  }

  void _toggleCategory(int id) => setState(() {
    _selectedCategoryIds = {..._selectedCategoryIds};
    if (!_selectedCategoryIds.remove(id)) _selectedCategoryIds.add(id);
    _limit = _pageSize;
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final key = _key(now);
    var async = ref.watch(expensesInRangeProvider(key));
    final query = (key.$1, key.$2, key.$4, key.$5);
    if (async.hasValue) {
      _loaded = (query, async.value!);
    } else if (!async.hasError && _loaded != null) {
      // Keeps the list while a longer page, or another period, loads.
      async = AsyncData(_loaded!.$2);
    }
    final shownFor = _loaded == null
        ? _range
        : (_loaded!.$1.$1, _loaded!.$1.$2);
    final byId = ref.watch(categoriesByIdProvider);
    final inRange =
        ref.watch(categoriesInRangeProvider((_range.$1, _range.$2))).value ??
        const <CategoryRow>[];

    // Flatten day-groups into a single list (DateTime = header, ExpenseRow =
    // tile) so only the visible rows are built instead of every tile up front.
    final items = <Object>[];
    final dayTotals = <DateTime, Money>{};
    for (final entry in groupExpensesByDay(
      async.value ?? const <ExpenseRow>[],
    ).entries) {
      items.add(entry.key);
      items.addAll(entry.value);
      dayTotals[entry.key] = entry.value.fold(
        Money.zero,
        (sum, e) => sum + e.amount,
      );
    }

    final top = <Widget>[
      UiTopBar(
        title: widget.title,
        actions: [
          UiIconButton(
            icon: _searching ? Icons.close_rounded : Icons.search_rounded,
            label: _searching ? 'Close search' : 'Search transactions',
            onTap: _toggleSearch,
          ),
          // Hidden while searching: a search looks across all history.
          if (widget.showRangeSwitcher && !_searching)
            UiIconButton(
              icon: Icons.tune_rounded,
              label: 'Choose period',
              onTap: _openPeriodSheet,
            ),
        ],
      ),
      if (_searching)
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: _SearchField(
            controller: _searchController,
            focusNode: _searchFocusNode,
            onChanged: _onSearchChanged,
          ),
        )
      else ...[
        Rise(
          child: _DaysCard(
            range: _range,
            categoryIds: _selectedCategoryIds,
            now: now,
            period:
                _isCalendarMonth(_range) &&
                    _range.$1.isAfter(DateTime(now.year, now.month, 0))
                ? 'this month'
                : 'in ${_periodLabel(now)}',
            singleDay: !widget.showRangeSwitcher,
            picked: _day,
            onPick: (d) => setState(() => _day = d),
          ),
        ),
        if (inRange.length > 1)
          Rise(
            index: 1,
            child: Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: _FilterRow(
                categories: inRange,
                selected: _selectedCategoryIds,
                onToggle: _toggleCategory,
                onClear: () => setState(() {
                  _selectedCategoryIds = {};
                  _limit = _pageSize;
                }),
              ),
            ),
          ),
      ],
    ];

    final Widget? state = async.when(
      loading: () => const SizedBox(height: 260, child: UiLoading()),
      error: (e, _) => UiError(
        message: 'Could not load transactions.',
        onRetry: () => ref.invalidate(expensesInRangeProvider(key)),
      ),
      data: (expenses) => expenses.isNotEmpty
          ? null
          : UiEmpty(
              icon: _isSearching
                  ? Icons.search_off_rounded
                  : Icons.receipt_long_rounded,
              message: _isSearching
                  ? 'Nothing matches "${_search.trim()}".'
                  : widget.showRangeSwitcher
                  ? 'No transactions in this range.'
                  : 'Nothing spent today.',
            ),
    );

    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: Chain(
        turn: shownFor,
        child: ListView.builder(
          controller: _scrollController,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(
            uiGutter,
            pad.top,
            uiGutter,
            24 + pad.bottom,
          ),
          itemCount: top.length + (state == null ? items.length : 1),
          itemBuilder: (context, i) {
            if (i < top.length) return top[i];
            if (state != null) return state;
            final at = i - top.length;
            final item = items[at];
            if (item is DateTime) {
              return Rise(
                key: ValueKey((shownFor, item)),
                index: math.min(at + 1, 10),
                child: DayGroupHeader(
                  item,
                  total: dayTotals[item]!,
                  first: at == 0,
                ),
              );
            }
            final e = item as ExpenseRow;
            final tile = Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExpenseTile(
                expense: e,
                category: byId[e.categoryId],
                style: ExpenseTileStyle.tinted,
                // Search results come from any time, so say when.
                showDay: _isSearching,
              ),
            );
            return Rise(
              // The same expense in another period is a new arrival there.
              key: ValueKey((shownFor, e.id)),
              index: math.min(at + 1, 10),
              child: tile,
            );
          },
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Container(
      constraints: const BoxConstraints(minHeight: 52),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: ui.card,
        borderRadius: BorderRadius.circular(18),
        boxShadow: ui.cardShadow,
        border: ui.cardBorder,
      ),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 22, color: ui.dim),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              style: inter(16, 22, color: ui.text),
              decoration: uiInput(context, hint: 'Note, category or amount'),
            ),
          ),
        ],
      ),
    );
  }
}

/// What each day cost, on plum. Tap a bar to read that day.
class _DaysCard extends ConsumerWidget {
  const _DaysCard({
    required this.range,
    required this.categoryIds,
    required this.now,
    required this.period,
    required this.singleDay,
    required this.picked,
    required this.onPick,
  });

  final (DateTime, DateTime) range;
  final Set<int> categoryIds;
  final DateTime now;
  final String period;
  final bool singleDay;
  final DateTime? picked;
  final ValueChanged<DateTime> onPick;

  /// Bars that fit comfortably; the month so far shows its latest ones.
  static const _recent = 13;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportProvider(range)).value;
    final listed = [
      for (final e in report?.expenses ?? const <ExpenseRow>[])
        if (categoryIds.isEmpty || categoryIds.contains(e.categoryId)) e,
    ];
    // Categories left out of totals are left out here too, so a day's figure
    // agrees with the total beside it and with Home. Filtering to one shows it.
    final leftOut = {
      if (categoryIds.isEmpty)
        for (final (c, _, _)
            in report?.ignoredBreakdown ?? const <CategorySlice>[])
          c.id,
    };
    final byDay = <DateTime, int>{};
    for (final e in listed) {
      if (leftOut.contains(e.categoryId)) continue;
      final d = DateTime(e.date.year, e.date.month, e.date.day);
      byDay[d] = (byDay[d] ?? 0) + e.amountMinor;
    }

    final today = DateTime(now.year, now.month, now.day);
    final rangeEnd = DateTime(range.$2.year, range.$2.month, range.$2.day - 1);
    final last = rangeEnd.isAfter(today) ? today : rangeEnd;
    // Calendar steps rather than 24-hour ones, so a clock change can't skip
    // or repeat a day.
    var span = 1;
    while (span < 31 &&
        !DateTime(last.year, last.month, last.day - span).isBefore(range.$1)) {
      span++;
    }
    if (last == today) span = math.min(span, _recent);
    final days = [
      for (var i = span - 1; i >= 0; i--)
        DateTime(last.year, last.month, last.day - i),
    ];
    final at = picked == null
        ? days.length - 1
        : math.max(0, days.indexOf(picked!));
    final day = days[at];
    final amount = Money.fromMinor(byDay[day] ?? 0).show();

    final all = sumMoney(listed);
    final ignored = categoryIds.isEmpty
        ? (report?.ignoredTotal ?? Money.zero)
        : Money.zero;
    final total = all - ignored;
    const dim = Color(0xFFB9B3D9);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.ui.nav,
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SlideText(
                      DateFormat('EEEE d').format(day),
                      order: day,
                      style: inter(14, 20, color: dim),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RollingText(
                        amount,
                        fromZero: false,
                        style: sora(30, 40, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (!singleDay)
                      RollingText(
                        '${total.show()} $period',
                        fromZero: false,
                        maxLines: 2,
                        textAlign: TextAlign.end,
                        style: inter(14, 20, color: dim),
                      )
                    else
                      Text(
                        listed.length == 1
                            ? '1 expense'
                            : '${listed.length} expenses',
                        style: inter(14, 20, color: dim),
                      ),
                    // Categories set to "ignore in totals" are still listed
                    // below, so say why the figures differ.
                    if (ignored.minor > 0)
                      Text(
                        'plus ${ignored.show()} left out of totals',
                        textAlign: TextAlign.end,
                        style: inter(12, 16, color: dim),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (!singleDay && days.length > 1) ...[
            const SizedBox(height: 14),
            UiBars(
              height: 96,
              gap: days.length > 16 ? 3 : 5,
              radius: days.length > 16 ? 5 : 8,
              showLabels: false,
              selected: at,
              onSelect: (i) => onPick(days[i]),
              barColor: const Color(0x29FFFFFF),
              activeColor: UiPalette.pink,
              data: [
                for (final d in days)
                  UiBarDatum(
                    label: '',
                    value: (byDay[d] ?? 0).toDouble(),
                    spoken:
                        '${DateFormat('EEEE d MMMM').format(d)}, '
                        '${Money.fromMinor(byDay[d] ?? 0).show()}',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// "All" and as many categories as fit; the rest fold into "More", which
/// opens every category to pick from.
class _FilterRow extends StatelessWidget {
  const _FilterRow({
    required this.categories,
    required this.selected,
    required this.onToggle,
    required this.onClear,
  });

  final List<CategoryRow> categories;
  final Set<int> selected;
  final ValueChanged<int> onToggle;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const gap = 8.0, more = 66.0;
      final all = UiChip.measure(context, 'All');
      int fitting(List<CategoryRow> list) => fitCount(
        [for (final c in list) UiChip.measure(context, c.name, icon: true)],
        box.maxWidth - all - gap,
        gap: gap,
        moreWidth: more,
      );
      // A filter picked in the popup must be visible in the row, so anything
      // chosen that would be folded away moves to the front.
      var ordered = categories;
      var fit = fitting(ordered);
      if (ordered.skip(fit).any((c) => selected.contains(c.id))) {
        ordered = [
          for (final c in categories)
            if (selected.contains(c.id)) c,
          for (final c in categories)
            if (!selected.contains(c.id)) c,
        ];
        fit = fitting(ordered);
      }
      return Row(
        children: [
          SizedBox(
            width: all,
            child: UiChip(
              label: 'All',
              selected: selected.isEmpty,
              onTap: onClear,
            ),
          ),
          for (final c in ordered.take(fit)) ...[
            const SizedBox(width: gap),
            UiChip(
              icon: iconForEmoji(c.icon),
              label: c.name,
              selected: selected.contains(c.id),
              isToggle: true,
              onTap: () => onToggle(c.id),
            ),
          ],
          if (fit < ordered.length) ...[
            const SizedBox(width: gap),
            UiMore(
              label: 'More categories',
              width: more,
              height: 40,
              radius: 20,
              onTap: (anchor) => showUiPopup<void>(
                context,
                anchor: anchor,
                title: 'Filter by category',
                height: 460,
                footer: Builder(
                  builder: (popup) => UiCta(
                    label: 'Show expenses',
                    onTap: () => Navigator.of(popup).pop(),
                  ),
                ),
                builder: (_) => _CategoryChoices(
                  categories: categories,
                  initial: selected,
                  onToggle: onToggle,
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _CategoryChoices extends StatefulWidget {
  const _CategoryChoices({
    required this.categories,
    required this.initial,
    required this.onToggle,
  });

  final List<CategoryRow> categories;
  final Set<int> initial;
  final ValueChanged<int> onToggle;

  @override
  State<_CategoryChoices> createState() => _CategoryChoicesState();
}

class _CategoryChoicesState extends State<_CategoryChoices> {
  late final Set<int> _selected = {...widget.initial};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final shown = [
      for (final c in widget.categories)
        if (c.name.toLowerCase().contains(_query.trim().toLowerCase())) c,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.categories.length > 9) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: ui.popupFill,
              borderRadius: BorderRadius.circular(17),
            ),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              style: inter(15, 20, color: ui.text),
              decoration: uiInput(context, hint: 'Search categories'),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (shown.isEmpty)
          Text('No categories found', style: inter(14, 20, color: ui.dim)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in shown)
              UiChip(
                icon: iconForEmoji(c.icon),
                iconColor: ui.icon(c.color),
                label: c.name,
                flat: true,
                isToggle: true,
                selected: _selected.contains(c.id),
                onTap: () {
                  setState(() {
                    if (!_selected.remove(c.id)) _selected.add(c.id);
                  });
                  widget.onToggle(c.id);
                },
              ),
          ],
        ),
      ],
    );
  }
}
