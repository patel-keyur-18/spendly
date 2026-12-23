import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'ui_theme.dart';

/// A damped spring as a curve: overshoots, then settles exactly on 1.
class SpringCurve extends Curve {
  const SpringCurve(this.damping, this.frequency);

  final double damping;
  final double frequency;

  /// Lively: buttons and icons after a press.
  static const bounce = SpringCurve(0.3, 17);

  /// Gentle: cards settling, sheets, bars growing.
  static const settle = SpringCurve(0.62, 12);

  @override
  double transformInternal(double t) {
    final wd = frequency * math.sqrt(1 - damping * damping);
    return 1 -
        math.exp(-damping * frequency * t) *
            (math.cos(wd * t) + damping * frequency / wd * math.sin(wd * t));
  }
}

/// A pressable that squashes under the finger and springs back.
///
/// Every button and tappable card in the redesign goes through this one
/// widget, so press feel, reduced motion and screen-reader wiring stay
/// identical everywhere.
class Squash extends StatefulWidget {
  const Squash({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    this.sx = 0.95,
    this.sy = 0.88,
    this.dy = 0,
    this.label,
    this.selected,
    this.toggled,
    this.hint,
    this.longPressHint,
    this.alignment = Alignment.center,
    this.onPressedChanged,
  });

  final Widget child;

  /// Null disables the button.
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Scale at full press, across and down.
  final double sx;
  final double sy;

  /// Extra downward travel, for keys that sink.
  final double dy;

  /// Spoken instead of the visible content when given.
  final String? label;
  final bool? selected;
  final bool? toggled;
  final String? hint;
  final String? longPressHint;
  final Alignment alignment;
  final ValueChanged<bool>? onPressedChanged;

  @override
  State<Squash> createState() => _SquashState();
}

class _SquashState extends State<Squash> with SingleTickerProviderStateMixin {
  static const _down = Duration(milliseconds: 80);
  static const _up = Duration(milliseconds: 600);

  late final AnimationController _c = AnimationController(vsync: this);
  bool _pressing = false;
  bool _releaseQueued = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed && _pressing && _releaseQueued) {
        _release();
      }
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _press() {
    if (widget.onTap == null && widget.onLongPress == null) return;
    widget.onPressedChanged?.call(true);
    if (context.calm) return;
    _releaseQueued = false;
    setState(() => _pressing = true);
    _c.duration = _down;
    _c.forward(from: 0);
  }

  void _lift() {
    widget.onPressedChanged?.call(false);
    if (!_pressing) return;
    // A quick tap still shows the whole squash before springing back.
    if (_c.isCompleted) {
      _release();
    } else {
      _releaseQueued = true;
    }
  }

  void _release() {
    if (!mounted) return;
    setState(() {
      _pressing = false;
      _releaseQueued = false;
    });
    _c.duration = _up;
    _c.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final body = AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        // The tree keeps one shape at rest and in motion: swapping the
        // Transform in and out would throw away the state of whatever is
        // inside, restarting its own animations.
        final p = _c.isDismissed
            ? 0.0
            : _pressing
            ? Curves.easeOut.transform(_c.value)
            : 1 - SpringCurve.bounce.transform(_c.value);
        return Transform(
          alignment: widget.alignment,
          transform: Matrix4.identity()
            ..translateByDouble(0, widget.dy * p, 0, 1)
            ..scaleByDouble(
              1 - (1 - widget.sx) * p,
              1 - (1 - widget.sy) * p,
              1,
              1,
            ),
          child: child,
        );
      },
    );
    return Semantics(
      button: widget.toggled == null,
      toggled: widget.toggled,
      enabled: widget.onTap != null,
      selected: widget.selected,
      label: widget.label,
      hint: widget.hint,
      onLongPressHint: widget.longPressHint,
      excludeSemantics: widget.label != null,
      onTap: widget.label != null ? widget.onTap : null,
      onLongPress: widget.label != null ? widget.onLongPress : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => _press(),
        onTapUp: (_) => _lift(),
        onTapCancel: _lift,
        onTap: widget.onTap,
        onLongPress: widget.onLongPress,
        child: body,
      ),
    );
  }
}

/// Starts the clock that every [Beat] inside it counts from.
class Chain extends StatefulWidget {
  const Chain({super.key, required this.child});

  final Widget child;

  @override
  State<Chain> createState() => _ChainState();
}

class _ChainState extends State<Chain> {
  final _clock = Stopwatch()..start();

  @override
  Widget build(BuildContext context) =>
      _ChainClock(clock: _clock, child: widget.child);
}

class _ChainClock extends InheritedWidget {
  const _ChainClock({required this.clock, required super.child});

  final Stopwatch clock;

  @override
  bool updateShouldNotify(_ChainClock old) => false;
}

