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
import '../ledger/income_screen.dart' show showIncomeEditSheet;
import '../ledger/ledger_repository.dart';
import 'archived_events_screen.dart';
import 'event_edit_screen.dart';
import 'money_back_sheet.dart';
import 'tag_look.dart';
import 'tag_repository.dart';

/// Events: trips, a hospital stay, a wedding, anything with its own set of
/// expenses. What is going on now is on top, in full; finished ones are a grid
/// below. Totals are purely additive — they don't change any category, budget,
/// or date-range total.
class TagReportScreen extends ConsumerWidget {
  const TagReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Events';
    final tagsAsync = ref.watch(activeTagsProvider);
    final totals = ref.watch(tagTotalsProvider).value ?? const <int, Money>{};
    final spans = ref.watch(tagSpanProvider).value ?? const {};
    final archived = (ref.watch(allTagsProvider).value ?? const <TagRow>[])
        .where((t) => t.isArchived)
        .length;
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add an event',
        onTap: () => showTagEditSheet(context),
      ),
    ];
    final archivedLink = archived == 0
        ? null
        : UiTextButton(
            label: archived == 1
                ? '1 archived event'
                : '$archived archived events',
            height: 56,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ArchivedEventsScreen()),
            ),
          );

    return tagsAsync.when(
      loading: () =>
          UiStatePage(title: title, actions: actions, child: const UiLoading()),
      error: (e, _) => UiStatePage(
        title: title,
        actions: actions,
        child: UiError(
          message: "Couldn't load events.",
          onRetry: () => ref.invalidate(activeTagsProvider),
        ),
      ),
      data: (tags) {
        if (tags.isEmpty) {
          return UiStatePage(
            title: title,
            actions: actions,
            child: Column(
              children: [
                Expanded(
                  child: UiEmpty(
                    icon: Icons.local_activity_rounded,
                    message:
                        'No events yet. Add one to see what a trip, a '
                        'hospital stay or a wedding cost in all.',
                    action: 'Add an event',
                    onAction: () => showTagEditSheet(context),
                  ),
                ),
                ?archivedLink,
              ],
            ),
          );
        }
        final now = DateTime.now();
        // Newest first within each part.
        DateTime when(TagRow t) =>
            t.tripStartDate ?? spans[t.id]?.$2 ?? t.createdAt;
        final sorted = [...tags]..sort((a, b) => when(b).compareTo(when(a)));
        final on = [
          for (final t in sorted)
            if (eventIsOn(t, now, lastExpense: spans[t.id]?.$2)) t,
        ];
        final over = [
          for (final t in sorted)
            if (!on.contains(t)) t,
        ];
        String? dates(TagRow t) {
          final span = spans[t.id];
          return tripDates(t) ??
              (span == null ? null : dateSpan(span.$1, span.$2));
        }

        return UiPage(
          title: title,
          actions: actions,
          children: [
            for (final (i, t) in on.indexed)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
                child: Rise(
                  index: i,
                  child: _OngoingCard(
                    tag: t,
                    total: totals[t.id] ?? Money.zero,
                    dates: dates(t),
                  ),
                ),
              ),
            if (over.isNotEmpty && on.isNotEmpty) const UiSection('Finished'),
            for (var r = 0; r < over.length; r += 2)
              Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : 12),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final k in [r, r + 1]) ...[
                        if (k > r) const SizedBox(width: 12),
                        Expanded(
                          child: k < over.length
                              ? Rise(
                                  index: on.length + k,
                                  child: _FinishedCard(
                                    tag: over[k],
                                    total: totals[over[k].id] ?? Money.zero,
                                    dates: dates(over[k]),
                                  ),
                                )
                              : const SizedBox(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ?archivedLink,
          ],
        );
      },
    );
  }
}

String _expenses(int n) => n == 1 ? '1 expense' : '$n expenses';

/// Opens an event out of its tile.
void _open(BuildContext card, TagRow tag, {double radius = 34}) =>
    pushGrowing<void>(
      card,
      page: (_) => TagDetailScreen(tag: tag),
      gradient: eventGradient(eventColor(tag.colorValue)),
      radius: radius,
    );

