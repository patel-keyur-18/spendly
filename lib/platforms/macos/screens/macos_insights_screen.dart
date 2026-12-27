import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/expenses/expense_repository.dart';
import '../../../features/home/dashboard_providers.dart';
import '../../../features/ledger/ledger_repository.dart';
import '../../../features/reports/report_providers.dart';
import '../macos_state.dart';
import '../widgets/macos_category_panel.dart';
import '../widgets/macos_income_flow.dart';
import '../widgets/macos_page.dart';
import '../widgets/macos_treemap.dart';

/// Where this month's money goes: categories as big as their share, the one
/// picked in full, income as it runs out, and this month against the last.
class MacosInsightsScreen extends ConsumerWidget {
  const MacosInsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final slices = ref.watch(categoryBreakdownProvider);
    final spent = ref.watch(monthTotalProvider);
    final income =
        ref.watch(incomeTotalByRangeProvider(monthBounds(now))).value ??
        Money.zero;
    final asked = ref.watch(insightCategoryProvider);
    final picked =
        slices.where((s) => s.$1.id == asked).firstOrNull ?? slices.firstOrNull;

    return MacPage(
      title: 'Insights',
      trailing: MacAside(DateFormat.yMMMM().format(now)),
      builder: (context, room) {
        if (slices.isEmpty && income.minor == 0) {
          return const MacEmpty(
            icon: Icons.insights_rounded,
            message:
                'Nothing spent yet this month, so there is nothing to '
                'compare.',
          );
        }
        final flow = Rise(
          index: 6,
          child: UiCard(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const MacHeading('Where your income goes'),
                MacIncomeFlow(income: income, spent: spent, slices: slices),
              ],
            ),
          ),
        );
        const against = Rise(index: 4, child: _AgainstLastMonth());
        final panel = picked == null
            ? null
            : Rise(
                index: 2,
                child: MacCategoryPanel(
                  // Another category starts from its own latest month.
                  key: ValueKey(picked.$1.id),
                  category: picked.$1,
                ),
              );
        final map = MacTreemap(
          slices: slices,
          picked: picked?.$1.id,
          height: (410 + (room.height - 744) * 0.7).clamp(410, 640),
          onPick: ref.read(insightCategoryProvider.notifier).set,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: room.width >= macWide ? 560 : 520,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (slices.isNotEmpty) ...[
                    map,
                    const SizedBox(height: macGap),
                  ],
                  flow,
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 412,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (panel != null) ...[panel, const SizedBox(height: macGap)],
                  against,
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _AgainstLastMonth extends ConsumerWidget {
  const _AgainstLastMonth();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final trend =
        ref.watch(monthsTrendProvider(DateTime(now.year, now.month))).value ??
        const <TrendBar>[];
    final before = trend.length < 2 ? Money.zero : trend[trend.length - 2].$2;
    final this_ = trend.isEmpty ? Money.zero : trend.last.$2;
    final top = [before.minor, this_.minor, 1].reduce((a, b) => a > b ? a : b);
    final name = DateFormat.MMMM();
    final last = name.format(DateTime(now.year, now.month - 1));
    final change = before.minor == 0
        ? null
        : ((this_.minor - before.minor) / before.minor * 100).round();
    final (icon, line, color) = switch (change) {
      null => (
        Icons.horizontal_rule_rounded,
        'Nothing spent in $last',
        const Color(0xFFC9C4E4),
      ),
      0 => (
        Icons.trending_flat_rounded,
        'The same as $last so far',
        const Color(0xFFC9C4E4),
      ),
      < 0 => (
        Icons.trending_down_rounded,
        '${-change}% less than $last',
        const Color(0xFF86EFAC),
      ),
      _ => (
        Icons.trending_up_rounded,
        '$change% more than $last',
        const Color(0xFFFCA5A5),
      ),
    };

    Widget month(int i, String label, Money amount, Color color) => Expanded(
      child: MergeSemantics(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MacFigure(amount.show(), 17, color: Colors.white),
            const SizedBox(height: 6),
            SizedBox(
              height: (66 * amount.minor / top).clamp(6, 66),
              child: Grow(
                axis: Axis.vertical,
                alignment: Alignment.bottomCenter,
                index: i + 2,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 20, color: const Color(0xFFC9C4E4)),
            ),
          ],
        ),
      ),
    );

    return Container(
      height: 226,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: context.ui.nav,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Against last month',
            style: sora(16, 24, weight: FontWeight.w600, color: Colors.white),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  month(0, last, before, const Color(0x33FFFFFF)),
                  const SizedBox(width: 16),
                  month(1, '${name.format(now)} so far', this_, UiPalette.pink),
                ],
              ),
            ),
          ),
          Row(
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: inter(14, 20, weight: FontWeight.w600, color: color),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
