import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart' show monthKeyFor;
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../budgets/budget_repository.dart';
import '../expenses/expense_repository.dart' show monthBounds;
import '../home/dashboard_providers.dart' show CategorySlice;
import '../ledger/cashflow_math.dart';
import '../ledger/ledger_repository.dart';
import '../profile/profile_provider.dart';
import '../reports/report_model.dart';
import '../reports/report_providers.dart';
import 'recap_summary.dart';

/// Monthly recap: a finished month told in up to three full-screen slides.
/// Auto-shown once on the first app open of a new month
/// (`recap_providers.dart`), and reachable any time from Profile. [month] is
/// the already-past month being recapped.
class MonthlyRecapScreen extends ConsumerStatefulWidget {
  const MonthlyRecapScreen({super.key, required this.month});

  final DateTime month;

  @override
  ConsumerState<MonthlyRecapScreen> createState() => _MonthlyRecapScreenState();
}

/// One slide: a line leading in, the big thing, a sentence, and a drawing.
class _Slide {
  const _Slide({
    required this.color,
    required this.lead,
    required this.big,
    required this.rest,
    this.isWord = false,
    this.art,
  });

  final Color color;
  final String lead;
  final String big;
  final bool isWord;
  final String rest;
  final Widget? art;
}

class _MonthlyRecapScreenState extends ConsumerState<MonthlyRecapScreen> {
  int _at = 0;

  void _close() => Navigator.of(context).maybePop();

