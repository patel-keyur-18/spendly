import 'package:flutter/material.dart';

import 'ui_theme.dart';

/// Rows that make room for a new one among them, and let the oldest go when it
/// is pushed off the end. Anything else that changes simply changes.
class UiLiveRows extends StatefulWidget {
  const UiLiveRows({super.key, required this.rows});

  /// Each with a key that says which it is.
  final List<Widget> rows;

  @override
  State<UiLiveRows> createState() => _UiLiveRowsState();
}

class _UiLiveRowsState extends State<UiLiveRows> {
  Key? _added;

  /// Pushed off the end by [_added], on its way out.
  Widget? _pushed;

  @override
  void didUpdateWidget(UiLiveRows old) {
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
    crossAxisAlignment: CrossAxisAlignment.stretch,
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
