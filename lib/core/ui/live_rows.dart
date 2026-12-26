import 'package:flutter/material.dart';

import 'ui_theme.dart';

/// Rows that make room for a new one among them, and let the oldest go when it
/// is pushed off the end. Anything else that changes simply changes.
class UiLiveRows extends StatefulWidget {
  const UiLiveRows({super.key, required this.rows, this.leaves = false});

  /// Each with a key that says which it is.
  final List<Widget> rows;

  /// Rows that are gone close up instead of vanishing: ones dealt with by a
  /// button. Never for rows that are swiped away, which have already left.
  final bool leaves;

  @override
  State<UiLiveRows> createState() => _UiLiveRowsState();
}

class _UiLiveRowsState extends State<UiLiveRows> {
  final _added = <Key?>{};

  /// On their way out, with the row each came after.
  final _leaving = <({Widget row, Key? after})>[];

  @override
  void didUpdateWidget(UiLiveRows old) {
    super.didUpdateWidget(old);
    if (context.calm || old.rows.isEmpty) return;
    final before = {for (final r in old.rows) r.key};
    final now = {for (final r in widget.rows) r.key};
    if (now.length == before.length && now.containsAll(before)) return;
    // Back again before it had closed.
    _leaving.removeWhere((l) => now.contains(l.row.key));
    final fresh = now.difference(before);
    final gone = before.difference(now);
    _added
      ..clear()
      // A whole new set isn't something being added.
      ..addAll(fresh.length == 1 ? fresh : const {});
    if (widget.leaves) {
      if (gone.length > 2) return;
      for (final (i, r) in old.rows.indexed) {
        if (gone.contains(r.key)) {
          _leaving.add((row: r, after: i == 0 ? null : old.rows[i - 1].key));
        }
      }
      return;
    }
    // Kept only when the new row is what pushed it off. A row the user has
    // just swiped away must go at once, and then the new one is the last.
    if (fresh.length == 1 &&
        fresh.single != widget.rows.last.key &&
        gone.length == 1 &&
        gone.single == old.rows.last.key) {
      _leaving.add((row: old.rows.last, after: widget.rows.last.key));
    }
  }

  Widget _closing(({Widget row, Key? after}) l) => IgnorePointer(
    key: ValueKey(('leaving', l.row.key)),
    child: ExcludeSemantics(
      child: _Making(
        room: true,
        leaving: true,
        onDone: () => setState(() => _leaving.remove(l)),
        child: KeyedSubtree(key: const ValueKey('row'), child: l.row),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final left = [..._leaving];
    List<Widget> after(Key? key) {
      final out = [
        for (final l in left)
          if (l.after == key) l,
      ];
      left.removeWhere(out.contains);
      return [for (final l in out) _closing(l)];
    }

    final children = [
      ...after(null),
      for (final row in widget.rows) ...[
        _Making(key: row.key, room: _added.contains(row.key), child: row),
        ...after(row.key),
      ],
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      // What it came after may have gone as well.
      children: [...children, for (final l in left) _closing(l)],
    );
  }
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
