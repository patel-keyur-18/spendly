import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/expenses/widgets/expense_tile.dart' show dayInline;
import '../../../features/home/dashboard_providers.dart';
import '../../../features/home/widgets/category_tiles.dart' show showAllSlices;
import '../../../features/ledger/ledger_repository.dart' show moneyBackProvider;
import '../../../features/reports/report_model.dart';
import '../../../features/reports/report_providers.dart';
import '../../../features/tags/events_screen.dart' show sumBack;
import '../../../features/tags/tag_look.dart';
import '../macos_state.dart';
import '../widgets/macos_page.dart';
import 'macos_events_screen.dart' show eventLeft;

/// One event: what it came to against its limit, what came back, where it
/// went, and every expense in it.
class MacosEventScreen extends ConsumerStatefulWidget {
  const MacosEventScreen({super.key, required this.tag});

  final TagRow tag;

  @override
  ConsumerState<MacosEventScreen> createState() => _MacosEventScreenState();
}

class _MacosEventScreenState extends ConsumerState<MacosEventScreen> {
  /// Expenses listed before "View all".
  static const _preview = 8;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final tag = widget.tag;
    final report = ref.watch(tagReportProvider(tag.id));
    final data = report.value;
    final back = ref.watch(moneyBackProvider(tag.id)).value ?? const [];
    return ColoredBox(
      color: ui.bg,
      child: Chain(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _head(context, data),
                // The sheet comes up over the colour.
                Transform.translate(
                  offset: const Offset(0, -36),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(28, 24, 28, 0),
                    decoration: BoxDecoration(
                      color: ui.bg,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(34),
                      ),
                    ),
                    child: _middle(
                      report.hasError
                          ? UiError(
                              message: "Couldn't load this event.",
                              onRetry: () =>
                                  ref.invalidate(tagReportProvider(tag.id)),
                            )
                          : data == null
                          ? const SizedBox(height: 240, child: UiLoading())
                          : _body(context, data, back),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _middle(Widget child) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1480),
      child: child,
    ),
  );

