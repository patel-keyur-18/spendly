import 'package:flutter/material.dart';

import '../../../core/db/database.dart';
import '../../../core/db/row_extensions.dart';
import '../../../core/ui/ui.dart';
import '../dashboard_providers.dart';

/// "Where it went" as coloured tiles, three to a row and never more than two
/// rows: anything past that folds into a "More" tile that opens the full list.
class CategoryTiles extends StatelessWidget {
  const CategoryTiles({super.key, required this.slices, required this.onTap});

  final List<CategorySlice> slices;
  final ValueChanged<CategoryRow> onTap;

  static const _perRow = 3;
  static const _max = 6;

  @override
  Widget build(BuildContext context) {
    final folds = slices.length > _max;
    final shown = folds ? slices.take(_max - 1).toList() : slices;
    final tiles = <Widget>[
      for (final (category, total, fraction) in shown)
        _tile(
          context,
          category.name,
          total.show(),
          category.color,
          UiIconBox.category(
            category.icon,
            category.color,
            size: 40,
            solid: true,
          ),
          '${category.name}, ${total.show()}, '
          '${(fraction * 100).round()} percent',
          (_) => onTap(category),
        ),
      if (folds)
        _tile(
          context,
          'More',
          '+${slices.length - shown.length}',
          UiPalette.primary,
          const UiIconBox(
            Icons.more_horiz_rounded,
            UiPalette.primary,
            size: 40,
            solid: true,
          ),
          'More categories',
          (anchor) => showAllSlices(context, anchor, slices),
        ),
    ];
    return Column(
      children: [
        for (var r = 0; r < tiles.length; r += _perRow)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 8),
            child: Row(
              children: [
                for (var i = r; i < r + _perRow; i++) ...[
                  if (i > r) const SizedBox(width: 8),
                  Expanded(
                    child: i < tiles.length
                        ? Rise(index: i + 5, child: tiles[i])
                        : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    String name,
    String amount,
    Color color,
    Widget box,
    String label,
    void Function(BuildContext) onTap,
  ) => Builder(
    builder: (anchor) => Squash(
      onTap: () => onTap(anchor),
      label: label,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tint(color, 15),
          borderRadius: BorderRadius.circular(26),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            box,
            const SizedBox(height: 14),
            UiFigure(amount, style: sora(17, 20, color: context.ui.text)),
            Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: inter(13, 18, color: context.ui.text),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Every category in a breakdown, in the More popup.
Future<void> showAllSlices(
  BuildContext context,
  BuildContext anchor,
  List<CategorySlice> slices,
) => showUiPopup<void>(
  context,
  anchor: anchor,
  title: 'All categories',
  height: 460,
  builder: (_) => UiDivided(
    children: [
      for (final (category, total, fraction) in slices)
        UiRow(
          leading: UiIconBox.category(category.icon, category.color),
          title: category.name,
          amount: total.show(),
          detail: '${(fraction * 100).round()}%',
        ),
    ],
  ),
);
