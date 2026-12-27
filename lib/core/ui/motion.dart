import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// Marks an app used with a mouse and a keyboard. Everything pressable inside
/// answers to the pointer passing over it, and to Tab, Enter and Space.
///
/// The phone app has none of these above it, so nothing there changes.
class UiDesktop extends InheritedWidget {
  const UiDesktop({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<UiDesktop>() != null;

  @override
  bool updateShouldNotify(UiDesktop old) => false;
}

/// Pointer, keyboard focus and a focus ring for one pressable thing.
class UiFocusable extends StatefulWidget {
  const UiFocusable({
    super.key,
    required this.onTap,
    required this.child,
    this.radius = 18,
    this.lifts = true,
  });

  /// Null while it can't be pressed.
  final VoidCallback? onTap;

  /// Corners of the ring shown while it has the keyboard's focus.
  final double radius;

  /// Grows a touch under the pointer.
  final bool lifts;
  final Widget child;

  @override
  State<UiFocusable> createState() => _UiFocusableState();
}

class _UiFocusableState extends State<UiFocusable> {
  bool _over = false, _focused = false;

  @override
  Widget build(BuildContext context) => FocusableActionDetector(
    enabled: widget.onTap != null,
    mouseCursor: SystemMouseCursors.click,
    shortcuts: const {
      SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
      SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
    },
    actions: {
      ActivateIntent: CallbackAction<ActivateIntent>(
        onInvoke: (_) => widget.onTap?.call(),
      ),
    },
    onShowHoverHighlight: (v) => setState(() => _over = v),
    onShowFocusHighlight: (v) => setState(() => _focused = v),
    child: AnimatedScale(
      scale: _over && widget.lifts && !context.calm ? 1.012 : 1,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(widget.radius),
          border: _focused
              ? Border.all(color: UiPalette.primary, width: 2.5)
              : null,
        ),
        child: widget.child,
      ),
    ),
  );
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
    this.focusRadius = 18,
    this.lifts = true,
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

  /// See [UiFocusable]; only under a [UiDesktop].
  final double focusRadius;
  final bool lifts;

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
    final button = Semantics(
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
    if (!UiDesktop.of(context)) return button;
    return UiFocusable(
      onTap: widget.onTap == null
          ? null
          : () {
              _press();
              _lift();
              widget.onTap!();
            },
      radius: widget.focusRadius,
      lifts: widget.lifts,
      child: button,
    );
  }
}

/// Opens everything inside it as one move: starts the clock that every
/// entrance ([Rise], [Grow], rings, figures) and [Beat] counts from.
///
/// Once [opening] has passed the page is open, and whatever is built after
/// that is simply there. Scrolling back up must not play it all again.
class Chain extends StatefulWidget {
  const Chain({super.key, this.turn, required this.child});

  /// What the page is showing: a month, a range. When it changes the clock
  /// starts over, so whatever is new for it comes in the same way.
  final Object? turn;
  final Widget child;

  static const opening = Duration(milliseconds: 1500);

  /// How long ago the chain [context] is in began; zero outside of one.
  static int _elapsed(BuildContext context) =>
      context
          .getInheritedWidgetOfExactType<_ChainClock>()
          ?.clock
          .elapsedMilliseconds ??
      0;

  /// Whether it is too late for an entrance here.
  static bool isOpen(BuildContext context) =>
      _elapsed(context) > opening.inMilliseconds;

  @override
  State<Chain> createState() => _ChainState();
}

class _ChainState extends State<Chain> {
  final _clock = Stopwatch();

  @override
  void initState() {
    super.initState();
    _begin();
  }

  @override
  void didUpdateWidget(Chain old) {
    super.didUpdateWidget(old);
    if (old.turn != widget.turn) _begin();
  }

  /// Counts from when the page first shows, not from when it started being
  /// built: on a slow phone that alone would use up the waits, and everything
  /// would come in at once.
  void _begin() {
    _clock
      ..stop()
      ..reset();
    WidgetsBinding.instance.addPostFrameCallback((_) => _clock.start());
  }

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

  /// Milliseconds still to wait for something whose own place in line is
  /// [own]. Read once, when an entrance starts.
  static int wait(BuildContext context, [int own = 0]) {
    final ms = context.getInheritedWidgetOfExactType<Beat>()?.ms ?? 0;
    return math.max(0, ms + own - Chain._elapsed(context));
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
    this.late = false,
    required this.child,
  }) : _yields = false;

  /// For a page that lines its children up by itself: steps aside for any
  /// [Rise] further in, so nothing comes in twice.
  const Rise.step({super.key, this.index = 0, required this.child})
    : from = 0.97,
      late = false,
      _yields = true;

  final int index;

  /// Scale it grows from.
  final double from;

  /// Comes in even once the page is open: something new, not something
  /// scrolled back to.
  final bool late;
  final bool _yields;
  final Widget child;

  @override
  State<Rise> createState() => _RiseState();
}

/// Lets a [Rise] tell the page's own step around it that it isn't needed.
class _Step extends InheritedWidget {
  const _Step({required this.claim, required super.child});

  final VoidCallback claim;

  @override
  bool updateShouldNotify(_Step old) => false;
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

