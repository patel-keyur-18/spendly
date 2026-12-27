import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import 'macos_nav.dart';
import 'macos_sidebar.dart';
import 'macos_state.dart';
import 'macos_tab.dart';
import 'screens/macos_accounts_screen.dart';
import 'screens/macos_budgets_screen.dart';
import 'screens/macos_categories_screen.dart';
import 'screens/macos_events_screen.dart';
import 'screens/macos_goals_screen.dart';
import 'screens/macos_home_screen.dart';
import 'screens/macos_insights_screen.dart';
import 'screens/macos_settings_screen.dart';
import 'screens/macos_sync_screen.dart';
import 'screens/macos_transactions_screen.dart';

/// The Mac app's window: a sidebar that folds, and the page beside it.
///
/// Everything in here only shows things. [MacosTab.sync] is the one place in
/// the whole Mac build that writes to the database, by taking in a backup.
class MacosShell extends ConsumerStatefulWidget {
  const MacosShell({super.key, this.initial = MacosTab.home});

  final MacosTab initial;

  @override
  ConsumerState<MacosShell> createState() => MacosShellState();
}

class MacosShellState extends ConsumerState<MacosShell>
    with TickerProviderStateMixin {
  late MacosTab _current = widget.initial;

  /// The page on its way out, while a switch is running.
  MacosTab? _leaving;

  /// Pages opened so far. They stay as they were left; the rest aren't built,
  /// nor their queries started, until they are needed.
  late final _visited = {widget.initial};

  late final _switch =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 440),
        value: 1,
      )..addStatusListener((s) {
        if (s == AnimationStatus.completed) setState(() => _leaving = null);
      });

  final _arrivals = {
    for (final t in MacosTab.values)
      t: ValueNotifier<({int count, int side})>((count: 0, side: 0)),
  };

  /// A tile growing into a page: over the first part it covers the page, then
  /// it clears.
  late final _grow = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 620),
  );
  static const _covered = 380 / 620;
  Rect _from = Rect.zero;
  Color _color = Colors.transparent;
  VoidCallback? _then;

  final _pane = GlobalKey();

  @override
  void initState() {
    super.initState();
    _grow
      ..addListener(() {
        if (_grow.value >= _covered) _change();
      })
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _grow.value = 0;
      });
  }

  @override
  void dispose() {
    _switch.dispose();
    _grow.dispose();
    for (final a in _arrivals.values) {
      a.dispose();
    }
    super.dispose();
  }

  void _change() {
    final then = _then;
    _then = null;
    then?.call();
  }

  /// What the sidebar and the menu bar do.
  void select(MacosTab tab) {
    if (tab == MacosTab.events) ref.read(openEventProvider.notifier).set(null);
    _show(tab);
  }

  void _show(MacosTab tab, {bool slide = true}) {
    if (tab == _current) return;
    final side = tab.index > _current.index ? 1 : -1;
    final returning = _visited.contains(tab);
    final moves = slide && !context.calm;
    setState(() {
      _leaving = moves ? _current : null;
      _current = tab;
      _visited.add(tab);
    });
    if (!moves) {
      _switch.value = 1;
      return;
    }
    _switch.forward(from: 0);
    // A page opened for the first time plays its own entrance instead.
    if (returning) {
      final a = _arrivals[tab]!;
      a.value = (count: a.value.count + 1, side: side);
    }
  }

  void _goTo(MacosTab tab, {BuildContext? card, Color? color}) {
    if (tab == MacosTab.events) ref.read(openEventProvider.notifier).set(null);
    if (card == null) {
      _show(tab);
    } else {
      _growFrom(card, color!, () => _show(tab, slide: false));
    }
  }

  void _growFrom(BuildContext card, Color color, VoidCallback then) {
    _change(); // One still growing goes straight to where it was going.
    if (context.calm) return then();
    final box = card.findRenderObject()! as RenderBox;
    final pane = _pane.currentContext!.findRenderObject()! as RenderBox;
    setState(() {
      _from = box.localToGlobal(Offset.zero, ancestor: pane) & box.size;
      _color = color;
      _then = then;
    });
    _grow.forward(from: 0);
  }

  Widget _page(MacosTab tab) => switch (tab) {
    MacosTab.home => const MacosHomeScreen(),
    MacosTab.transactions => const MacosTransactionsScreen(),
    MacosTab.insights => const MacosInsightsScreen(),
    MacosTab.budgets => const MacosBudgetsScreen(),
    MacosTab.goals => const MacosGoalsScreen(),
    MacosTab.categories => const MacosCategoriesScreen(),
    MacosTab.events => const MacosEventsScreen(),
    MacosTab.accounts => const MacosAccountsScreen(),
    MacosTab.sync => const MacosSyncScreen(),
    MacosTab.settings => const MacosSettingsScreen(),
  };

  /// One page, sliding in or out while a switch runs. The wrappers keep one
  /// shape, so a page keeps its place and what was picked on it.
  Widget _slot(MacosTab tab) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    final here = tab == _current;
    final leaving = tab == _leaving;
    return Positioned.fill(
      child: Offstage(
        offstage: !here && !leaving,
        // Not a TickerMode: that would also pause what the page's providers
        // bring it, and waking those up half way through a build is an error.
        child: MacosShowing(
          showing: here,
          child: ExcludeFocus(
            excluding: !here,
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
                      final ms = _switch.value * 440;
                      if (leaving) {
                        final t = Curves.easeIn.transform(
                          (ms / 180).clamp(0.0, 1.0),
                        );
                        opacity = 1 - t;
                        dx = -30.0 * side * t;
                      } else if (here) {
                        opacity = ((ms - 90) / 220).clamp(0.0, 1.0);
                        dx =
                            26.0 *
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
                      child: _page(tab),
                    ),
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
    final folded = ref.watch(sidebarFoldedProvider).value ?? false;
    final eventOpen =
        _current == MacosTab.events && ref.watch(openEventProvider) != null;
    return MacosNav(
      goTo: _goTo,
      grow: _growFrom,
      child: CallbackShortcuts(
        bindings: {
          if (eventOpen)
            const SingleActivator(LogicalKeyboardKey.escape): () =>
                ref.read(openEventProvider.notifier).set(null),
        },
        child: Focus(
          autofocus: true,
          // Only there to catch the shortcuts; never shows as focused.
          skipTraversal: true,
          child: Scaffold(
            body: Stack(
              children: [
                AnimatedPositioned(
                  duration: context.calm
                      ? Duration.zero
                      : MacosSidebar.foldTime,
                  curve: MacosSidebar.foldCurve,
                  left: MacosSidebar.inset * 2 + MacosSidebar.widthOf(folded),
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: ClipRect(
                    child: Stack(
                      key: _pane,
                      children: [
                        for (final tab in MacosTab.values) _slot(tab),
                        _Growing(
                          animation: _grow,
                          covered: _covered,
                          from: () => _from,
                          color: () => _color,
                        ),
                      ],
                    ),
                  ),
                ),
                // Last, so the names of a folded sidebar show over the page.
                Positioned(
                  left: MacosSidebar.inset,
                  top: MacosSidebar.inset,
                  bottom: MacosSidebar.inset,
                  child: MacosSidebar(
                    current: _current,
                    folded: folded,
                    onSelect: select,
                    onFold: ref.read(sidebarFoldedProvider.notifier).toggle,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The tile's colour on its way to being the page.
class _Growing extends StatelessWidget {
  const _Growing({
    required this.animation,
    required this.covered,
    required this.from,
    required this.color,
  });

  final Animation<double> animation;
  final double covered;
  final Rect Function() from;
  final Color Function() color;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: LayoutBuilder(
      builder: (context, box) => AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final v = animation.value;
          if (v == 0) return const SizedBox.shrink();
          final t = const Cubic(
            0.3,
            0,
            0.1,
            1,
          ).transform((v / covered).clamp(0.0, 1.0));
          final rect = Rect.lerp(from(), Offset.zero & box.biggest, t)!;
          final clearing = ((v - covered) / (1 - covered)).clamp(0.0, 1.0);
          final bg = context.ui.bg;
          return AbsorbPointer(
            child: Stack(
              children: [
                Positioned.fromRect(
                  rect: rect,
                  child: Opacity(
                    opacity: 1 - clearing,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          Color.alphaBlend(color(), bg),
                          bg,
                          const Interval(0.55, 1).transform(t),
                        ),
                        borderRadius: BorderRadius.circular(24 * (1 - t)),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
