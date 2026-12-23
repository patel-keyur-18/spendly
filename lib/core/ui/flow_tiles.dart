import 'package:flutter/material.dart';

import 'motion.dart';
import 'ui_theme.dart';

/// One tile of a [FlowTiles]. [id] says which it is from one build to the
/// next, so it can travel to its new place.
typedef FlowTile = ({Object id, Widget child});

/// Tiles in fixed rows that move, and grow or shrink, to their new places when
/// their order changes, one just after another. New ones rise in.
class FlowTiles extends StatelessWidget {
  const FlowTiles({
    super.key,
    required this.tiles,
    required this.rows,
    this.words = double.infinity,
    this.keepWidth = false,
    this.gap = 8,
    this.firstIndex = 0,
  });

  final List<FlowTile> tiles;

  /// How many tiles each row holds, and how tall it is at normal text size.
  /// The last one is used again for as many rows as it takes. A row short of
  /// tiles spreads out the ones it has, unless [keepWidth].
  final List<({int count, double height})> rows;

  /// How much of a tile's height is words, and so grows with larger text.
  final double words;
  final bool keepWidth;
  final double gap;

  /// Where the tiles' entrance comes in the screen's own order.
  final int firstIndex;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
      final places = <Rect>[];
      var y = 0.0;
      for (var r = 0; places.length < tiles.length; r++) {
        final row = rows[r < rows.length ? r : rows.length - 1];
        final left = tiles.length - places.length;
        final n = left < row.count ? left : row.count;
        final across = keepWidth ? row.count : n;
        final w = (box.maxWidth - gap * (across - 1)) / across;
        final text = words < row.height ? words : row.height;
        final h = row.height + text * (scale - 1);
        if (places.isNotEmpty) y += gap;
        for (var i = 0; i < n; i++) {
          places.add(Rect.fromLTWH(i * (w + gap), y, w, h));
        }
        y += h;
      }
      final calm = context.calm;
      return AnimatedContainer(
        duration: calm ? Duration.zero : const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        height: y,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (final (i, place) in places.indexed)
              AnimatedPositioned.fromRect(
                key: ValueKey(tiles[i].id),
                rect: place,
                duration: calm
                    ? Duration.zero
                    : Duration(milliseconds: 640 + i * 45),
                curve: _Late(i * 45 / (640 + i * 45)),
                child: Rise(
                  index: firstIndex + i,
                  late: true,
                  child: tiles[i].child,
                ),
              ),
          ],
        ),
      );
    },
  );
}

/// One smooth move with no overshoot, begun a little late.
class _Late extends Curve {
  const _Late(this.wait);

  final double wait;

  @override
  double transformInternal(double t) => t <= wait
      ? 0
      : const Cubic(0.3, 0.7, 0.1, 1).transform((t - wait) / (1 - wait));
}
