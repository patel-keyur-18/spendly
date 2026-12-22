import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/fx.dart';
import '../../core/money/fx_rate_service.dart' show homeCurrencyCode;
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../expenses/all_transactions_screen.dart' show groupExpensesByDay;
import '../expenses/expense_repository.dart';
import '../expenses/receipt_repository.dart';
import '../expenses/widgets/expense_tile.dart';
import '../home/dashboard_providers.dart';
import '../home/widgets/category_tiles.dart' show showAllSlices;
import '../profile/profile_provider.dart';
import '../reports/custom_report_screen.dart' show WeekTrendCard;
import '../reports/report_model.dart';
import '../reports/report_providers.dart';
import '../reports/report_widgets.dart';
import 'archived_trips_screen.dart';
import 'tag_edit_sheet.dart';
import 'tag_look.dart';
import 'tag_repository.dart';

/// Trips: every active trip with its lifetime total and expense count, opening
/// into that trip's own report. Trip totals are purely additive — they don't
/// change any category, budget, or date-range total.
class TagReportScreen extends ConsumerWidget {
  const TagReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tagsAsync = ref.watch(activeTagsProvider);
    final totals = ref.watch(tagTotalsProvider).value ?? const <int, Money>{};
    final archived = (ref.watch(allTagsProvider).value ?? const <TagRow>[])
        .where((t) => t.isArchived)
        .length;
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add a trip',
        onTap: () => showTagEditSheet(context),
      ),
    ];
    final archivedLink = archived == 0
        ? null
        : UiTextButton(
            label: archived == 1
                ? '1 archived trip'
                : '$archived archived trips',
            height: 56,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ArchivedTripsScreen()),
            ),
          );

    return tagsAsync.when(
      loading: () => UiStatePage(
        title: 'Trips',
        actions: actions,
        child: const UiLoading(),
      ),
      error: (e, _) => UiStatePage(
        title: 'Trips',
        actions: actions,
        child: UiError(
          message: "Couldn't load trips.",
          onRetry: () => ref.invalidate(activeTagsProvider),
        ),
      ),
      data: (tags) => tags.isEmpty
          ? UiStatePage(
              title: 'Trips',
              actions: actions,
              child: Column(
                children: [
                  Expanded(
                    child: UiEmpty(
                      icon: Icons.luggage_rounded,
                      message:
                          'No trips yet. Add one to see what a holiday, a '
                          'wedding or a project cost in all.',
                      action: 'Add a trip',
                      onAction: () => showTagEditSheet(context),
                    ),
                  ),
                  ?archivedLink,
                ],
              ),
            )
          : UiPage(
              title: 'Trips',
              actions: actions,
              children: [
                for (final (i, tag) in tags.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Rise(
                      index: i,
                      child: _TripCard(
                        tag: tag,
                        total: totals[tag.id] ?? Money.zero,
                      ),
                    ),
                  ),
                ?archivedLink,
              ],
            ),
    );
  }
}

String _expenses(int n) => n == 1 ? '1 expense' : '$n expenses';

class _TripCard extends ConsumerWidget {
  const _TripCard({required this.tag, required this.total});

