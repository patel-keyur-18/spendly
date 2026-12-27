import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/db/row_extensions.dart';
import '../../../core/ui/ui.dart';
import '../../../features/home/dashboard_providers.dart';
import '../../../features/home/widgets/category_tiles.dart' show showAllSlices;
import 'macos_page.dart';

/// Splits [bounds] between [shares], biggest first, each as big as its share.
/// They go down two at a time across whichever side is longer, which keeps the
/// biggest ones close to square; what is left goes on in the space left over.
List<Rect> splitByShare(List<int> shares, Rect bounds) {
  final out = <Rect>[];
  var rect = bounds;
  for (var i = 0; i < shares.length; i += 2) {
    final pair = shares.skip(i).take(2).toList();
    final sum = pair.fold(0, (a, b) => a + b);
    final all = shares.skip(i).fold(0, (a, b) => a + b);
    final part = all == 0 ? 1.0 : sum / all;
    final last = i + 2 >= shares.length;
    // The last pair stands side by side rather than as two slivers.
    final across = rect.width > rect.height && !(last && i > 0);
    var at = across ? rect.top : rect.left;
    for (final v in pair) {
      final own = sum == 0 ? 1 / pair.length : v / sum;
      if (across) {
        final h = rect.height * own;
        out.add(Rect.fromLTWH(rect.left, at, rect.width * part, h));
        at += h;
      } else {
        final w = rect.width * own;
        out.add(Rect.fromLTWH(at, rect.top, w, rect.height * part));
        at += w;
      }
    }
    rect = across
        ? Rect.fromLTRB(
            rect.left + rect.width * part,
            rect.top,
            rect.right,
            rect.bottom,
          )
        : Rect.fromLTRB(
            rect.left,
            rect.top + rect.height * part,
            rect.right,
            rect.bottom,
          );
  }
  return out;
}

/// This month's categories, each tile as big as its share. Past [_most] the
/// rest fold into one that opens the whole list.
class MacTreemap extends StatelessWidget {
  const MacTreemap({
    super.key,
    required this.slices,
    required this.picked,
    required this.onPick,
    required this.height,
  });

  final List<CategorySlice> slices;
  final int? picked;
  final ValueChanged<int> onPick;
  final double height;

  static const _most = 8;
  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    final folds = slices.length > _most;
    final shown = folds ? slices.take(_most - 1).toList() : slices;
    final rest = slices.skip(shown.length);
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, box) {
          final places = splitByShare(
            [
              for (final s in shown) s.$2.minor,
              if (folds) rest.fold(0, (a, s) => a + s.$2.minor),
            ],
            // Every tile gives up the gap on its right and bottom.
            Rect.fromLTWH(0, 0, box.maxWidth + _gap, height + _gap),
          );
          Widget place(int i, Object id, Widget child) => Positioned(
            key: ValueKey(id),
            left: places[i].left,
            top: places[i].top,
            width: (places[i].width - _gap).clamp(0, double.infinity),
            height: (places[i].height - _gap).clamp(0, double.infinity),
            child: Rise(index: i, child: child),
          );
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final (i, (category, total, share)) in shown.indexed)
                place(
                  i,
                  category.id,
                  _Tile(
                    name: category.name,
                    amount: total.show(),
                    percent: '${(share * 100).round()}%',
                    color: category.color,
                    icon: CategoryIcon(
                      category.icon,
                      size: 26,
                      color: context.ui.icon(category.color),
                    ),
                    picked: category.id == picked,
                    onTap: (_) => onPick(category.id),
                  ),
                ),
              if (folds)
                place(
                  _most - 1,
                  'more',
                  _Tile(
                    name: '${rest.length} more',
                    amount: '+${rest.length}',
                    color: UiPalette.primary,
                    icon: Icon(
                      Icons.more_horiz_rounded,
                      size: 26,
                      color: context.ui.icon(UiPalette.primary),
                    ),
                    onTap: (anchor) => showAllSlices(context, anchor, slices),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.name,
    required this.amount,
    required this.color,
    required this.icon,
    required this.onTap,
    this.percent,
    this.picked = false,
  });

  final String name;
  final String amount;
  final String? percent;
  final Color color;
  final Widget icon;
  final bool picked;
  final void Function(BuildContext anchor) onTap;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final ui = context.ui;
      final w = box.maxWidth, h = box.maxHeight;
      final narrow = w < 110;
      // Too small for words: the icon alone, or nothing, with the name on
      // hover.
      final words = w >= 58 && h >= 78;
      // Wide but low: everything on one line.
      final line = !words && w >= 150 && h >= 30;
      final pad = narrow || h < 120 ? 12.0 : 16.0;
      // What is left for the amount and the name under the icon.
      final under = h - pad * 2 - 28;
      final named = !narrow && under >= 44;
      final radius = (math.min(w, h) / 2.4).clamp(6.0, 26.0);
      return Builder(
        builder: (anchor) => Tooltip(
          message: (words && !narrow) || line ? '' : '$name, $amount',
          excludeFromSemantics: true,
          child: Squash(
            onTap: () => onTap(anchor),
            label: '$name, $amount${percent == null ? '' : ', $percent'}',
            selected: picked,
            focusRadius: radius,
            sx: 0.97,
            sy: 0.95,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: w,
              height: h,
              padding: words
                  ? EdgeInsets.all(pad)
                  : line
                  ? const EdgeInsets.symmetric(horizontal: 14)
                  : EdgeInsets.zero,
              alignment: words ? null : Alignment.center,
              decoration: BoxDecoration(
                color: tint(color, picked ? 26 : 18),
                borderRadius: BorderRadius.circular(radius),
              ),
              child: line
                  ? Row(
                      children: [
                        SizedBox.square(
                          dimension: 20,
                          child: FittedBox(child: icon),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: inter(13, 20, color: ui.text),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Text(amount, style: sora(14, 20, color: ui.text)),
                      ],
                    )
                  : !words
                  ? (w < 30 || h < 30
                        ? null
                        : FittedBox(fit: BoxFit.scaleDown, child: icon))
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            icon,
                            if (named || narrow)
                              const Spacer()
                            else ...[
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: inter(13, 20, color: ui.text),
                                ),
                              ),
                            ],
                            if (!narrow && percent != null)
                              Text(
                                percent!,
                                style: inter(
                                  14,
                                  20,
                                  weight: FontWeight.w600,
                                  color: ui.text,
                                ),
                              ),
                          ],
                        ),
                        const Spacer(),
                        MacFigure(
                          amount,
                          math.min(
                            w > 260
                                ? 30
                                : w > 190
                                ? 22
                                : narrow
                                ? 15
                                : 18,
                            ((under - (named ? 20 : 0)) / 1.35).floorToDouble(),
                          ),
                        ),
                        if (named)
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: inter(13, 20, color: ui.text),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      );
    },
  );
}
