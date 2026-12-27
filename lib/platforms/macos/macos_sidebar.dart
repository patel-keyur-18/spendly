import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/ui/ui.dart';
import '../../features/expenses/widgets/expense_tile.dart' show dayInline;
import 'macos_state.dart';
import 'macos_tab.dart';
import 'macos_window.dart';

/// The plum sidebar. Folds down to its icons, which stay exactly where they
/// were; names then show beside whichever one the pointer is over.
class MacosSidebar extends StatefulWidget {
  const MacosSidebar({
    super.key,
    required this.current,
    required this.folded,
    required this.onSelect,
    required this.onFold,
  });

  final MacosTab current;
  final bool folded;
  final ValueChanged<MacosTab> onSelect;
  final VoidCallback onFold;

  static const inset = 12.0;
  static const foldTime = Duration(milliseconds: 420);
  static const foldCurve = Cubic(0.3, 0, 0.1, 1);
  static double widthOf(bool folded) => folded ? 68 : 220;

  static const itemHeight = 40.0;
  static const _step = itemHeight + 2;

  /// Clears the window's own three buttons, then the name and fold button.
  static const _first = 92.0;
  static const _line = 22.0;

  /// Room under the last item for when it was last synced.
  static const _foot = 62.0;

  /// Where an item sits in a sidebar [height] tall.
  static double topOf(MacosTab tab, double height) => tab.atBottom
      ? height - _foot - (MacosTab.values.length - tab.index) * _step
      : _first +
            tab.index * _step +
            (tab.index > MacosTab.insights.index ? _line : 0);

  @override
  State<MacosSidebar> createState() => _MacosSidebarState();
}

class _MacosSidebarState extends State<MacosSidebar> {
  @override
  void initState() {
    super.initState();
    MacosWindow.folded(widget.folded);
  }

  @override
  void didUpdateWidget(MacosSidebar old) {
    super.didUpdateWidget(old);
    if (old.folded != widget.folded) MacosWindow.folded(widget.folded);
  }

