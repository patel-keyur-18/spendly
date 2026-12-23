import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/ui/ui.dart';

/// Whether Home may show new figures yet.
enum LandingPhase {
  /// Yes, as they come.
  none,

  /// No: the add form is open, or what it saved is still in the air.
  held,

  /// Yes, now, each part a moment after the last.
  landed,
}

/// Keeps [child] showing the figures it had while [phase] is held, then lets
/// it catch up [after] milliseconds after the landing.
///
/// Turning tickers off is what does it: providers watched below pause with
/// them, and hand over what they missed when they come back on.
class Landing extends StatefulWidget {
  const Landing({
    super.key,
    required this.phase,
    this.after = 0,
    this.pops = false,
    required this.child,
  });

  final ValueListenable<LandingPhase>? phase;
  final int after;

  /// Gives a little as the expense touches down.
  final bool pops;
  final Widget child;

  @override
  State<Landing> createState() => _LandingState();
}

class _LandingState extends State<Landing> {
  bool _held = false;
  int _landings = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _held = widget.phase?.value == LandingPhase.held;
    widget.phase?.addListener(_changed);
  }

  @override
  void didUpdateWidget(Landing old) {
    super.didUpdateWidget(old);
    if (old.phase == widget.phase) return;
    old.phase?.removeListener(_changed);
    widget.phase?.addListener(_changed);
  }

  void _changed() {
    _timer?.cancel();
    switch (widget.phase!.value) {
      case LandingPhase.held:
        setState(() => _held = true);
      case LandingPhase.none:
        if (_held) setState(() => _held = false);
      case LandingPhase.landed:
        void go() => setState(() {
          _held = false;
          _landings++;
        });
        widget.after == 0
            ? go()
            : _timer = Timer(Duration(milliseconds: widget.after), go);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.phase?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Pop(
    trigger: widget.pops ? _landings : null,
    amount: 1.06,
    child: TickerMode(enabled: !_held, child: widget.child),
  );
}

/// Shrinks the save button at [from] into the category's own icon and flies it
/// in one arc to [target], asked for on every frame in case it moves. Completes
/// as it touches down.
Future<void> flyExpense(
  BuildContext context, {
  required Rect from,
  required Rect? Function() target,
  required CategoryRow? category,
}) {
  final touch = Completer<void>();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Flight(
      from: from,
      target: target,
      category: category,
      onTouch: touch.complete,
      onDone: () => entry.remove(),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
  return touch.future;
}

class _Flight extends StatefulWidget {
  const _Flight({
    required this.from,
    required this.target,
    required this.category,
    required this.onTouch,
    required this.onDone,
  });

  final Rect from;
  final Rect? Function() target;
  final CategoryRow? category;
  final VoidCallback onTouch;
  final VoidCallback onDone;

  @override
  State<_Flight> createState() => _FlightState();
}

class _FlightState extends State<_Flight> with SingleTickerProviderStateMixin {
  static const _size = 56.0;

  /// Share of the flight after which it has touched down.
  static const _touch = 0.9;

  late final AnimationController _c =
      AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1050),
        )
        ..addListener(() {
          if (_c.value >= _touch) _touched();
        })
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) widget.onDone();
        })
        ..forward();
  bool _down = false;
  Offset? _to;

  void _touched() {
    if (_down) return;
    _down = true;
    widget.onTouch();
  }

  @override
  void dispose() {
    // Never leave Home waiting for something that is gone.
    if (!_down) scheduleMicrotask(_touched);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = _c.value;
          final screen = MediaQuery.sizeOf(context);
          _to = widget.target()?.center ?? _to;
          final shrink = const Interval(
            0,
            0.3,
            curve: Cubic(0.4, 0, 0.2, 1),
          ).transform(t);
          // Sets off before it has finished shrinking, so it never stops.
          final fly = const Interval(
            0.2,
            _touch,
            curve: Cubic(0.45, 0, 0.6, 0.94),
          ).transform(t);
          final end = const Interval(_touch, 1).transform(t);
          final a = widget.from.center;
          final b = _to ?? a;
          // Swings out to the far side and drops in from above.
          final bend = Offset(
            b.dx < screen.width / 2 ? screen.width * 0.86 : screen.width * 0.14,
            math.max(b.dy - 40, (a.dy + b.dy) / 2 - 130),
          );
          final at =
              a * ((1 - fly) * (1 - fly)) +
              bend * (2 * fly * (1 - fly)) +
              b * (fly * fly);
          final w = widget.from.width + (_size - widget.from.width) * shrink;
          final h = widget.from.height + (_size - widget.from.height) * shrink;
          final color = widget.category?.color ?? UiPalette.primary;
          return Stack(
            children: [
              Positioned(
                left: at.dx - w / 2,
                top: at.dy - h / 2,
                width: w,
                height: h,
                child: Opacity(
                  opacity: 1 - end,
                  child: Transform.scale(
                    scale: 1 - 0.12 * fly - 0.5 * end,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: color,
                        gradient: shrink == 1
                            ? null
                            : AngleGradient(
                                100,
                                stops: UiGradients.button.stops,
                                colors: [
                                  for (final c in UiGradients.button.colors)
                                    Color.lerp(c, color, shrink)!,
                                ],
                              ),
                        borderRadius: BorderRadius.circular(18 + 10 * shrink),
                        boxShadow: [
                          cssShadow(
                            const Offset(0, 12),
                            30,
                            color.withValues(alpha: 0.4 * shrink),
                          ),
                        ],
                      ),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: (1 - shrink * 2).clamp(0.0, 1.0),
                            child: const Icon(
                              Icons.check_rounded,
                              size: 28,
                              color: Colors.white,
                            ),
                          ),
                          Opacity(
                            opacity: (shrink * 2 - 1).clamp(0.0, 1.0),
                            child: CategoryIcon(
                              widget.category?.icon ?? '💸',
                              size: 26,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