/// Holds back every entrance inside it until [ms] after its [Chain] opened, so
/// a screen can open as one chain, each part setting off as the one before it
/// lands. Anything that turns up once that moment has passed enters at once.
class Beat extends InheritedWidget {
  const Beat(this.ms, {super.key, required super.child});

  final int ms;

  /// Milliseconds still to wait. Read once, when an entrance starts.
  static int of(BuildContext context) {
    final ms = context.getInheritedWidgetOfExactType<Beat>()?.ms ?? 0;
    final clock = context.getInheritedWidgetOfExactType<_ChainClock>()?.clock;
    return math.max(0, ms - (clock?.elapsedMilliseconds ?? 0));
  }

  @override
  bool updateShouldNotify(Beat old) => false;
}

/// Tells the tiles of a tab that it was just switched to, and from which side
/// (1: from the right, -1: from the left), so they can follow it in one after
/// the other. [value] changes with every switch.
class ArrivalScope extends InheritedWidget {
  const ArrivalScope({super.key, required this.arrival, required super.child});

  final ValueListenable<({int count, int side})> arrival;

  static ValueListenable<({int count, int side})>? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ArrivalScope>()?.arrival;

  @override
  bool updateShouldNotify(ArrivalScope old) => old.arrival != arrival;
}

/// Entrance: rises, fades and settles, each [index] a beat after the last.
class Rise extends StatefulWidget {
  const Rise({
    super.key,
    this.index = 0,
    this.from = 0.97,
    required this.child,
  });

  final int index;

  /// Scale it grows from.
  final double from;
  final Widget child;

  @override
  State<Rise> createState() => _RiseState();
}

class _RiseState extends State<Rise> with SingleTickerProviderStateMixin {
  late int _delay = 45 * widget.index.clamp(0, 12);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 700 + _delay),
  );
  bool _started = false;
  ValueListenable<({int count, int side})>? _arrival;

  /// Non-zero while following its tab in sideways instead of rising.
  int _side = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final arrival = ArrivalScope.of(context);
    if (arrival != _arrival) {
      _arrival?.removeListener(_arrive);
      _arrival = arrival?..addListener(_arrive);
    }
    if (_started) return;
    _started = true;
    _delay += Beat.of(context);
    _c.duration = Duration(milliseconds: 700 + _delay);
    context.calm ? _c.value = 1 : _c.forward();
  }

  void _arrive() {
    if (!mounted || context.calm) return;
    _side = _arrival!.value.side;
    _c.duration = Duration(milliseconds: 480 + _wait);
    _c.forward(from: 0);
  }

  int get _wait => 26 * widget.index.clamp(0, 12);

  @override
  void dispose() {
    _arrival?.removeListener(_arrive);
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    child: widget.child,
    builder: (context, child) {
      final Offset offset;
      final double opacity, scale;
      if (_side == 0) {
        final t = Interval(
          _delay / (700 + _delay),
          1,
          curve: SpringCurve.settle,
        ).transform(_c.value);
        offset = Offset(0, 22 * (1 - t));
        opacity = t.clamp(0.0, 1.0);
        scale = widget.from + (1 - widget.from) * t;
      } else {
        final t = Interval(
          _wait / (480 + _wait),
          1,
          curve: const Cubic(0.3, 0.7, 0.1, 1),
        ).transform(_c.value);
        offset = Offset(
          _side * (18.0 + 8 * widget.index.clamp(0, 8)) * (1 - t),
          0,
        );
        opacity = t;
        scale = 1;
      }
      return Opacity(
        opacity: opacity,
        child: Transform.translate(
          offset: offset,
          child: Transform.scale(scale: scale, child: child),
        ),
      );
    },
  );
}

/// Grows its child from nothing along one axis: progress bars and chart bars.
class Grow extends StatefulWidget {
  const Grow({
    super.key,
    required this.child,
    this.axis = Axis.horizontal,
    this.alignment = Alignment.centerLeft,
    this.index = 0,
  });

  final Widget child;
  final Axis axis;
  final Alignment alignment;
  final int index;

  @override
  State<Grow> createState() => _GrowState();
}

class _GrowState extends State<Grow> with SingleTickerProviderStateMixin {
  late int _delay = 120 + 40 * widget.index.clamp(0, 30);
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: 950 + _delay),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _delay += Beat.of(context);
    _c.duration = Duration(milliseconds: 950 + _delay);
    context.calm ? _c.value = 1 : _c.forward();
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
      final t = Interval(
        _delay / (950 + _delay),
        1,
        curve: SpringCurve.settle,
      ).transform(_c.value);
      return Transform.scale(
        alignment: widget.alignment,
        scaleX: widget.axis == Axis.horizontal ? math.max(t, 0.0001) : 1,
        scaleY: widget.axis == Axis.vertical ? math.max(t, 0.0001) : 1,
        child: child,
      );
    },
  );
}