/// An event going on now: its running total, and how much of its limit that
/// is when it has one.
class _OngoingCard extends ConsumerWidget {
  const _OngoingCard({
    required this.tag,
    required this.total,
    required this.dates,
  });

  final TagRow tag;
  final Money total;
  final String? dates;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = eventColor(tag.colorValue);
    final count = ref.watch(tagExpenseCountProvider(tag.id)).value ?? 0;
    final limit = tag.limitMinor;
    final left = limit == null ? null : Money.fromMinor(limit) - total;
    final leftText = left == null
        ? null
        : left.minor < 0
        ? '${left.abs().show()} over'
        : '${left.show()} left';
    final white = inter(14, 20, color: Colors.white);
    return Builder(
      builder: (card) => Squash(
        onTap: () => _open(card, tag),
        label: [
          tag.name,
          ?dates,
          total.show(),
          ?leftText,
          _expenses(count),
        ].join(', '),
        sx: 0.97,
        sy: 0.94,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(34),
            gradient: eventGradient(color),
          ),
          child: Stack(
            children: [
              Positioned(
                right: -26,
                bottom: -30,
                child: Transform.rotate(
                  angle: -0.21,
                  child: Icon(
                    tripIcon(tag),
                    size: 180,
                    color: const Color(0x29FFFFFF),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(19),
                          ),
                          child: Icon(tripIcon(tag), size: 28, color: color),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x33FFFFFF),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            _expenses(count),
                            style: inter(
                              13,
                              20,
                              weight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      tag.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: sora(
                        18,
                        24,
                        weight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: RollingText(
                        total.show(),
                        fromZero: false,
                        style: sora(34, 44, color: Colors.white),
                      ),
                    ),
                    if (limit != null) ...[
                      const SizedBox(height: 8),
                      UiBar(
                        value: total.ratioOf(Money.fromMinor(limit)),
                        color: Colors.white,
                        height: 9,
                        background: const Color(0x40FFFFFF),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: Text(dates ?? '', style: white)),
                        if (leftText != null) Text(leftText, style: white),
                      ],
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

class _FinishedCard extends StatelessWidget {
  const _FinishedCard({
    required this.tag,
    required this.total,
    required this.dates,
  });

  final TagRow tag;
  final Money total;
  final String? dates;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = Color(tag.colorValue);
    return Builder(
      builder: (card) => Squash(
        onTap: () => _open(card, tag, radius: 30),
        label: [tag.name, ?dates, total.show()].join(', '),
        sx: 0.95,
        sy: 0.91,
        child: Container(
          constraints: const BoxConstraints(minHeight: 158),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tint(color, 15),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              UiIconBox(
                tripIcon(tag),
                color,
                size: 46,
                radius: 16,
                solid: true,
              ),
              const SizedBox(height: 10),
              Text(
                tag.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
              ),
              UiFigure(total.show(), style: sora(21, 30, color: ui.text)),
              Text(
                dates ?? 'No expenses',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(13, 20, color: ui.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One event: what it came to against its limit, what came back, where it
/// went, day by day, and every expense.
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
    final data = async.value;
    final color = eventColor(tag.colorValue);
    final back = ref.watch(moneyBackProvider(tag.id)).value ?? const [];

    return UiLightStatusBar(
      child: Scaffold(
        body: ListView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.only(
            bottom: 24 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            Stack(
              children: [
                Positioned.fill(
                  bottom: 40,
                  child: ClipRect(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: AngleGradient(
                          150,
                          colors: [
                            Color.lerp(color, Colors.black, 0.18)!,
                            color,
                            UiPalette.primary,
                          ],
                          stops: const [0, 0.6, 1.3],
                        ),
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -40,
                            top: 40 + MediaQuery.paddingOf(context).top,
                            child: Transform.rotate(
                              angle: -0.21,
                              child: Icon(
                                tripIcon(tag),
                                size: 230,
                                color: const Color(0x1FFFFFFF),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Column(
                  children: [
                    _header(context, tag, data),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(
                        uiGutter,
                        18,
                        uiGutter,
                        0,
                      ),
                      decoration: BoxDecoration(
                        color: context.ui.bg,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(34),
                        ),
                      ),
                      child: Column(
                        children: [
                          if (async.hasError)
                            UiError(
                              message: "Couldn't load this event.",
                              onRetry: () =>
                                  ref.invalidate(tagReportProvider(tag.id)),
                            )
                          else if (data == null)
                            const SizedBox(height: 240, child: UiLoading())
                          else ...[
                            if (data.txnCount > 0 || back.isNotEmpty)
                              Rise(
                                child: _MoneyBack(
                                  tag: tag,
                                  back: back,
                                  total: data.total,
                                ),
                              ),
                            if (data.txnCount == 0)
                              const UiEmpty(
                                icon: Icons.receipt_long_rounded,
                                message:
                                    'No expenses here yet. Pick this event '
                                    'when you add one.',
                              )
                            else
                              ..._body(context, tag, data),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, TagRow tag, ReportData? data) {
    final white = inter(14, 20, color: Colors.white);
    final total = data?.total ?? Money.zero;
    final limit = tag.limitMinor == null
        ? null
        : Money.fromMinor(tag.limitMinor!);
    final left = limit == null ? null : limit - total;
    final dates =
        tripDates(tag) ??
        (data == null || data.txnCount == 0
            ? null
            : dateSpan(data.start, data.end.subtract(const Duration(days: 1))));
    return Padding(
      padding: EdgeInsets.fromLTRB(
        uiGutter,
        MediaQuery.paddingOf(context).top,
        uiGutter,
        20,
      ),
      child: Column(
        children: [
          UiTopBar(
            title: tag.name,
            onColor: true,
            actions: [
              if (data != null && data.txnCount > 0)
                UiIconButton(
                  icon: Icons.download_rounded,
                  label: 'Export',
                  background: glassOnColor,
                  color: Colors.white,
                  onTap: () => _export(tag, data),
                ),
              UiIconButton(
                icon: Icons.edit_rounded,
                label: 'Edit event',
                background: glassOnColor,
                color: Colors.white,
                onTap: () => _edit(tag),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            dates == null
                ? 'Spent'
                : dates.startsWith('Since') || dates.startsWith('From')
                ? 'Spent ${dates[0].toLowerCase()}${dates.substring(1)}'
                : 'Spent, $dates',
            textAlign: TextAlign.center,
            style: white,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: RollingText(
              total.show(),
              style: sora(44, 58, color: Colors.white),
            ),
          ),
          if (data != null) ..._abroad(tag, data, white),
          if (limit != null) ...[
            const SizedBox(height: 16),
            UiBar(
              value: total.ratioOf(limit),
              color: Colors.white,
              height: 12,
              background: const Color(0x38FFFFFF),
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${(total.ratioOf(limit) * 100).round()}% of your limit',
                    style: white,
                  ),
                ),
                Text(
                  left!.minor < 0
                      ? '${left.abs().show()} over'
                      : '${left.show()} left',
                  style: white,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  /// What was actually paid in the local currency, and the average rate that
  /// came to. Both come from the expenses themselves — `sum(home) /
  /// sum(foreign)` — so a rate edited half way shows up honestly as a blend.
  List<Widget> _abroad(TagRow tag, ReportData data, TextStyle white) {
    if (!tag.isTravel) return const [];
    var fxMinor = 0, homeMinor = 0;
    for (final e in data.expenses) {
      if (e.fxCurrency != tag.fxCurrency || e.fxAmountMinor == null) continue;
      fxMinor += e.fxAmountMinor!;
      homeMinor += e.amountMinor;
    }
    if (fxMinor == 0) return const [];
    final foreign = Money.fromMinor(
      fxMinor,
    ).formatAs(tag.fxCurrency!).replaceFirst(RegExp(r'\.00$'), '');
    // To four places: the exact blend runs to six, which reads as noise.
    final rate = rateToString(
      (averageRateMicros(homeMinor, fxMinor)! / 100).round() * 100,
    );
    return [
      Text('$foreign spent abroad', style: white),
      Text(
        'Average rate 1 ${tag.fxCurrency} = $rate $homeCurrencyCode',
        style: inter(13, 18, color: const Color(0xE6FFFFFF)),
      ),
    ];
  }

  Future<void> _export(TagRow tag, ReportData data) {
    final df = DateFormat('MMM d, yyyy');
    return showUiSheet<void>(
      context,
      title: 'Export this event',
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
      const UiSection('Where it went'),
      _EventCategories(slices: data.breakdown),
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

/// Money that came back (an insurance claim, a refund, someone's share) and
/// what the event really cost after it.
class _MoneyBack extends StatelessWidget {
  const _MoneyBack({
    required this.tag,
    required this.back,
    required this.total,
  });

  final TagRow tag;
  final List<LedgerEntryRow> back;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final df = DateFormat('d MMMM');
    final got = sumBack(back);
    void add() => showMoneyBackSheet(context, tag);
    if (back.isEmpty) {
      return UiCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
        onTap: add,
        label: 'Money came back? Insurance, a refund, a friend’s share',
        child: UiRow(
          leading: const UiIconBox(
            Icons.replay_rounded,
            UiPalette.greenFill,
            radius: 15,
          ),
          title: 'Money came back?',
          subtitle: 'Insurance, a refund, a friend’s share',
          trailing: Icon(Icons.add_rounded, color: ui.dim),
        ),
      );
    }
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: UiDivided(
        children: [
          for (final e in back)
            Squash(
              sx: 0.98,
              sy: 0.95,
              onTap: () => showIncomeEditSheet(context, existing: e),
              child: UiRow(
                leading: const UiIconBox(
                  Icons.shield_rounded,
                  UiPalette.greenFill,
                  size: 46,
                  radius: 16,
                  solid: true,
                ),
                title: e.sourceLabel ?? 'Money back',
                subtitle: 'On ${df.format(e.date)}',
                amount: '+${e.amount.show()}',
                amountColor: ui.green,
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Text(
                  'It cost you',
                  style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
                ),
              ),
              Flexible(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: RollingText(
                      (total - got).show(),
                      style: sora(20, 28, color: ui.text),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              UiIconButton(
                icon: Icons.add_rounded,
                label: 'Add money that came back',
                background: ui.fill,
                iconSize: 20,
                onTap: add,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Money sumBack(Iterable<LedgerEntryRow> back) =>
    back.fold(Money.zero, (s, e) => s + e.amount);

/// Categories as tinted tiles, two to a row; more than six fold into "More".
class _EventCategories extends StatelessWidget {
  const _EventCategories({required this.slices});

  final List<CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final folds = slices.length > 6;
    final shown = folds ? slices.take(5).toList() : slices;
    Widget tile(
      Widget box,
      Color color,
      String amount,
      String name, {
      void Function(BuildContext)? onTap,
    }) => Builder(
      builder: (anchor) => Squash(
        onTap: onTap == null ? () {} : () => onTap(anchor),
        label: '$name, $amount',
        sx: 0.95,
        sy: 0.91,
        child: Container(
          constraints: const BoxConstraints(minHeight: 130),
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tint(color, 15),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              box,
              const SizedBox(height: 12),
              UiFigure(amount, style: sora(19, 28, color: ui.text)),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(14, 20, color: ui.text),
              ),
            ],
          ),
        ),
      ),
    );

    final tiles = [
      for (final (c, total, _) in shown)
        tile(
          UiIconBox.category(
            c.icon,
            c.color,
            size: 42,
            radius: 15,
            solid: true,
          ),
          c.color,
          total.show(),
          c.name,
        ),
      if (folds)
        tile(
          const UiIconBox(
            Icons.more_horiz_rounded,
            UiPalette.primary,
            size: 42,
            radius: 15,
            solid: true,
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
            padding: EdgeInsets.only(top: r == 0 ? 0 : 12),
            child: Row(
              children: [
                Expanded(
                  child: Rise(index: r + 1, child: tiles[r]),
                ),
                const SizedBox(width: 12),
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

/// One bar per day of a short event.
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
    // Leaves out what the event's total leaves out.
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
