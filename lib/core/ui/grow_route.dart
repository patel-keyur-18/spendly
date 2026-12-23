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
    required this.gradient,
    this.radius = 26,
  });

  /// Where the card is, in the window's own coordinates.
  final Rect from;
  final Gradient gradient;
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
    if (context.calm || popGestureInProgress) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    // The system's wrapper stays in place, held still, so the swipe-back
    // gesture it carries still works.
    final page = super.buildTransitions(
      context,
      kAlwaysCompleteAnimation,
      secondaryAnimation,
      child,
    );
    return AnimatedBuilder(
      animation: animation,
      child: page,
      builder: (context, child) {
        final closing = animation.status == AnimationStatus.reverse;
        final a = animation.value;
        if (a == 1) return child!;
        final t =
            (closing ? Curves.easeInOutCubic : const Cubic(0.3, 0.85, 0.2, 1))
                .transform(a);
        final size = MediaQuery.sizeOf(context);
        final box = Rect.lerp(from, Offset.zero & size, t)!;
        // The page's own colour is already behind it by the time it shows.
        final shown = closing
            ? ((a - 0.55) / 0.45).clamp(0.0, 1.0)
            : ((a - 0.24) / 0.3).clamp(0.0, 1.0);
        return Stack(
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: context.ui.bg.withValues(alpha: math.min(1, t * 1.4)),
                ),
              ),
            ),
            Positioned.fromRect(
              rect: box,
              child: Opacity(
                // Dissolves into the card it came from.
                opacity: closing ? (a / 0.25).clamp(0.0, 1.0) : 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: gradient,
                    borderRadius: BorderRadius.circular(
                      lerpDouble(radius, 0, t)!,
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
  required Gradient gradient,
  double radius = 26,
}) {
  final box = card.findRenderObject()! as RenderBox;
  return Navigator.of(card).push(
    GrowRoute<T>(
      builder: page,
      from: box.localToGlobal(Offset.zero) & box.size,
      gradient: gradient,
      radius: radius,
    ),
  );
}