/// A one-off squashy pop each time [trigger] changes.
class Pop extends StatefulWidget {
  const Pop({
    super.key,
    required this.trigger,
    required this.child,
    this.amount = 1.08,
  });

  final Object? trigger;
  final Widget child;
  final double amount;

  @override
  State<Pop> createState() => _PopState();
}

class _PopState extends State<Pop> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );

  @override
  void didUpdateWidget(Pop old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !context.calm) _c.forward(from: 0);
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
      if (!_c.isAnimating) return Transform.scale(scale: 1, child: child);
      final t = const Cubic(0.2, 0.8, 0.2, 1).transform(_c.value);
      final k = t < 0.18 ? t / 0.18 : 1 - (t - 0.18) / 0.82;
      final d = (widget.amount - 1) * k;
      return Transform.scale(scaleX: 1 + d, scaleY: 1 - d, child: child);
    },
  );
}

/// Holds a line to its style's height. Sora borrows ₹ from Inter, whose
/// different metrics would otherwise make the line a pixel or two taller.
StrutStyle exactLine(TextStyle s) => StrutStyle(
  fontFamily: s.fontFamily,
  fontSize: s.fontSize,
  height: s.height,
  leadingDistribution: TextLeadingDistribution.even,
  forceStrutHeight: true,
);

/// A fixed figure in a tile: one line, shrinking to fit, exactly as tall as
/// its style says.
class UiFigure extends StatelessWidget {
  const UiFigure(
    this.text, {
    super.key,
    required this.style,
    this.rolls = false,
  });

  final String text;
  final TextStyle style;

  /// Rolls to each new value instead of switching to it.
  final bool rolls;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: rolls
        ? RollingText(text, fromZero: false, style: style)
        : Text(text, maxLines: 1, style: style, strutStyle: exactLine(style)),
  );
}

/// Text whose number counts up when first shown and rolls to each new value.
/// Words around the number (currency signs, "%") stay put.
class RollingText extends StatefulWidget {
  const RollingText(
    this.text, {
    super.key,
    this.style,
    this.fromZero = true,
    this.maxLines = 1,
    this.textAlign,
  });

  final String text;
  final TextStyle? style;

  /// Count up from zero on first build. Off for values that only roll on
  /// change, such as a chart's read-out.
  final bool fromZero;
  final int? maxLines;
  final TextAlign? textAlign;

  @override
  State<RollingText> createState() => _RollingTextState();
}

final _number = RegExp(r'\d[\d,]*(\.\d+)?');

double? _valueIn(String s) {
  final m = _number.firstMatch(s);
  return m == null ? null : double.tryParse(m[0]!.replaceAll(',', ''));
}

/// 1234567 → 12,34,567 (Indian grouping, matching every amount in the app).
String _group(int n) {
  final s = n.toString();
  if (s.length <= 3) return s;
  final head = s.substring(0, s.length - 3);
  final parts = <String>[];
  for (var i = head.length; i > 0; i -= 2) {
    parts.insert(0, head.substring(math.max(0, i - 2), i));
  }
  return '${parts.join(',')},${s.substring(s.length - 3)}';
}

class _RollingTextState extends State<RollingText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  double _from = 0;
  bool _started = false;

  /// Milliseconds the running roll waits before it moves, then takes.
  int _wait = 0, _run = 900;

  void _roll({required int wait, required int run}) {
    _wait = wait;
    _run = run;
    _c.duration = Duration(milliseconds: wait + run);
    _c.forward(from: 0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.fromZero && !context.calm) {
      _roll(wait: Beat.of(context), run: 900);
    }
  }

  @override
  void didUpdateWidget(RollingText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    final was = _valueIn(old.text), now = _valueIn(widget.text);
    if (was == null || now == null || context.calm) {
      _c.value = 1;
      return;
    }
    // Still waiting to begin: it will simply roll to the newer figure.
    if (_c.isAnimating && _progress == 0) return;
    _from = _c.value < 1 ? _from + (was - _from) * _eased : was;
    _roll(wait: 0, run: 600);
  }

  double get _progress =>
      ((_c.value * (_wait + _run) - _wait) / _run).clamp(0.0, 1.0);

  double get _eased => 1 - math.pow(1 - _progress, 4).toDouble();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final to = _valueIn(widget.text);
      var shown = widget.text;
      if (to != null && _c.value < 1) {
        final v = _from + (to - _from) * _eased;
        shown = widget.text.replaceFirst(_number, _group(v.round()));
      }
      return Text(
        shown,
        semanticsLabel: widget.text,
        style: widget.style,
        strutStyle: widget.style == null ? null : exactLine(widget.style!),
        maxLines: widget.maxLines,
        textAlign: widget.textAlign,
        softWrap: widget.maxLines != 1,
        overflow: TextOverflow.fade,
      );
    },
  );
}
