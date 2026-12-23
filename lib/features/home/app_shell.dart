import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import '../categories/category_manager_screen.dart';
import '../expenses/add_route.dart';
import '../expenses/quick_add_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/monthly_report_screen.dart';
import 'home_screen.dart';
import 'landing.dart';

/// The four bottom-bar destinations, in bar order. The add button sits after
/// the last one.
enum ShellTab { home, reports, categories, profile }

/// Root navigation shell: one persistent Scaffold owning the floating bottom
/// bar and the add button, with the four destinations kept alive in an
/// [IndexedStack].
///
/// Replaces push-per-tab navigation, which grew the back stack on every tap
/// (tapping Home → Reports → Home left three routes deep) and discarded each
/// tab's scroll position and filter state on the way out.
class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell>
    with SingleTickerProviderStateMixin {
  ShellTab _current = ShellTab.home;

  /// The tab on its way out, while the switch is running.
  ShellTab? _leaving;

  late final _switch =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 480),
        value: 1,
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(() => _leaving = null);
      });

  final Map<ShellTab, ValueNotifier<({int count, int side})>> _arrivals = {
    for (final t in ShellTab.values) t: ValueNotifier((count: 0, side: 0)),
  };

  /// Tabs the user has actually opened. Building every one eagerly would drag
  /// the Reports, Categories and Profile trees — and their Drift
  /// subscriptions — onto the cold-start path for an app that deliberately
  /// defers work off it (see `main.dart`). Unvisited tabs render as an empty
  /// box until first opened; once visited they stay built.
  final Set<ShellTab> _visited = {ShellTab.home};

  final _landing = ValueNotifier(LandingPhase.none);

  /// Home's Today tile, where a new expense lands.
  final _today = GlobalKey();

  @override
  void dispose() {
    _switch.dispose();
    _landing.dispose();
    for (final a in _arrivals.values) {
      a.dispose();
    }
    super.dispose();
  }

  void _select(ShellTab tab) {
    if (tab == _current) return;
    final side = tab.index > _current.index ? 1 : -1;
    final returning = _visited.contains(tab);
    setState(() {
      _leaving = context.calm ? null : _current;
      _current = tab;
      _visited.add(tab);
    });
    if (context.calm) {
      _switch.value = 1;
      return;
    }
    _switch.forward(from: 0);
    // A tab opened for the first time plays its own entrance instead.
    if (returning) {
      final a = _arrivals[tab]!;
      a.value = (count: a.value.count + 1, side: side);
    }
  }

  /// Where the Today tile is, if it is in full view.
  Rect? _todayRect() {
    final box = _today.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize || !box.attached) return null;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.viewPaddingOf(context);
    return rect.top >= safe.top && rect.bottom <= screen.height - 96
        ? rect
        : null;
  }

  Future<void> _add() async {
    final lands = _current == ShellTab.home && !context.calm;
    if (lands) _landing.value = LandingPhase.held;
    AddedExpense? added;
    try {
      added = await Navigator.of(context).push(
        AddRoute(
          builder: (_) => const QuickAddScreen(),
          canLand: (date) =>
              lands &&
              DateUtils.isSameDay(date, DateTime.now()) &&
              _todayRect() != null,
        ),
      );
      if (added?.button case final from? when mounted) {
        SemanticsService.sendAnnouncement(
          View.of(context),
          added!.message,
          TextDirection.ltr,
        );
        await flyExpense(
          context,
          from: from,
          target: _todayRect,
          category: added.category,
        );
      }
    } finally {
      if (mounted) {
        _landing.value = added == null
            ? LandingPhase.none
            : LandingPhase.landed;
      }
    }
    if (added != null && added.button == null && mounted) {
      showAdded(context, added);
    }
  }

  Widget _tabView(ShellTab tab) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    return switch (tab) {
      ShellTab.home => HomeScreen(
        onOpenReports: () => _select(ShellTab.reports),
        onOpenProfile: () => _select(ShellTab.profile),
        landing: _landing,
        todayKey: _today,
      ),
      // Built on first open, so "this month" is resolved then rather than at
      // app launch.
      ShellTab.reports => MonthlyReportScreen(
        month: DateTime.now(),
        isTab: true,
      ),
      ShellTab.categories => const CategoryManagerScreen(),
      ShellTab.profile => const ProfileScreen(),
    };
  }

  /// One tab, sliding in or out while the switch runs. The wrappers never
  /// change shape, so a tab keeps its scroll position and filters.
  Widget _slot(ShellTab tab) {
    final here = tab == _current;
    final leaving = tab == _leaving;
    return Positioned.fill(
      child: Offstage(
        offstage: !here && !leaving,
        // Animations in a tab you can't see would run for nothing.
        child: TickerMode(
          enabled: here,
          child: IgnorePointer(
            ignoring: !here,
            child: ExcludeSemantics(
              excluding: !here,
              child: AnimatedBuilder(
                animation: _switch,
                builder: (context, child) {
                  var opacity = 1.0, dx = 0.0;
                  final from = _leaving;
                  if (from != null) {
                    final side = _current.index > from.index ? 1 : -1;
                    final ms = _switch.value * 480;
                    if (leaving) {
                      final t = const Cubic(
                        0.4,
                        0,
                        0.8,
                        0.4,
                      ).transform((ms / 260).clamp(0.0, 1.0));
                      opacity = 1 - t;
                      dx = -70.0 * side * t;
                    } else if (here) {
                      opacity = ((ms - 90) / 240).clamp(0.0, 1.0);
                      dx =
                          44.0 *
                          side *
                          (1 -
                              const Cubic(
                                0.3,
                                0.7,
                                0.1,
                                1,
                              ).transform(_switch.value));
                    }
                  }
                  return Opacity(
                    opacity: opacity,
                    child: Transform.translate(
                      offset: Offset(dx, 0),
                      child: child,
                    ),
                  );
                },
                child: RepaintBoundary(
                  child: ArrivalScope(
                    arrival: _arrivals[tab]!,
                    child: _tabView(tab),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: Stack(
        fit: StackFit.expand,
        children: [for (final tab in ShellTab.values) _slot(tab)],
      ),
      bottomNavigationBar: _FromBelow(
        child: _FloatingBar(current: _current, onSelect: _select, onAdd: _add),
      ),
    );
  }
}

/// Brings the bar up as the first screen opens.
class _FromBelow extends StatefulWidget {
  const _FromBelow({required this.child});

  final Widget child;

  @override
  State<_FromBelow> createState() => _FromBelowState();
}

class _FromBelowState extends State<_FromBelow>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 940),
  );
  late final _up = Tween(begin: const Offset(0, 1.4), end: Offset.zero).animate(
    CurvedAnimation(
      parent: _c,
      curve: const Interval(0.255, 1, curve: Cubic(0.3, 0.7, 0.1, 1)),
    ),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    context.calm ? _c.value = 1 : _c.forward();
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

const _tabs = {
  ShellTab.home: ('Home', Icons.home_rounded),
  ShellTab.reports: ('Reports', Icons.bar_chart_rounded),
  ShellTab.categories: ('Categories', Icons.sell_rounded),
  ShellTab.profile: ('Profile', Icons.account_circle_rounded),
};

/// Plum bar with one white highlight that travels to the current tab, and the
/// add button beside it.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({
    required this.current,
    required this.onSelect,
    required this.onAdd,
  });

  final ShellTab current;
  final ValueChanged<ShellTab> onSelect;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final narrow = MediaQuery.sizeOf(context).width < 380;
    final side = narrow ? 12.0 : 16.0;
    final fab = narrow ? 60.0 : 64.0;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: Padding(
        // Clears the home indicator without floating too high above it.
        padding: EdgeInsets.fromLTRB(side, 0, side, math.max(16, safe - 6)),
        child: Row(
          children: [
            Expanded(
              child: Container(
                height: fab,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: ui.nav,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: _Tabs(current: current, onSelect: onSelect),
              ),
            ),
            SizedBox(width: narrow ? 8 : 10),
            Tooltip(
              message: 'Add expense',
              excludeFromSemantics: true,
              child: Squash(
                onTap: onAdd,
                label: 'Add expense',
                sx: 0.86,
                sy: 0.8,
                child: Container(
                  width: fab,
                  height: fab,
                  decoration: BoxDecoration(
                    gradient: UiGradients.button,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      cssShadow(
                        const Offset(0, 8),
                        20,
                        const Color(0x666366F1),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A value easing to its target without ever overshooting. Knows its own
/// speed, so being sent somewhere else half way bends the movement instead of
/// restarting it.
class _Glide {
  _Glide(this.at);

  double at;
  double target = 0;
  double _speed = 0;

  void step(double dt, double rate) {
    final y = at - target;
    final c = _speed + rate * y;
    final fade = math.exp(-rate * dt);
    at = target + (y + c * dt) * fade;
    _speed = (_speed - rate * c * dt) * fade;
  }

  bool get resting => (at - target).abs() < 0.05 && _speed.abs() < 1;

  void finish() {
    at = target;
    _speed = 0;
  }
}

/// The four tabs and the highlight between them.
///
/// The highlight's front edge sets off first and the back edge catches up, so
/// it stretches across whatever lies between. It carries dark copies of the
/// icons, cut off at its own edges, which is what makes each icon change
/// colour exactly where the white passes over it.
class _Tabs extends StatefulWidget {
  const _Tabs({required this.current, required this.onSelect});

  final ShellTab current;
  final ValueChanged<ShellTab> onSelect;

  @override
  State<_Tabs> createState() => _TabsState();
}

class _TabsState extends State<_Tabs> with SingleTickerProviderStateMixin {
  /// How open each tab is, 0 to 1.
  late final List<_Glide> _open = [
    for (final t in ShellTab.values)
      _Glide(t == widget.current ? 1 : 0)..target = t == widget.current ? 1 : 0,
  ];

  /// The highlight's edges, as fractions of the bar. Null until laid out.
  _Glide? _left, _right;
  bool _forward = true;

  late final Ticker _ticker;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
  }

  void _tick(Duration now) {
    // A dropped frame shouldn't make the highlight leap.
    final dt = math.min(0.032, (now - _last).inMicroseconds / 1e6);
    _last = now;
    setState(() {
      for (final g in _open) {
        g.step(dt, 13);
      }
      const lead = 17.0, trail = 9.5;
      _left?.step(dt, _forward ? trail : lead);
      _right?.step(dt, _forward ? lead : trail);
    });
    if (_open.every((g) => (g.at - g.target).abs() < 0.001) &&
        (_left?.resting ?? true) &&
        (_right?.resting ?? true)) {
      for (final g in [..._open, ?_left, ?_right]) {
        g.finish();
      }
      _ticker.stop();
      setState(() {});
    }
  }

  @override
  void didUpdateWidget(_Tabs old) {
    super.didUpdateWidget(old);
    if (old.current == widget.current) return;
    _forward = widget.current.index > old.current.index;
    for (final t in ShellTab.values) {
      _open[t.index].target = t == widget.current ? 1 : 0;
    }
    if (context.calm) {
      for (final g in _open) {
        g.finish();
      }
      // The edges are placed afresh by the next layout.
      _left = _right = null;
      return;
    }
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  double _labelWidth(String label) {
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: inter(14, 20, weight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final width = text.width.ceilToDouble();
    text.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final labels = [
        for (final t in ShellTab.values) _labelWidth(_tabs[t]!.$1),
      ];
      final widest = labels.reduce(math.max) + 24 + 7 + 24;
      // Keep every tab big enough to hit; drop the word if there is no room.
      final showLabel = (box.maxWidth - widest) / 3 >= 38;
      final wide = [for (final l in labels) showLabel ? l + 24 + 7 + 24 : 56.0];

      List<(double, double)> places(List<double> open) {
        final closed = math.min(
          48.0,
          (box.maxWidth - wide[widget.current.index]) / 3,
        );
        final w = [
          for (var i = 0; i < 4; i++) closed + (wide[i] - closed) * open[i],
        ];
        final gap = (box.maxWidth - w.reduce((a, b) => a + b)) / 3;
        var x = 0.0;
        return [
          for (final v in w)
            () {
              final place = (x, v);
              x += v + gap;
              return place;
            }(),
        ];
      }

      final (tx, tw) = places([
        for (final t in ShellTab.values) t == widget.current ? 1 : 0,
      ])[widget.current.index];
      if (_left == null || (!_ticker.isActive && _left!.target != tx)) {
        // First layout, or the bar changed width while standing still.
        _left = _Glide(tx);
        _right = _Glide(tx + tw);
      }
      _left!.target = tx;
      _right!.target = tx + tw;

      final open = [for (final g in _open) g.at.clamp(0.0, 1.0)];
      final at = places(open);
      final left = _left!.at, width = math.max(0.0, _right!.at - _left!.at);
      const height = 48.0;
      final down = (box.maxHeight - height) / 2;

      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (final t in ShellTab.values)
            Positioned(
              left: at[t.index].$1,
              width: at[t.index].$2,
              top: down,
              height: height,
              child: Squash(
                onTap: () => widget.onSelect(t),
                label: _tabs[t]!.$1,
                selected: t == widget.current,
                sx: 0.84,
                sy: 0.78,
                child: Center(
                  child: Icon(
                    _tabs[t]!.$2,
                    size: 24,
                    color: context.ui.navIcon,
                  ),
                ),
              ),
            ),
          Positioned(
            left: left,
            width: width,
            top: down,
            height: height,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      for (final t in ShellTab.values)
                        Positioned(
                          left: at[t.index].$1 - left,
                          width: at[t.index].$2,
                          top: 0,
                          height: height,
                          child: _DarkTab(
                            tab: t,
                            open: open[t.index],
                            labelWidth: showLabel ? labels[t.index] : 0,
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
  );
}

/// The dark copy of a tab, seen only through the highlight.
class _DarkTab extends StatelessWidget {
  const _DarkTab({
    required this.tab,
    required this.open,
    required this.labelWidth,
  });

  final ShellTab tab;
  final double open;
  final double labelWidth;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = _tabs[tab]!;
    return OverflowBox(
      minWidth: 0,
      maxWidth: double.infinity,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 24, color: UiPalette.navPlum),
          if (labelWidth > 0) ...[
            SizedBox(width: 7 * open),
            ClipRect(
              child: SizedBox(
                width: labelWidth * open,
                child: Opacity(
                  opacity: (open * 1.6 - 0.6).clamp(0.0, 1.0),
                  child: Text(
                    label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.visible,
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: UiPalette.navPlum,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
