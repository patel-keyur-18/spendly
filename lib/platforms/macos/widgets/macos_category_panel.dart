import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/budgets/budget_repository.dart';
import '../../../features/expenses/expense_repository.dart';
import '../../../features/expenses/widgets/expense_tile.dart' show dayHeading;
import '../macos_nav.dart';
import '../macos_state.dart';
import '../macos_tab.dart';
import 'macos_page.dart';

/// One category this month: its budget, six months of it, and its latest
/// expenses.
class MacCategoryPanel extends ConsumerStatefulWidget {
  const MacCategoryPanel({
    super.key,
    required this.category,
    this.listed = 4,
    this.chart = 104,
    this.padding = const EdgeInsets.all(18),
  });

  final CategoryRow category;
  final int listed;
  final double chart;
  final EdgeInsets padding;

  @override
  ConsumerState<MacCategoryPanel> createState() => _MacCategoryPanelState();
}

class _MacCategoryPanelState extends ConsumerState<MacCategoryPanel> {
  /// Null follows this month.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final c = widget.category;
    final color = c.color;
    final now = DateTime.now();
    final months = ref.watch(categoryMonthsProvider(c.id)).value ?? const [];
    final at = months.isEmpty
        ? 0
        : (_picked ?? months.length - 1).clamp(0, months.length - 1);
    String name(int i) => DateFormat.MMMM().format(
      DateTime(now.year, now.month - (months.length - 1 - i)),
    );
    final spent = months.isEmpty ? Money.zero : months.last.$2;
    final budget = ref.watch(perCategoryBudgetsProvider)[c.id];
    final latest = [
      for (final e
          in ref.watch(currentMonthExpensesProvider).value ??
              const <ExpenseRow>[])
        if (e.categoryId == c.id) e,
    ];
    return UiCard(
      padding: widget.padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              UiIconBox.category(
                c.icon,
                color,
                size: 46,
                radius: 16,
                solid: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      c.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        16,
                        20,
                        weight: FontWeight.w600,
                        color: ui.text,
                      ),
                    ),
                    Text(
                      budget == null || budget.minor <= 0
                          ? 'No budget set'
                          : spent.minor > budget.minor
                          ? '${(spent - budget).show()} over ${budget.show()}'
                          : '${(budget - spent).show()} left of '
                                '${budget.show()}',
                      style: inter(13, 18, color: ui.dim),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: MacFigure(
                  (months.isEmpty ? Money.zero : months[at].$2).show(),
                  30,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  at == months.length - 1 || months.isEmpty
                      ? 'this month'
                      : 'in ${name(at)}',
                  style: inter(13, 18, color: ui.dim),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          UiBars(
            height: widget.chart,
            gap: 8,
            selected: at,
            onSelect: (i) => setState(() => _picked = i),
            barColor: tint(color, 24),
            activeColor: color,
            data: [
              for (var i = 0; i < months.length; i++)
                UiBarDatum(
                  label: months[i].$1,
                  value: months[i].$2.minor.toDouble(),
                  spoken: '${name(i)}, ${months[i].$2.show()}',
                ),
            ],
          ),
          const SizedBox(height: 14),
          if (latest.isEmpty)
            Text(
              'Nothing spent on it yet this month.',
              style: inter(13, 18, color: ui.dim),
            )
          else
            UiDivided(
              children: [
                for (final e in latest.take(widget.listed))
                  MacRow(
                    minHeight: 48,
                    titleSize: 14,
                    title: e.note?.isNotEmpty == true ? e.note! : c.name,
                    subtitle: dayHeading(e.date),
                    amount: e.amount.show(),
                    onTap: () {
                      ref.read(showExpenseProvider.notifier).show(e);
                      MacosNav.of(context).goTo(MacosTab.transactions);
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