  Widget _head(BuildContext context, ReportData? data) {
    final tag = widget.tag;
    final color = eventColor(tag.colorValue);
    final white = inter(14, 20, color: Colors.white);
    final total = data?.total ?? Money.zero;
    final limit = tag.limitMinor == null
        ? null
        : Money.fromMinor(tag.limitMinor!);
    final dates =
        tripDates(tag) ??
        (data == null || data.txnCount == 0
            ? null
            : dateSpan(data.start, data.end.subtract(const Duration(days: 1))));
    final abroad = data == null ? null : spentAbroad(tag, data.expenses);
    return DecoratedBox(
      decoration: BoxDecoration(gradient: eventGradient(color, angle: 130)),
      child: ClipRect(
        child: Stack(
          children: [
            Positioned(
              right: 30,
              top: -20,
              child: Transform.rotate(
                angle: -0.21,
                child: Icon(
                  tripIcon(tag),
                  size: 330,
                  color: const Color(0x21FFFFFF),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 62),
              child: _middle(
                Column(
                  children: [
                    MacHeader(
                      title: tag.name,
                      color: Colors.white,
                      leading: UiIconButton(
                        icon: Icons.arrow_back_rounded,
                        label: 'All events',
                        background: glassOnColor,
                        color: Colors.white,
                        onTap: () =>
                            ref.read(openEventProvider.notifier).set(null),
                      ),
                    ),
                    Rise(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dates == null
                                      ? 'Spent'
                                      : dates.startsWith('Since') ||
                                            dates.startsWith('From')
                                      ? 'Spent ${dates[0].toLowerCase()}'
                                            '${dates.substring(1)}'
                                      : 'Spent, $dates',
                                  style: white,
                                ),
                                MacFigure(
                                  total.show(),
                                  52,
                                  color: Colors.white,
                                ),
                                if (abroad != null)
                                  Text(
                                    '${abroad.amount} abroad, average rate '
                                    '${abroad.rate}',
                                    style: white,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 40),
                          Expanded(
                            child: limit == null
                                ? const SizedBox()
                                : Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Column(
                                      children: [
                                        UiBar(
                                          value: total.ratioOf(limit),
                                          color: Colors.white,
                                          height: 13,
                                          background: const Color(0x42FFFFFF),
                                        ),
                                        const SizedBox(height: 9),
                                        Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '${(total.ratioOf(limit) * 100).round()}% '
                                                'of your ${limit.show()} limit',
                                                style: white,
                                              ),
                                            ),
                                            Text(
                                              eventLeft(tag, total)!,
                                              style: inter(
                                                14,
                                                20,
                                                weight: FontWeight.w600,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    ReportData data,
    List<LedgerEntryRow> back,
  ) {
    if (data.txnCount == 0 && back.isEmpty) {
      return const MacEmpty(
        icon: Icons.receipt_long_rounded,
        message: 'No expenses in this event yet.',
        height: 320,
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 11,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (back.isNotEmpty) ...[
                Rise(
                  index: 1,
                  child: _MoneyBack(back: back, total: data.total),
                ),
                const SizedBox(height: macGap),
              ],
              const MacHeading('Where it went'),
              _Categories(slices: data.breakdown),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 10,
          child: Rise(index: 3, child: _expenses(context, data)),
        ),
      ],
    );
  }

  Widget _expenses(BuildContext context, ReportData data) {
    final byId = ref.watch(categoriesByIdProvider);
    final folds = data.expenses.length > _preview;
    final shown = _all ? data.expenses : data.expenses.take(_preview);
    return UiCard(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MacHeading(
            'Expenses',
            trailing: !folds
                ? null
                : MacLink(
                    _all ? 'Show fewer' : 'View all',
                    onTap: () => setState(() => _all = !_all),
                  ),
          ),
          UiDivided(
            children: [
              for (final e in shown)
                () {
                  final c = byId[e.categoryId];
                  return MacRow(
                    minHeight: 60,
                    amountSize: 15,
                    leading: UiIconBox.category(
                      c?.icon ?? '💸',
                      c?.color ?? context.ui.dim,
                      size: 42,
                    ),
                    title: e.note?.isNotEmpty == true
                        ? e.note!
                        : c?.name ?? 'Expense',
                    subtitle: '${c?.name ?? 'Expense'}, ${dayInline(e.date)}',
                    amount: e.amount.show(),
                    detail: e.isForeign
                        ? e.fxAmount!
                              .formatAs(e.fxCurrency!)
                              .replaceFirst(RegExp(r'\.00$'), '')
                        : null,
                  );
                }(),
            ],
          ),
        ],
      ),
    );
  }
}

/// Money that came back, and what the event really cost after it.
class _MoneyBack extends StatelessWidget {
  const _MoneyBack({required this.back, required this.total});

  final List<LedgerEntryRow> back;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: UiDivided(
        children: [
          for (final e in back)
            MacRow(
              minHeight: 64,
              amountSize: 15,
              leading: const UiIconBox(
                Icons.verified_user_rounded,
                UiPalette.greenFill,
                size: 42,
                solid: true,
              ),
              title: e.sourceLabel ?? 'Money back',
              subtitle: 'On ${DateFormat('d MMMM').format(e.date)}',
              amount: '+${e.amount.show()}',
              amountColor: ui.green,
            ),
          SizedBox(
            height: 54,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'It cost you',
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: ui.text,
                    ),
                  ),
                ),
                MacFigure((total - sumBack(back)).show(), 22),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Categories extends StatelessWidget {
  const _Categories({required this.slices});

  final List<CategorySlice> slices;

  static const _most = 6;

  @override
  Widget build(BuildContext context) {
    final folds = slices.length > _most;
    final shown = folds ? slices.take(_most - 1) : slices;
    Widget tile(Color color, Widget box, String amount, String name) =>
        MergeSemantics(
          child: Container(
            width: double.infinity,
            height: double.infinity,
            padding: const EdgeInsets.all(14),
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
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(13, 20, color: context.ui.text),
                ),
              ],
            ),
          ),
        );
    return MacGrid(
      across: 3,
      height: 132,
      gap: 10,
      children: [
        for (final (i, (c, total, _)) in shown.indexed)
          Rise(
            key: ValueKey(c.id),
            index: i + 2,
            child: tile(
              c.color,
              UiIconBox.category(
                c.icon,
                c.color,
                size: 38,
                radius: 13,
                solid: true,
              ),
              total.show(),
              c.name,
            ),
          ),
        if (folds)
          Rise(
            key: const ValueKey('more'),
            index: _most + 1,
            child: Builder(
              builder: (anchor) => Squash(
                onTap: () => showAllSlices(context, anchor, slices),
                label: 'More categories',
                focusRadius: 24,
                child: tile(
                  UiPalette.primary,
                  const UiIconBox(
                    Icons.more_horiz_rounded,
                    UiPalette.primary,
                    size: 38,
                    radius: 13,
                    solid: true,
                  ),
                  '+${slices.length - shown.length}',
                  'More',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