  final TagRow tag;
  final Money total;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A pale colour would leave white text unreadable, so deepen those.
    var color = Color(tag.colorValue);
    if (color.computeLuminance() > 0.26) {
      color = Color.lerp(color, Colors.black, 0.32)!;
    }
    final count = ref.watch(tagExpenseCountProvider(tag.id)).value ?? 0;
    final dates = tripDates(tag);
    return Squash(
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => TagDetailScreen(tag: tag))),
      label:
          '${tag.name}${dates == null ? '' : ', $dates'}, ${total.show()}, '
          '${_expenses(count)}',
      sx: 0.97,
      sy: 0.93,
      child: Container(
        constraints: const BoxConstraints(minHeight: 168),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: AngleGradient(
            120,
            colors: [color, Color.lerp(UiPalette.pink, color, 0.7)!],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -10,
              top: -26,
              child: Transform.rotate(
                angle: tag.isTravel ? 0.61 : 0,
                child: Icon(
                  tripIcon(tag),
                  size: 130,
                  color: const Color(0x33FFFFFF),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tag.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: sora(23, 30, color: Colors.white),
                  ),
                  Text(dates ?? '', style: inter(14, 20, color: Colors.white)),
                  const SizedBox(height: 42),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: UiFigure(
                          total.show(),
                          style: sora(28, 36, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        _expenses(count),
                        style: inter(14, 20, color: Colors.white),
                      ),
                    ],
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

/// One trip's report: total, what was spent abroad, where it went, day by day,
/// and every expense — scoped to this trip instead of a date range.
class TagDetailScreen extends ConsumerStatefulWidget {
  const TagDetailScreen({super.key, required this.tag});

  final TagRow tag;

  @override
  ConsumerState<TagDetailScreen> createState() => _TagDetailScreenState();
}

class _TagDetailScreenState extends ConsumerState<TagDetailScreen> {
  /// Expenses listed before "View all".
  static const _preview = 5;
  bool _all = false;

  Future<void> _edit(TagRow tag) async {
    await showTagEditSheet(context, existing: tag);
    if (!mounted) return;
    // Archived or deleted from the form: there's nothing left to show here.
    final now = await ref.read(tagRepositoryProvider).byId(tag.id);
    if (mounted && (now == null || now.isArchived)) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    // Read live, so a rename or a new rate shows without leaving the screen.
    final tag =
        (ref.watch(allTagsProvider).value ?? const <TagRow>[])
            .where((t) => t.id == widget.tag.id)
            .cast<TagRow?>()
            .firstOrNull ??
        widget.tag;
    final async = ref.watch(tagReportProvider(tag.id));
    final edit = UiIconButton(
      icon: Icons.edit_rounded,
      label: 'Edit trip',
      onTap: () => _edit(tag),
    );

    return async.when(
      loading: () => UiStatePage(
        title: tag.name,
        actions: [edit],
        child: const UiLoading(),
      ),
      error: (e, _) => UiStatePage(
        title: tag.name,
        actions: [edit],
        child: UiError(
          message: "Couldn't load this trip.",
          onRetry: () => ref.invalidate(tagReportProvider(tag.id)),
        ),
      ),
      data: (data) => data.txnCount == 0
          ? UiStatePage(
              title: tag.name,
              actions: [edit],
              child: const UiEmpty(
                icon: Icons.receipt_long_rounded,
                message:
                    'No expenses on this trip yet. Pick the trip when you add '
                    'one.',
              ),
            )
          : UiPage(
              title: tag.name,
              actions: [
                UiIconButton(
                  icon: Icons.download_rounded,
                  label: 'Export',
                  onTap: () => _export(tag, data),
                ),
                edit,
              ],
              children: _body(context, tag, data),
            ),
    );
  }

  Future<void> _export(TagRow tag, ReportData data) {
    final df = DateFormat('MMM d, yyyy');
    return showUiSheet<void>(
      context,
      title: 'Export this trip',
      builder: (_) => Consumer(
        builder: (context, ref, _) => ExportRow(
          data: data,
          byId: ref.watch(categoriesByIdProvider),
          title:
              '${tag.name} (${df.format(data.start)} - '
              '${df.format(data.end.subtract(const Duration(days: 1)))})',
          profile: ref.watch(profileProvider).value,
          // No tagById: every row here already belongs to this one trip, so a
          // per-row Trip column would just repeat the same name on every line
          // rather than add information.
          accountById: ref.watch(accountsByIdProvider),
          expenseIdsWithReceipt:
              ref.watch(expenseIdsWithReceiptProvider).value ?? const {},
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, TagRow tag, ReportData data) {
    final byId = ref.watch(categoriesByIdProvider);
    final days = data.end.difference(data.start).inDays;
    final short = data.expenses.length <= _preview;
    return [
      Rise(
        child: _TripHero(tag: tag, data: data),
      ),
      const UiSection('By category'),
      _TripCategories(slices: data.breakdown),
      UiSection(days <= 14 ? 'Day by day' : 'Week by week'),
      days <= 14 ? _DayCard(data: data) : WeekTrendCard(data: data),
      UiSection(
        'Expenses',
        action: short ? null : (_all ? 'Show less' : 'View all'),
        onAction: () => setState(() => _all = !_all),
      ),
      if (!_all)
        UiCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: UiDivided(
            children: [
              for (final e in data.expenses.take(_preview))
                ExpenseTile(
                  key: ValueKey('p${e.id}'),
                  expense: e,
                  category: byId[e.categoryId],
                  style: ExpenseTileStyle.plain,
                  showDay: true,
                ),
            ],
          ),
        )
      else
        for (final (i, entry) in groupExpensesByDay(
          data.expenses,
        ).entries.indexed) ...[
          DayGroupHeader(
            entry.key,
            first: i == 0,
            total: entry.value.fold(Money.zero, (sum, e) => sum + e.amount),
          ),
          for (final e in entry.value)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ExpenseTile(
                key: ValueKey('a${e.id}'),
                expense: e,
                category: byId[e.categoryId],
              ),
            ),
        ],
    ];
  }
}

/// Total, and — for a trip abroad — what was actually spent in the local
/// currency and the rate that produced the total.
///
/// Both figures come from the expenses already loaded for the report. The
/// average rate is `sum(home) / sum(foreign)`, so a rate edited mid-trip shows
/// up honestly as a blend of everything actually used rather than whatever the
/// trip happens to hold right now.
class _TripHero extends StatelessWidget {
  const _TripHero({required this.tag, required this.data});

  final TagRow tag;
  final ReportData data;

  @override
  Widget build(BuildContext context) {
    var fxMinor = 0;
    var homeMinor = 0;
    if (tag.isTravel) {
      for (final e in data.expenses) {
        if (e.fxCurrency != tag.fxCurrency || e.fxAmountMinor == null) continue;
        fxMinor += e.fxAmountMinor!;
        homeMinor += e.amountMinor;
      }
    }
    final avg = fxMinor == 0 ? null : averageRateMicros(homeMinor, fxMinor);
    final white = inter(14, 20, color: Colors.white);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      decoration: BoxDecoration(
        gradient: UiGradients.trip,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tripDates(tag) ??
                dateSpan(
                  data.start,
                  data.end.subtract(const Duration(days: 1)),
                ),
            style: white,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingText(
              data.total.show(),
              style: sora(42, 54, color: Colors.white),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  fxMinor == 0
                      ? _expenses(data.txnCount)
                      : '${_foreign(fxMinor, tag.fxCurrency!)} spent abroad',
                  style: white,
                ),
              ),
              if (fxMinor != 0) Text(_expenses(data.txnCount), style: white),
            ],
          ),
          if (avg != null)
            Text(
              'Average rate 1 ${tag.fxCurrency} = ${_rate(avg)} '
              '$homeCurrencyCode',
              style: inter(13, 18, color: const Color(0xE6FFFFFF)),
            ),
        ],
      ),
    );
  }

  /// To four places: the exact blend runs to six, which reads as noise.
  static String _rate(int micros) => rateToString((micros / 100).round() * 100);

  static String _foreign(int minor, String code) =>
      Money.fromMinor(minor).formatAs(code).replaceFirst(RegExp(r'\.00$'), '');
}

