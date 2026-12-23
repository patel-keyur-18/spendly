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

/// The latest few rows. A new one makes room for itself and pushes the oldest
/// off the end.
class LandingRows extends StatefulWidget {
  const LandingRows({super.key, required this.rows});

  /// Each with a key that says which it is.
  final List<Widget> rows;

  @override
  State<LandingRows> createState() => _LandingRowsState();
}

class _LandingRowsState extends State<LandingRows> {
  Key? _added;

  /// Pushed off the end by [_added], on its way out.
  Widget? _pushed;

  @override
  void didUpdateWidget(LandingRows old) {
    super.didUpdateWidget(old);
    if (context.calm || old.rows.isEmpty || widget.rows.isEmpty) return;
    final before = {for (final r in old.rows) r.key};
    final now = {for (final r in widget.rows) r.key};
    if (now.containsAll(before) && before.containsAll(now)) return;
    final fresh = now.difference(before);
    final gone = before.difference(now);
    _added = fresh.length == 1 ? fresh.single : null;
    // Kept only when the new row is what pushed it off. A row the user has
    // just swiped away must go at once, and then the new one is the last.
    final pushed =
        _added != null &&
        _added != widget.rows.last.key &&
        gone.length == 1 &&
        gone.single == old.rows.last.key;
    _pushed = pushed ? old.rows.last : null;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final row in widget.rows)
        _Making(key: row.key, room: row.key == _added, child: row),
      if (_pushed != null)
        IgnorePointer(
          key: ValueKey(('pushed', _added)),
          child: ExcludeSemantics(
            child: _Making(
              room: true,
              leaving: true,
              onDone: () => setState(() => _pushed = null),
              child: KeyedSubtree(key: const ValueKey('row'), child: _pushed!),
            ),
          ),
        ),
    ],
  );
}

/// Makes room for its child, or takes it back.
class _Making extends StatefulWidget {
  const _Making({
    super.key,
    required this.room,
    this.leaving = false,
    this.onDone,
    required this.child,
  });

  final bool room;
  final bool leaving;
  final VoidCallback? onDone;
  final Widget child;

  @override
  State<_Making> createState() => _MakingState();
}

class _MakingState extends State<_Making> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: widget.room ? 0 : 1,
  );

  @override
  void initState() {
    super.initState();
    if (widget.room) {
      _c.forward().whenComplete(() {
        if (mounted) widget.onDone?.call();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final open = const Cubic(0.3, 0.7, 0.1, 1).transform(_c.value);
      final show = const Interval(
        0.12,
        1,
        curve: Curves.easeOutCubic,
      ).transform(_c.value);
      final t = widget.leaving ? 1 - show : show;
      return ClipRect(
        clipper: _c.isCompleted ? const _NoClip() : null,
        child: Align(
          alignment: Alignment.topCenter,
          heightFactor: widget.leaving ? 1 - open : open,
          child: Opacity(
            opacity: t,
            child: Transform.scale(scale: 0.86 + 0.14 * t, child: child),
          ),
        ),
      );
    },
  );
}

/// Leaves room for the row's shadow once it has settled.
class _NoClip extends CustomClipper<Rect> {
  const _NoClip();

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(40);

  @override
  bool shouldReclip(_NoClip old) => false;
}
