import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'motion.dart';
import 'ui_theme.dart';

/// Rounded progress bar that grows in. [value] is clamped to 0–1.
class UiBar extends StatelessWidget {
  const UiBar({
    super.key,
    required this.value,
    required this.color,
    this.height = 8,
    this.background,
  });

  final double value;
  final Color color;
  final double height;
  final Color? background;

  @override
  Widget build(BuildContext context) => Container(
    height: height,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: background ?? context.ui.fill,
      borderRadius: BorderRadius.circular(height),
    ),
    alignment: Alignment.centerLeft,
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: value.clamp(0.0, 1.0)),
      duration: context.calm
          ? Duration.zero
          : const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) =>
          FractionallySizedBox(widthFactor: v, heightFactor: 1, child: child),
      child: Grow(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(height),
          ),
        ),
      ),
    ),
  );
}

/// One arc of a [UiRing].
typedef RingSlice = (double value, Color color);

/// Donut with rounded, slightly separated arcs drawn on one after another.
class UiRing extends StatefulWidget {
  const UiRing({
    super.key,
    required this.slices,
    required this.size,
    required this.stroke,
    required this.child,
    this.total,
    this.track,
    this.gap = 5,
    this.semanticLabel,
  });

  final List<RingSlice> slices;
  final double size;
  final double stroke;
  final Widget child;

  /// What a full circle is worth. Defaults to the sum of the slices.
  final double? total;
  final Color? track;
  final double gap;
  final String? semanticLabel;

  @override
  State<UiRing> createState() => _UiRingState();
}

