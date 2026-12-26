import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../expenses/recurring_screen.dart';
import 'insight_math.dart';
import 'insights_provider.dart';

/// Insights (Phase 7): what repeats, and each category against its own
/// three-month average. Pure derived math over existing spend history; a
/// fresh install just sees the empty state.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const title = 'Insights';
    final async = ref.watch(categoryTrendsProvider);
    final trends = async.value;
    if (trends == null) {
      return UiStatePage(
        title: title,
        white: true,
        child: async.hasError
            ? UiError(
                message: "Couldn't load insights.",
                onRetry: () => ref.invalidate(categoryTrendsProvider),
              )
            : const UiLoading(),
      );
    }

    final subs = ref.watch(subscriptionsTotalProvider).value;
    final repeats = subs != null && subs.minor > 0;
    if (trends.isEmpty && !repeats) {
      return const UiStatePage(
        title: title,
        white: true,
        child: UiEmpty(
          icon: Icons.insights_rounded,
          color: Color(0xFFA855F7),
          message:
              'Nothing to compare yet. After a month or two of expenses, this '
              'shows where you spend more or less than usual.',
        ),
      );
    }

    final ui = context.ui;
    final widest = trends.fold(
      100,
      (m, t) => t.percentChange!.abs() > m ? t.percentChange!.abs() : m,
    );
    return UiPage(
      title: title,
      white: true,
      children: [
        if (repeats)
          Rise(
            child: Builder(
              builder: (card) => Squash(
                onTap: () => pushGrowing<void>(
                  card,
                  page: (_) => const RecurringScreen(),
                  color: tint(UiPalette.primary, 13),
                ),
                label: 'Repeats every month, ${_whole(subs).show()}',
                sx: 0.97,
                sy: 0.93,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: tint(UiPalette.primary, 13),
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Repeats every month',
                              style: inter(13, 20, color: ui.text),
                            ),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: RollingText(
                                _whole(subs).show(),
                                style: sora(24, 34, color: ui.text),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const UiIconBox(
                        Icons.repeat_rounded,
                        UiPalette.primary,
                        size: 48,
                        radius: 17,
                        solid: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        if (trends.isNotEmpty) ...[
          UiSection(
            'Against your usual',
            top: repeats ? 18 : 0,
            inset: 0,
            bottom: 0,
          ),
          Text(
            'The middle line is your three-month average',
            style: inter(13, 18, color: ui.dim),
          ),
          const SizedBox(height: 14),
          Stack(
            children: [
              Positioned.fill(
                child: Center(child: Container(width: 2, color: ui.line)),
              ),
              Column(
                children: [
                  for (final (i, t) in trends.indexed)
                    Rise(
                      index: i,
                      child: _TrendRow(trend: t, widest: widest),
                    ),
                ],
              ),
            ],
          ),
        ],
      ],
    );
  }

  /// Weekly and daily payments only average out to a month; the paise of an
  /// average would be made up.
  static Money _whole(Money m) =>
      Money.fromMinor((m.minor / 100).round() * 100);
}

/// One category's bar, right of the line when it's more than usual and left
/// when it's less. Tap to swap the percentage for the two amounts.
class _TrendRow extends StatefulWidget {
  const _TrendRow({required this.trend, required this.widest});

  final CategoryTrend trend;

  /// The percentage that fills half the width.
  final int widest;

  @override
  State<_TrendRow> createState() => _TrendRowState();
}

class _TrendRowState extends State<_TrendRow> {
  bool _amounts = false;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final t = widget.trend;
    final pct = t.percentChange!;
    final same = pct.abs() < 2;
    final more = pct > 0;
    final change = same ? 'Same' : '${pct.abs()}% ${more ? 'more' : 'less'}';
    final average = Money.fromMinor(t.priorAverage.minor ~/ 100 * 100);
    final color = same
        ? ui.dim
        : more
        ? ui.red
        : ui.green;
    return Squash(
      onTap: () => setState(() => _amounts = !_amounts),
      label:
          '${t.categoryName}, $change. ${t.current.show()} this month, '
          'usually ${average.show()}',
      sx: 0.98,
      sy: 0.94,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          children: [
            // Covers the middle line, so it reads as passing behind the words.
            ColoredBox(
              color: ui.card,
              child: Row(
                children: [
                  if (t.category case final c?) ...[
                    CategoryIcon(c.icon, size: 20, color: ui.icon(c.color)),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      t.categoryName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        14,
                        20,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _amounts
                        ? '${t.current.show()}, usually ${average.show()}'
                        : change,
                    style: inter(14, 20, weight: FontWeight.w600, color: color),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 22,
              child: same
                  ? Center(
                      child: Container(
                        width: 6,
                        decoration: BoxDecoration(
                          color: ui.dim,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    )
                  : Align(
                      alignment: more
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: 0.5,
                        child: Align(
                          alignment: more
                              ? Alignment.centerLeft
                              : Alignment.centerRight,
                          child: FractionallySizedBox(
                            widthFactor: (pct.abs() / widget.widest).clamp(
                              0.03,
                              1.0,
                            ),
                            child: Grow(
                              alignment: more
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: more
                                      ? const Color(0xFFF87171)
                                      : const Color(0xFF4ADE80),
                                  borderRadius: more
                                      ? const BorderRadius.horizontal(
                                          left: Radius.circular(4),
                                          right: Radius.circular(11),
                                        )
                                      : const BorderRadius.horizontal(
                                          left: Radius.circular(11),
                                          right: Radius.circular(4),
                                        ),
                                ),
                                child: const SizedBox.expand(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