  /// Something further in does the moving.
  bool _aside = false;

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
    context.getInheritedWidgetOfExactType<_Step>()?.claim();
    _delay = Beat.wait(context, _delay);
    _c.duration = Duration(milliseconds: 700 + _delay);
    context.calm || (!widget.late && Chain.isOpen(context))
        ? _c.value = 1
        : _c.forward();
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
    child: widget._yields
        ? _Step(
            claim: () {
              // Only before the first frame it would have shown in.
              if (_c.value == 0) _aside = true;
            },
            child: widget.child,
          )
        : widget.child,
    builder: (context, child) {
      final Offset offset;
      final double opacity, scale;
      if (_aside) {
        offset = Offset.zero;
        opacity = scale = 1;
      } else if (_side == 0) {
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
    _delay = Beat.wait(context, _delay);
    _c.duration = Duration(milliseconds: 950 + _delay);
    context.calm || Chain.isOpen(context) ? _c.value = 1 : _c.forward();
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

/// A figure in a tile: one line, shrinking to fit, exactly as tall as its
/// style says. Rolls to each new value.
class UiFigure extends StatelessWidget {
  const UiFigure(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: RollingText(text, fromZero: false, style: style),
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
    if (widget.fromZero && !context.calm && !Chain.isOpen(context)) {
      _roll(wait: Beat.wait(context), run: 900);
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

/// Comes up from under the screen's edge as the page opens: footers, and the
/// tab bar.
class FromBelow extends StatefulWidget {
  const FromBelow({super.key, this.after = 0, required this.child});

  /// Milliseconds to hold back.
  final int after;
  final Widget child;

  @override
  State<FromBelow> createState() => _FromBelowState();
}

class _FromBelowState extends State<FromBelow>
    with SingleTickerProviderStateMixin {
  static const _run = 700;
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: _run + widget.after),
  );
  late final Animation<Offset> _up =
      Tween(begin: const Offset(0, 1.4), end: Offset.zero).animate(
        CurvedAnimation(
          parent: _c,
          curve: Interval(
            widget.after / (_run + widget.after),
            1,
            curve: const Cubic(0.3, 0.7, 0.1, 1),
          ),
        ),
      );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    // Back again after the keyboard, say, rather than opening.
    context.calm || Chain.isOpen(context) ? _c.value = 1 : _c.forward();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      SlideTransition(position: _up, child: widget.child);
}

/// A heading that slides over when it changes, from the side it was reached
/// from: a later month comes in from the right. [order] is anything that says
/// which comes first.
class SlideText extends StatefulWidget {
  const SlideText(this.text, {super.key, required this.order, this.style});

  final String text;
  final Comparable<Object?> order;
  final TextStyle? style;

  @override
  State<SlideText> createState() => _SlideTextState();
}

class _SlideTextState extends State<SlideText> {
  int _side = 1;

  @override
  void didUpdateWidget(SlideText old) {
    super.didUpdateWidget(old);
    if (old.text == widget.text) return;
    _side = old.order.runtimeType == widget.order.runtimeType
        ? widget.order.compareTo(old.order) < 0
              ? -1
              : 1
        : 1;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: context.calm ? Duration.zero : const Duration(milliseconds: 460),
    switchInCurve: const Cubic(0.2, 0.8, 0.2, 1),
    layoutBuilder: (now, _) => now ?? const SizedBox(),
    transitionBuilder: (child, t) => FadeTransition(
      opacity: t,
      child: AnimatedBuilder(
        animation: t,
        child: child,
        builder: (context, child) => Transform.translate(
          offset: Offset(28.0 * _side * (1 - t.value), 0),
          child: child,
        ),
      ),
    ),
    child: Text(
      widget.text,
      key: ValueKey(widget.text),
      style: widget.style,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    ),
  );
}

/// A share of the space that moves to its new size when it changes.
class SmoothFraction extends StatelessWidget {
  const SmoothFraction({
    super.key,
    this.width = 1,
    this.height = 1,
    this.alignment = Alignment.center,
    this.child,
  });

  final double width;
  final double height;
  final Alignment alignment;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<Offset>(
    tween: Tween(end: Offset(width, height)),
    duration: context.calm ? Duration.zero : const Duration(milliseconds: 620),
    curve: Curves.easeOutCubic,
    child: child,
    builder: (context, v, child) => FractionallySizedBox(
      widthFactor: v.dx,
      heightFactor: v.dy,
      alignment: alignment,
      child: child,
    ),
  );
}

/// Keeps showing the last thing that was [ready] while the next one loads, so
/// changing a month or a range moves from one to the other instead of blinking
/// through a spinner. Before anything was ready it shows [child] as it is.
class UiHold extends StatefulWidget {
  const UiHold({super.key, required this.ready, required this.child});

  final bool ready;
  final Widget child;

  @override
  State<UiHold> createState() => _UiHoldState();
}

class _UiHoldState extends State<UiHold> {
  Widget? _last;

  @override
  Widget build(BuildContext context) {
    if (widget.ready) _last = widget.child;
    return IgnorePointer(
      // What is still up belongs to what was left behind.
      ignoring: !widget.ready && _last != null,
      child: _last ?? widget.child,
    );
  }
}