class _UiRingState extends State<UiRing> with TickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: _drawTime(0),
  );

  /// Bends the ring from one set of figures to the next.
  late final _bend = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  late List<RingSlice> _from = widget.slices;
  int _beat = 0;
  bool _started = false;

  Duration _drawTime(int beat) => Duration(
    milliseconds: beat + 1200 + 70 * widget.slices.length.clamp(0, 8),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _beat = Beat.wait(context);
    _c.duration = _drawTime(_beat);
    context.calm || Chain.isOpen(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void didUpdateWidget(UiRing old) {
    super.didUpdateWidget(old);
    if (listEquals(old.slices, widget.slices)) return;
    // Still drawing itself in, or nothing to show movement to.
    if (context.calm || !_c.isCompleted) {
      _from = widget.slices;
      _bend.value = 1;
      return;
    }
    _from = _now(old.slices);
    _bend.forward(from: 0);
  }

  /// What is on screen right now, on the way to [to].
  List<RingSlice> _now(List<RingSlice> to) {
    final t = Curves.easeOutCubic.transform(_bend.value);
    if (t == 1) return to;
    return [
      for (var i = 0; i < math.max(to.length, _from.length); i++)
        () {
          final a = i < _from.length ? _from[i] : (0.0, to[i].$2);
          final b = i < to.length ? to[i] : (0.0, _from[i].$2);
          return (a.$1 + (b.$1 - a.$1) * t, Color.lerp(a.$2, b.$2, t)!);
        }(),
    ];
  }

  @override
  void dispose() {
    _bend.dispose();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ring = SizedBox.square(
      dimension: widget.size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: Listenable.merge([_c, _bend]),
                builder: (context, _) => CustomPaint(
                  painter: _RingPainter(
                    slices: _now(widget.slices),
                    stroke: widget.stroke,
                    gap: widget.gap,
                    total: widget.total,
                    track: widget.track,
                    t: _c.value,
                    ms: _c.duration!.inMilliseconds.toDouble(),
                    beat: _beat,
                  ),
                ),
              ),
            ),
          ),
          // The ring can't grow with the text size, so its label may only
          // grow a little; everything else in the app scales fully.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: 1.2,
            child: widget.child,
          ),
        ],
      ),
    );
    if (widget.semanticLabel == null) return ring;
    return Semantics(
      label: widget.semanticLabel,
      excludeSemantics: true,
      child: ring,
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({
    required this.slices,
    required this.stroke,
    required this.gap,
    required this.total,
    required this.track,
    required this.t,
    required this.ms,
    required this.beat,
  });

  final List<RingSlice> slices;
  final double stroke;
  final double gap;
  final double? total;
  final Color? track;
  final double t;
  final double ms;
  final int beat;

  @override
  void paint(Canvas canvas, Size size) {
    final r = (size.width - stroke) / 2;
    final centre = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: centre, radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    if (track != null) canvas.drawCircle(centre, r, paint..color = track!);
    final around = 2 * math.pi * r;
    final sum = total ?? slices.fold<double>(0, (a, s) => a + s.$1);
    if (sum <= 0) return;
    paint.strokeCap = StrokeCap.round;
    var at = 0.0;
    for (var i = 0; i < slices.length; i++) {
      final (value, color) = slices[i];
      final length = value / sum * around;
      final drawn = math.max(0.1, length - gap - stroke * 0.5);
      final start = at + stroke * 0.25 + gap / 2;
      final from = (beat + 100 + 70 * math.min(i, 8)) / ms;
      final k = const Cubic(
        0.3,
        0,
        0.1,
        1,
      ).transform(((t - from) / (1100 / ms)).clamp(0.0, 1.0));
      if (k > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2 + start / r,
          drawn * k / r,
          false,
          paint..color = color.withValues(alpha: color.a * math.min(1, k * 6)),
        );
      }
      at += length;
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.t != t || o.slices != slices || o.track != track || o.total != total;
}

/// One column of a [UiBars] chart. [spoken] is read out in place of the bar.
class UiBarDatum {
  const UiBarDatum({
    required this.label,
    required this.value,
    required this.spoken,
  });

  final String label;
  final double value;
  final String spoken;
}

/// Tappable bar chart: the chosen bar lights up and its figure is shown by
/// the caller.
class UiBars extends StatelessWidget {
  const UiBars({
    super.key,
    required this.data,
    required this.selected,
    required this.onSelect,
    required this.height,
    this.gap = 10,
    this.radius = 10,
    this.showLabels = true,
    this.barColor,
    this.activeColor = UiPalette.primary,
    this.labelColor,
    this.activeLabelColor,
    this.looseLabels = false,
  });

  final List<UiBarDatum> data;
  final int selected;
  final ValueChanged<int> onSelect;
  final double height;
  final double gap;
  final double radius;
  final bool showLabels;
  final Color? barColor;
  final Color activeColor;
  final Color? labelColor;
  final Color? activeLabelColor;

  /// Lets a label run wider than its bar, for many thin bars with only some
  /// of them named.
  final bool looseLabels;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final top = data.fold<double>(0, (m, d) => math.max(m, d.value));
    final idle = barColor ?? Color.lerp(ui.card, UiPalette.primary, 0.22)!;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: SizedBox(
        height: height,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < data.length; i++) ...[
              if (i > 0 && gap > 0) SizedBox(width: gap),
              Expanded(
                child: Squash(
                  onTap: () => onSelect(i),
                  selected: i == selected,
                  label: data[i].spoken,
                  sx: 1,
                  sy: 0.94,
                  alignment: Alignment.bottomCenter,
                  child: Column(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: SmoothFraction(
                            height: top <= 0
                                ? 0.04
                                : (data[i].value / top).clamp(0.04, 1.0),
                            child: Grow(
                              axis: Axis.vertical,
                              alignment: Alignment.bottomCenter,
                              index: i,
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 300),
                                decoration: BoxDecoration(
                                  color: i == selected ? activeColor : idle,
                                  borderRadius: BorderRadius.circular(radius),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      if (showLabels) ...[
                        const SizedBox(height: 8),
                        _label(
                          data[i].label,
                          inter(
                            12,
                            16,
                            weight: i == selected
                                ? FontWeight.w600
                                : FontWeight.w400,
                            color: i == selected
                                ? (activeLabelColor ?? ui.text)
                                : (labelColor ?? ui.dim),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _label(String text, TextStyle style) {
    final label = Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.clip,
      softWrap: false,
      style: style,
    );
    return looseLabels
        ? SizedBox(height: 16, child: OverflowBox(maxWidth: 40, child: label))
        : label;
  }
}
