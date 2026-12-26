import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import 'ui_theme.dart';

/// Opens a page out of the card that was tapped: the card's own colour grows
/// from where it sits until it is the page, and shrinks back on the way out.
///
/// Swiping back on an iPhone keeps the system's own slide, following the
/// finger as it does everywhere else.
class GrowRoute<T> extends MaterialPageRoute<T> {
  GrowRoute({
    required super.builder,
    required this.from,
    this.gradient,
    this.color,
    this.radius = 26,
  });

  /// Where the card is, in the window's own coordinates.
  final Rect from;

  /// What the card is painted with: this, or [color].
  final Gradient? gradient;

  /// A pale tile's colour, which turns into the page's as it grows.
  final Color? color;
  final double radius;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 560);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 400);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Swiping back follows the finger on the system's own slide instead.
    final plain = context.calm || popGestureInProgress;
    // The system's wrapper carries the swipe-back gesture, so it stays in the
    // same place throughout, held still while the card does the moving. If the
    // tree changed shape as a swipe began, the swipe would be thrown away.
    final page = super.buildTransitions(
      context,
      plain ? animation : kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    );
    return AnimatedBuilder(
      animation: animation,
      child: page,
      builder: (context, child) {
        final closing = animation.status == AnimationStatus.reverse;
        final a = animation.value;
        final growing = !plain && a < 1;
        final t =
            (closing ? Curves.easeInOutCubic : const Cubic(0.3, 0.85, 0.2, 1))
                .transform(a);
        final size = MediaQuery.sizeOf(context);
        final box = growing
            ? Rect.lerp(from, Offset.zero & size, t)!
            : Rect.zero;
        // The page's own colour is already behind it by the time it shows.
        final shown = !growing
            ? 1.0
            : closing
            ? ((a - 0.55) / 0.45).clamp(0.0, 1.0)
            : ((a - 0.24) / 0.3).clamp(0.0, 1.0);
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: context.ui.bg.withValues(
                    alpha: growing ? math.min(1, t * 1.4) : 0,
                  ),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: box,
              child: IgnorePointer(
                child: Opacity(
                  // Dissolves into the card it came from.
                  opacity: !growing
                      ? 0
                      : closing
                      ? (a / 0.25).clamp(0.0, 1.0)
                      : 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: gradient,
                      color: gradient != null
                          ? null
                          : Color.lerp(
                              Color.alphaBlend(color!, context.ui.bg),
                              context.ui.bg,
                              t,
                            ),
                      borderRadius: BorderRadius.circular(
                        lerpDouble(radius, 0, t)!,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: Opacity(opacity: shown, child: child),
            ),
          ],
        );
      },
    );
  }
}

/// Opens [page] out of the widget [card] belongs to.
Future<T?> pushGrowing<T>(
  BuildContext card, {
  required WidgetBuilder page,
  Gradient? gradient,
  Color? color,
  double radius = 26,
}) {
  final box = card.findRenderObject()! as RenderBox;
  return Navigator.of(card).push(
    GrowRoute<T>(
      builder: page,
      from: box.localToGlobal(Offset.zero) & box.size,
      gradient: gradient,
      color: color,
      radius: radius,
    ),
  );
}
