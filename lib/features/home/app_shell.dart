import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/ui/ui.dart';
import '../categories/category_manager_screen.dart';
import '../expenses/quick_add_screen.dart';
import '../profile/profile_screen.dart';
import '../reports/monthly_report_screen.dart';
import 'home_screen.dart';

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

class _AppShellState extends ConsumerState<AppShell> {
  ShellTab _current = ShellTab.home;

  /// Tabs the user has actually opened. [IndexedStack] builds every child
  /// eagerly, which would drag the Reports, Categories and Profile trees —
  /// and their Drift subscriptions — onto the cold-start path for an app that
  /// deliberately defers work off it (see `main.dart`). Unvisited tabs render
  /// as an empty box until first opened; once visited they stay built, which
  /// is the point of the stack.
  final Set<ShellTab> _visited = {ShellTab.home};

  void _select(ShellTab tab) {
    if (tab == _current) return;
    setState(() {
      _current = tab;
      _visited.add(tab);
    });
  }

  Widget _tabView(ShellTab tab) {
    if (!_visited.contains(tab)) return const SizedBox.shrink();
    return switch (tab) {
      ShellTab.home => HomeScreen(
        onOpenReports: () => _select(ShellTab.reports),
        onOpenProfile: () => _select(ShellTab.profile),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      body: IndexedStack(
        index: _current.index,
        children: [
          for (final tab in ShellTab.values)
            // Animations in a tab you can't see would run for nothing.
            TickerMode(enabled: tab == _current, child: _tabView(tab)),
        ],
      ),
      bottomNavigationBar: _FloatingBar(
        current: _current,
        onSelect: _select,
        onAdd: () => openQuickAddScreen(context),
      ),
    );
  }
}

const _tabs = {
  ShellTab.home: ('Home', Icons.home_rounded),
  ShellTab.reports: ('Reports', Icons.bar_chart_rounded),
  ShellTab.categories: ('Categories', Icons.sell_rounded),
  ShellTab.profile: ('Profile', Icons.account_circle_rounded),
};

/// Plum bar with a white highlight that opens up around the current tab, and
/// the add button beside it.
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
                child: LayoutBuilder(builder: _items),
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

  Widget _items(BuildContext context, BoxConstraints box) {
    final (label, _) = _tabs[current]!;
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: inter(14, 20, weight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    var open = text.width.ceilToDouble() + 24 + 7 + 24;
    text.dispose();
    // Keep every tab big enough to hit; drop the word if there is no room.
    // Whole points, so widths passing each other mid-switch never add up to
    // a hair more than the bar.
    var closed = math.min(48.0, ((box.maxWidth - open) / 3).floorToDouble());
    final showLabel = closed >= 38;
    if (!showLabel) {
      open = 56;
      closed = math.min(48.0, ((box.maxWidth - open) / 3).floorToDouble());
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final tab in ShellTab.values)
          _BarItem(
            tab: tab,
            active: tab == current,
            width: tab == current ? open : closed,
            showLabel: showLabel,
            onTap: () => onSelect(tab),
          ),
      ],
    );
  }
}

class _BarItem extends StatelessWidget {
  const _BarItem({
    required this.tab,
    required this.active,
    required this.width,
    required this.showLabel,
    required this.onTap,
  });

  final ShellTab tab;
  final bool active;
  final double width;
  final bool showLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (label, icon) = _tabs[tab]!;
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 420);
    return Squash(
      onTap: onTap,
      label: label,
      selected: active,
      sx: 0.84,
      sy: 0.78,
      child: AnimatedContainer(
        duration: d,
        curve: Curves.easeOutCubic,
        width: width,
        height: 48,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: active ? Colors.white : Colors.white.withValues(alpha: 0),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Pop(
          trigger: active,
          amount: active ? 1.14 : 1,
          child: OverflowBox(
            minWidth: 0,
            maxWidth: double.infinity,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: active ? UiPalette.navPlum : context.ui.navIcon,
                ),
                if (active && showLabel) ...[
                  const SizedBox(width: 7),
                  Text(
                    label,
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: UiPalette.navPlum,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