  @override
  void dispose() {
    MacosWindow.folded(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final d = context.calm ? Duration.zero : MacosSidebar.foldTime;
    return AnimatedContainer(
      duration: d,
      curve: MacosSidebar.foldCurve,
      width: MacosSidebar.widthOf(widget.folded),
      decoration: BoxDecoration(
        color: ui.nav,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: MacosSidebar._first,
              child: MacosDragArea(),
            ),
            _head(context, d),
            Positioned(
              left: 22,
              right: 22,
              top: MacosSidebar._first + 3 * MacosSidebar._step + 9,
              height: 1,
              child: const ColoredBox(color: Color(0x1AFFFFFF)),
            ),
            _Highlight(top: MacosSidebar.topOf(widget.current, box.maxHeight)),
            for (final tab in MacosTab.values)
              Positioned(
                left: 10,
                right: 10,
                top: MacosSidebar.topOf(tab, box.maxHeight),
                height: MacosSidebar.itemHeight,
                child: _Item(
                  key: ValueKey(tab),
                  tab: tab,
                  selected: tab == widget.current,
                  folded: widget.folded,
                  onTap: () => widget.onSelect(tab),
                ),
              ),
            Positioned(
              left: 22,
              right: 0,
              bottom: 14,
              child: _Synced(folded: widget.folded),
            ),
          ],
        ),
      ),
    );
  }

  Widget _head(BuildContext context, Duration d) => Positioned(
    left: 10,
    right: 10,
    top: 46,
    height: 36,
    child: Stack(
      children: [
        Positioned(
          left: 14,
          top: 6,
          child: IgnorePointer(
            child: _Fading(
              shown: !widget.folded,
              child: Text(
                'Spendly',
                softWrap: false,
                style: sora(
                  16,
                  24,
                  weight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        AnimatedPositioned(
          duration: d,
          curve: MacosSidebar.foldCurve,
          right: widget.folded ? 4 : 0,
          top: 0,
          child: Squash(
            onTap: widget.onFold,
            label: widget.folded ? 'Open the sidebar' : 'Fold the sidebar',
            focusRadius: 13,
            sx: 0.88,
            sy: 0.84,
            child: SizedBox(
              width: 40,
              height: 36,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: widget.folded ? -1 : 1),
                duration: d,
                curve: MacosSidebar.foldCurve,
                builder: (context, v, child) =>
                    Transform.scale(scaleX: v, child: child),
                child: Icon(
                  Icons.menu_open_rounded,
                  size: 20,
                  color: context.ui.navIcon,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

/// Words that go as the sidebar folds, and come back as it opens.
class _Fading extends StatelessWidget {
  const _Fading({required this.shown, required this.child});

  final bool shown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    excluding: !shown,
    child: AnimatedOpacity(
      opacity: shown ? 1 : 0,
      duration: context.calm
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: child,
    ),
  );
}

class _Item extends StatefulWidget {
  const _Item({
    super.key,
    required this.tab,
    required this.selected,
    required this.folded,
    required this.onTap,
  });

  final MacosTab tab;
  final bool selected;
  final bool folded;
  final VoidCallback onTap;

  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final color = widget.selected
        ? UiPalette.navPlum
        : _over
        ? Colors.white
        : ui.navIcon;
    final d = context.calm ? Duration.zero : const Duration(milliseconds: 220);
    final named = widget.folded && _over;
    return MouseRegion(
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Squash(
              onTap: widget.onTap,
              label: widget.tab.label,
              selected: widget.selected,
              focusRadius: 14,
              lifts: false,
              sx: 0.97,
              sy: 0.9,
              child: ClipRect(
                child: TweenAnimationBuilder<Color?>(
                  tween: ColorTween(end: color),
                  duration: d,
                  builder: (context, color, _) => Stack(
                    children: [
                      Positioned(
                        left: 14,
                        top: 10,
                        child: Icon(widget.tab.icon, size: 20, color: color),
                      ),
                      Positioned(
                        left: 45,
                        top: 10,
                        child: _Fading(
                          shown: !widget.folded,
                          child: Text(
                            widget.tab.label,
                            softWrap: false,
                            style: inter(
                              14,
                              20,
                              weight: FontWeight.w600,
                              color: color,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Its name, beside a folded sidebar.
          Positioned(
            left: 58,
            top: 3,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: AnimatedOpacity(
                  opacity: named ? 1 : 0,
                  duration: d,
                  child: AnimatedScale(
                    scale: named ? 1 : 0.8,
                    alignment: Alignment.centerLeft,
                    duration: named ? d * 1.5 : d,
                    curve: named ? SpringCurve.settle : Curves.easeIn,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: ui.nav,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          cssShadow(
                            const Offset(0, 8),
                            24,
                            const Color(0x4D0A0818),
                          ),
                        ],
                      ),
                      child: Text(
                        widget.tab.label,
                        softWrap: false,
                        style: inter(
                          14,
                          20,
                          weight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The white highlight behind the current page. Its front edge leads and its
/// back edge catches up.
class _Highlight extends StatefulWidget {
  const _Highlight({required this.top});

  final double top;

  @override
  State<_Highlight> createState() => _HighlightState();
}

class _HighlightState extends State<_Highlight>
    with SingleTickerProviderStateMixin {
  late final _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 440),
    value: 1,
  );
  late double _from = widget.top;

  @override
  void didUpdateWidget(_Highlight old) {
    super.didUpdateWidget(old);
    if (old.top == widget.top) return;
    // A window being resized moves the bottom ones along with its edge.
    if (context.calm || (old.top - widget.top).abs() < 30) {
      _c.value = 1;
      return;
    }
    _from = _at(old.top).$1;
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Top and height on the way to [to].
  (double, double) _at(double to) {
    const h = MacosSidebar.itemHeight, turn = 0.42;
    if (_c.value == 1) return (to, h);
    final t = const Cubic(0.35, 0, 0.15, 1).transform(_c.value);
    final by = to - _from;
    // Long trips would otherwise cover everything in between.
    final stretch = math.min(by.abs(), 58.0);
    final middle = _from + by * 0.62;
    final (top, height) = (by > 0 ? middle - stretch : middle, h + stretch);
    double mix(double a, double b, double k) => a + (b - a) * k;
    return t < turn
        ? (mix(_from, top, t / turn), mix(h, height, t / turn))
        : (
            mix(top, to, (t - turn) / (1 - turn)),
            mix(height, h, (t - turn) / (1 - turn)),
          );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _c,
    builder: (context, _) {
      final (top, height) = _at(widget.top);
      return Positioned(
        left: 10,
        right: 10,
        top: top,
        height: height,
        child: const DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
      );
    },
  );
}

/// When this copy was taken. The dot stays while folded.
class _Synced extends ConsumerWidget {
  const _Synced({required this.folded});

  final bool folded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = ref.watch(lastSyncedProvider).value;
    final style = inter(12, 17, color: context.ui.navIcon);
    return MergeSemantics(
      child: SizedBox(
        height: 34,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            AnimatedPositioned(
              duration: context.calm ? Duration.zero : MacosSidebar.foldTime,
              curve: MacosSidebar.foldCurve,
              left: folded ? 8 : 0,
              top: 5,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: at == null
                      ? UiPalette.amberFill
                      : const Color(0xFF4ADE80),
                ),
              ),
            ),
            Positioned(
              left: 17,
              top: 0,
              child: _Fading(
                shown: !folded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      at == null ? 'Not synced yet' : 'Synced ${syncedOn(at)}',
                      softWrap: false,
                      style: style,
                    ),
                    Text('A read-only copy', softWrap: false, style: style),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "today, 9:12 pm", "21 Dec, 9:12 pm".
String syncedOn(DateTime at) => '${dayInline(at)}, ${clock(at)}';

/// "9:12 pm".
String clock(DateTime at) => DateFormat('h:mm a').format(at).toLowerCase();