  @override
  Widget build(BuildContext context) {
    final bounds = monthBounds(widget.month);
    final async = ref.watch(reportProvider(bounds));
    final report = async.value;
    if (report == null) {
      return UiStatePage(
        title: 'Monthly recap',
        child: async.hasError
            ? UiError(
                message: 'Could not load your recap.',
                onRetry: () => ref.invalidate(reportProvider(bounds)),
              )
            : const UiLoading(),
      );
    }
    final slides = _slides(report, bounds);
    final at = _at.clamp(0, slides.length - 1);
    void go(int by) {
      final to = at + by;
      if (to < 0 || to >= slides.length) return _close();
      setState(() => _at = to);
    }

    return UiLightStatusBar(
      child: AnimatedContainer(
        duration: context.calm
            ? Duration.zero
            : const Duration(milliseconds: 450),
        curve: Curves.easeOut,
        color: slides[at].color,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -200 && at < slides.length - 1) go(1);
              if (v > 200 && at > 0) go(-1);
            },
            child: SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  _Progress(count: slides.length, at: at),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(0, 9, 14, 0),
                      child: UiIconButton(
                        icon: Icons.close_rounded,
                        label: 'Close',
                        size: 46,
                        background: glassOnColor,
                        color: Colors.white,
                        onTap: _close,
                      ),
                    ),
                  ),
                  Expanded(
                    child: _SlideView(key: ValueKey(at), slide: slides[at]),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                    child: Row(
                      children: [
                        Squash(
                          onTap: () => go(-1),
                          label: 'Back',
                          child: Container(
                            width: 64,
                            height: 58,
                            decoration: BoxDecoration(
                              color: glassOnColor,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Icon(
                              Icons.arrow_back_rounded,
                              size: 24,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: UiButton(
                            label: at == slides.length - 1 ? 'Done' : 'Next',
                            display: true,
                            height: 58,
                            radius: 20,
                            background: Colors.white,
                            color: UiPalette.navPlum,
                            onTap: () => go(1),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<_Slide> _slides(ReportData report, (DateTime, DateTime) bounds) {
    // Raw overall budget, not netted against ignored categories' per-category
    // budgets: the recap counts every rupee spent (`grandTotal`), so it must
    // compare against the full budget the user actually set.
    final budget = ref
        .watch(overallBudgetForMonthProvider(monthKeyFor(widget.month)))
        .value;
    final income =
        ref.watch(incomeTotalByRangeProvider(bounds)).value ?? Money.zero;
    final first = (ref.watch(profileProvider).value?.name ?? '')
        .trim()
        .split(RegExp(r'\s+'))
        .first;
    final month = DateFormat('MMMM').format(widget.month);

    // Every rupee actually spent this month counts, including categories left
    // out of totals — that setting only trims the Reports screen, it doesn't
    // mean the money wasn't spent, so it must not inflate savings or hide a
    // category here.
    final total = report.grandTotal;
    final summary = computeRecapSummary(total: total, budget: budget);
    final count = report.expenses.length;
    final across =
        'spent across ${count == 1 ? '1 expense' : '$count expenses'}';
    if (count == 0) {
      return [
        _Slide(
          color: UiPalette.primaryDeep,
          lead: '$month, wrapped',
          big: total.show(),
          rest: 'No expenses recorded this month.',
        ),
      ];
    }

    final over = summary.hasBudget && !summary.isPositive;
    final saved = summary.savings;
    final slides = [
      _Slide(
        // Calm amber rather than red: informative, not alarming.
        color: over ? const Color(0xFFB45309) : UiPalette.primaryDeep,
        lead: '$month, wrapped',
        big: total.show(),
        rest: !summary.hasBudget
            ? '$across. No monthly budget was set.'
            : over
            ? '$across, ${saved!.abs().show()} over your budget'
            : saved!.minor == 0
            ? '$across, exactly your budget'
            : '$across, ${saved.show()} under your budget',
        art: summary.hasBudget
            ? Padding(
                padding: const EdgeInsets.only(top: 26),
                child: UiBar(
                  value: (summary.percentUsed! / 100).clamp(0.0, 1.0),
                  color: Colors.white,
                  height: 16,
                  background: const Color(0x3DFFFFFF),
                ),
              )
            : null,
      ),
    ];

    final top = report.grandBreakdown;
    if (top.isNotEmpty) {
      final (category, amount, share) = top.first;
      slides.add(
        _Slide(
          color: UiPalette.navPlum,
          lead: 'Most of it went to',
          big: category.name,
          isWord: true,
          rest:
              '${amount.show()} in all, ${(share * 100).round()}% of the month',
          art: top.length < 2 ? null : _TopBars(slices: top.take(5).toList()),
        ),
      );
    }

    // Only once income has actually been logged for this month; most people
    // never touch Income, and it stays silent for them.
    if (income.minor > 0) {
      final flow = computeCashflow(income: income, expense: total);
      final kept = flow.savingsRatePercent!;
      final good = flow.net.minor >= 0;
      slides.add(
        _Slide(
          color: good ? const Color(0xFF0F766E) : const Color(0xFFB45309),
          lead: good ? 'And you kept' : 'You went past your income by',
          big: flow.net.abs().show(),
          rest: good
              ? '$kept% of what you earned.'
                    '${kept < 10
                        ? ''
                        : first.isEmpty
                        ? ' Nice one.'
                        : ' Nice one, $first.'}'
              : '${income.show()} came in and ${total.show()} went out.',
          art: good
              ? Padding(
                  padding: const EdgeInsets.only(top: 30),
                  child: UiRing(
                    size: 170,
                    stroke: 24,
                    gap: 0,
                    total: 100,
                    track: const Color(0x38FFFFFF),
                    slices: [
                      if (kept > 0) (kept.clamp(0, 100) / 1, Colors.white),
                    ],
                    child: Text(
                      '$kept%',
                      style: sora(34, 44, color: Colors.white),
                    ),
                  ),
                )
              : null,
        ),
      );
    }
    return slides;
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.count, required this.at});

  final int count;
  final int at;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Slide ${at + 1} of $count',
    liveRegion: true,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: Container(
                  height: 5,
                  alignment: Alignment.centerLeft,
                  color: const Color(0x4DFFFFFF),
                  child: AnimatedFractionallySizedBox(
                    duration: context.calm
                        ? Duration.zero
                        : const Duration(milliseconds: 500),
                    curve: Curves.easeOut,
                    widthFactor: i <= at ? 1 : 0,
                    heightFactor: 1,
                    child: const ColoredBox(color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    ),
  );
}

class _SlideView extends StatelessWidget {
  const _SlideView({super.key, required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: box.maxHeight,
          minWidth: box.maxWidth,
        ),
        child: Padding(
          // The extra at the top centres it on the screen, not just on the
          // space between the buttons.
          padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Rise(
                child: Text(
                  slide.lead,
                  style: sora(
                    24,
                    32,
                    weight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
              Rise(
                index: 2,
                child: Transform.translate(
                  offset: const Offset(-3, 0),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: slide.isWord
                        ? Text(
                            slide.big,
                            style: sora(
                              60,
                              74,
                              color: Colors.white,
                              tracking: -0.04,
                            ),
                          )
                        : RollingText(
                            slide.big,
                            style: sora(
                              66,
                              80,
                              color: Colors.white,
                              tracking: -0.04,
                            ),
                          ),
                  ),
                ),
              ),
              Rise(
                index: 3,
                child: Text(
                  slide.rest,
                  style: inter(17, 26, color: Colors.white),
                ),
              ),
              ?slide.art,
            ],
          ),
        ),
      ),
    ),
  );
}

/// The month's biggest categories side by side, the winner in pink.
class _TopBars extends StatelessWidget {
  const _TopBars({required this.slices});

  final List<CategorySlice> slices;

  @override
  Widget build(BuildContext context) {
    final most = slices.first.$3;
    return Padding(
      padding: const EdgeInsets.only(top: 30),
      child: SizedBox(
        height: 210,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final (i, (category, amount, share)) in slices.indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  label: '${category.name}, ${amount.show()}',
                  child: FractionallySizedBox(
                    // Never shorter than its icon needs.
                    heightFactor: most <= 0
                        ? 0.25
                        : (share / most * 0.94).clamp(0.25, 0.94),
                    alignment: Alignment.bottomCenter,
                    child: Grow(
                      axis: Axis.vertical,
                      alignment: Alignment.bottomCenter,
                      index: i,
                      child: Container(
                        alignment: Alignment.bottomCenter,
                        padding: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: i == 0
                              ? UiPalette.pink
                              : const Color(0x33FFFFFF),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: CategoryIcon(
                          category.icon,
                          size: 24,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