/// Categories as tinted tiles, two to a row; more than six fold into "More".
class _TripCategories extends StatelessWidget {
  const _TripCategories({required this.slices});

  final List<CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final folds = slices.length > 6;
    final shown = folds ? slices.take(5).toList() : slices;
    Widget tile(
      Widget icon,
      Color color,
      String amount,
      String name, {
      void Function(BuildContext)? onTap,
    }) => Builder(
      builder: (anchor) => Squash(
        onTap: onTap == null ? () {} : () => onTap(anchor),
        label: '$name, $amount',
        sy: 0.89,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tint(color),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Row(
            children: [
              icon,
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiFigure(amount, style: sora(17, 20, color: ui.text)),
                    Text(
                      name,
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
      ),
    );

    final tiles = [
      for (final (c, total, _) in shown)
        tile(
          CategoryIcon(c.icon, size: 28, color: ui.icon(c.color)),
          c.color,
          total.show(),
          c.name,
        ),
      if (folds)
        tile(
          const Icon(
            Icons.more_horiz_rounded,
            size: 28,
            color: UiPalette.primary,
          ),
          UiPalette.primary,
          '+${slices.length - shown.length}',
          'More',
          onTap: (anchor) => showAllSlices(context, anchor, slices),
        ),
    ];
    return Column(
      children: [
        for (var r = 0; r < tiles.length; r += 2)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 10),
            child: Row(
              children: [
                Expanded(
                  child: Rise(index: r + 1, child: tiles[r]),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: r + 1 < tiles.length
                      ? Rise(index: r + 2, child: tiles[r + 1])
                      : const SizedBox(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// One bar per day of a short trip.
class _DayCard extends StatefulWidget {
  const _DayCard({required this.data});

  final ReportData data;

  @override
  State<_DayCard> createState() => _DayCardState();
}

class _DayCardState extends State<_DayCard> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final byDay = groupExpensesByDay(widget.data.expenses);
    final first = byDay.keys.reduce((a, b) => a.isBefore(b) ? a : b);
    final last = byDay.keys.reduce((a, b) => a.isAfter(b) ? a : b);
    final days = <DateTime>[];
    for (
      var d = first;
      !d.isAfter(last);
      d = DateTime(d.year, d.month, d.day + 1)
    ) {
      days.add(d);
    }
    // Leaves out what the trip's total leaves out.
    final counted = {for (final (c, _, _) in widget.data.breakdown) c.id};
    Money on(DateTime d) => sumMoney([
      for (final e in byDay[d] ?? const <ExpenseRow>[])
        if (counted.contains(e.categoryId)) e,
    ]);
    final at = (_picked ?? days.length - 1).clamp(0, days.length - 1);
    final df = DateFormat('d MMMM');
    return UiCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  df.format(days[at]),
                  style: inter(13, 18, color: ui.dim),
                ),
              ),
              RollingText(
                on(days[at]).show(),
                fromZero: false,
                style: sora(14, 20, color: ui.text),
              ),
            ],
          ),
          const SizedBox(height: 12),
          UiBars(
            height: 124,
            gap: days.length > 8 ? 6 : 10,
            selected: at,
            onSelect: (i) => setState(() => _picked = i),
            data: [
              for (final d in days)
                UiBarDatum(
                  label: '${d.day}',
                  value: on(d).minor.toDouble(),
                  spoken: '${df.format(d)}, ${on(d).show()}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}
