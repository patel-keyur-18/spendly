import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';
import '../../../features/budgets/budget_repository.dart';
import '../../../features/categories/category_repository.dart';
import '../../../features/home/dashboard_providers.dart';
import '../widgets/macos_category_panel.dart';
import '../widgets/macos_page.dart';

/// Categories with something spent this month as large tiles, the one picked
/// in full beside them, and the quiet ones in a row underneath.
class MacosCategoriesScreen extends ConsumerStatefulWidget {
  const MacosCategoriesScreen({super.key});

  @override
  ConsumerState<MacosCategoriesScreen> createState() =>
      _MacosCategoriesScreenState();
}

class _MacosCategoriesScreenState extends ConsumerState<MacosCategoriesScreen> {
  /// Null follows the first one.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final key = monthKeyFor(DateTime.now());
    final categories = ref.watch(activeCategoriesProvider).value ?? const [];
    // Every category, also those left out of the budget: this page is about
    // each one by itself.
    final spend =
        ref.watch(categorySpendForMonthProvider(key)).value ??
        const <int, Money>{};
    final budgets = ref.watch(perCategoryBudgetsForMonthProvider(key));
    int spent(CategoryRow c) => spend[c.id]?.minor ?? 0;
    // An archived one still shows while the month has something in it.
    final used = [
      for (final c in ref.watch(categoriesByIdProvider).values)
        if (spent(c) > 0) c,
    ]..sort((a, b) => spent(b).compareTo(spent(a)));
    final quiet = [
      for (final c in categories)
        if (spent(c) <= 0) c,
    ];
    final picked =
        [...used, ...quiet].where((c) => c.id == _picked).firstOrNull ??
        used.firstOrNull ??
        quiet.firstOrNull;
    final n = categories.length;

    return MacPage(
      title: 'Categories',
      trailing: MacAside(
        '${n == 1 ? '1 category' : '$n categories'}, as on your iPhone',
      ),
      builder: (context, room) {
        if (picked == null) {
          return const MacEmpty(
            icon: Icons.sell_rounded,
            message: 'No categories here yet. Sync from your iPhone first.',
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (used.isEmpty)
                    const UiCard(child: Text('Nothing spent yet this month.'))
                  else
                    MacGrid(
                      across: room.width >= 1300
                          ? 4
                          : room.width >= macWide
                          ? 3
                          : 2,
                      height: 268,
                      children: [
                        for (final (i, c) in used.indexed)
                          Rise(
                            key: ValueKey(c.id),
                            index: i,
                            child: _CategoryTile(
                              category: c,
                              spent: spend[c.id]!,
                              budget: budgets[c.id],
                              picked: c.id == picked.id,
                              onTap: () => setState(() => _picked = c.id),
                            ),
                          ),
                      ],
                    ),
                  if (quiet.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const MacHeading('Nothing spent yet this month'),
                    _Quiet(
                      categories: quiet,
                      picked: picked.id,
                      onPick: (id) => setState(() => _picked = id),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 18),
            SizedBox(
              width: 330,
              child: Rise(
                index: 3,
                child: MacCategoryPanel(
                  key: ValueKey(picked.id),
                  category: picked,
                  listed: 5,
                  chart: 150,
                  padding: const EdgeInsets.all(20),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.category,
    required this.spent,
    required this.budget,
    required this.picked,
    required this.onTap,
  });

  final CategoryRow category;
  final Money spent;
  final Money? budget;
  final bool picked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = category.color;
    final has = budget != null && budget!.minor > 0;
    final over = has && spent.minor > budget!.minor;
    final ratio = has ? spent.ratioOf(budget!) : 0.0;
    final line = !has
        ? '${spent.show()} spent'
        : '${spent.show()} spent, ${(budget! - spent).abs().show()} '
              '${over ? 'over' : 'left'}';
    return Squash(
      onTap: onTap,
      label: '${category.name}, $line',
      selected: picked,
      focusRadius: 24,
      sx: 0.96,
      sy: 0.93,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: tint(color, 15),
          borderRadius: BorderRadius.circular(24),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: picked ? Border.all(color: color, width: 2.5) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UiRing(
                  slices: has ? [(ratio.clamp(0.0, 1.0), color)] : const [],
                  total: 1,
                  size: 84,
                  stroke: 10,
                  gap: 0,
                  track: tint(color, 24),
                  child: CategoryIcon(
                    category.icon,
                    size: 30,
                    color: ui.icon(color),
                  ),
                ),
                const Spacer(),
                if (has)
                  Text(
                    '${(ratio * 100).round()}%',
                    style: inter(
                      15,
                      20,
                      weight: FontWeight.w600,
                      color: over ? ui.red : ui.text,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              category.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: sora(18, 26, weight: FontWeight.w600, color: ui.text),
            ),
            Text(
              line,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: inter(14, 20, color: ui.text),
            ),
          ],
        ),
      ),
    );
  }
}

/// One row of chips; what doesn't fit is behind "8 more".
class _Quiet extends StatelessWidget {
  const _Quiet({
    required this.categories,
    required this.picked,
    required this.onPick,
  });

  final List<CategoryRow> categories;
  final int picked;
  final ValueChanged<int> onPick;

  Widget _chip(BuildContext context, CategoryRow c, VoidCallback onTap) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: c.name,
      selected: c.id == picked,
      focusRadius: 20,
      sx: 0.93,
      sy: 0.86,
      child: Container(
        height: 40,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: tint(c.color, 14),
          borderRadius: BorderRadius.circular(20),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: c.id == picked
              ? Border.all(color: c.color, width: 2.5)
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CategoryIcon(c.icon, size: 18, color: ui.icon(c.color)),
            const SizedBox(width: 7),
            Flexible(
              child: Text(
                c.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final fits = fitCount(
        [
          for (final c in categories)
            UiChip.measure(context, c.name, icon: true),
        ],
        box.maxWidth,
        gap: 10,
        moreWidth: 96,
      );
      final left = categories.length - fits;
      return Row(
        children: [
          for (final c in categories.take(fits)) ...[
            if (c != categories.first) const SizedBox(width: 10),
            _chip(context, c, () => onPick(c.id)),
          ],
          if (left > 0) ...[
            const SizedBox(width: 10),
            Builder(
              builder: (anchor) => UiChip(
                label: '$left more',
                flat: true,
                onTap: () => showUiPopup<void>(
                  context,
                  anchor: anchor,
                  title: 'Nothing spent yet this month',
                  height: 460,
                  builder: (popup) => Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final c in categories)
                        _chip(popup, c, () {
                          Navigator.of(popup).pop();
                          onPick(c.id);
                        }),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      );
    },
  );
}
