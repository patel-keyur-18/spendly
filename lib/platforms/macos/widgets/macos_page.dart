import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../../core/ui/ui.dart';
import '../macos_window.dart';

/// Space between cards.
const macGap = 14.0;

/// The narrowest a page can be before its side-by-side parts stack.
const macWide = 880.0;

/// One page beside the sidebar: a large title, then its cards.
///
/// [fills] pins the title and hands [builder] what is left of the window, for
/// pages whose parts scroll by themselves. Otherwise the page scrolls as one.
class MacPage extends StatelessWidget {
  const MacPage({
    super.key,
    required this.title,
    required this.builder,
    this.over,
    this.trailing,
    this.turn,
    this.fills = false,
  });

  final String title;

  /// A quiet line above the title.
  final String? over;
  final Widget? trailing;

  /// See [Chain.turn].
  final Object? turn;
  final bool fills;

  /// Given the room there is for it.
  final Widget Function(BuildContext context, Size room) builder;

  static const _side = 24.0;
  static const _widest = 1480.0;

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.ui.bg,
    child: Chain(
      turn: turn,
      child: LayoutBuilder(
        builder: (context, box) {
          final width = (box.maxWidth - _side * 2).clamp(0.0, _widest);
          final room = Size(width, box.maxHeight - MacHeader.height);
          final header = MacHeader(
            title: title,
            over: over,
            trailing: trailing,
          );
          final body = Builder(builder: (context) => builder(context, room));
          return fills
              ? Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        header,
                        Expanded(child: body),
                      ],
                    ),
                  ),
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        width: width,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [header, body],
                        ),
                      ),
                    ),
                  ),
                );
        },
      ),
    ),
  );
}

/// The title of a page. The space around it moves the window.
class MacHeader extends StatelessWidget {
  const MacHeader({
    super.key,
    required this.title,
    this.over,
    this.trailing,
    this.leading,
    this.color,
  });

  static const height = 76.0;

  final String title;
  final String? over;
  final Widget? trailing;
  final Widget? leading;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          const Positioned.fill(child: MacosDragArea()),
          Positioned.fill(
            top: 6,
            child: Row(
              children: [
                if (leading != null) ...[leading!, const SizedBox(width: 14)],
                Expanded(
                  child: IgnorePointer(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (over != null)
                          Text(
                            over!,
                            style: inter(13, 18, color: color ?? ui.dim),
                          ),
                        Semantics(
                          header: true,
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: sora(26, 34, color: color ?? ui.text),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 14), trailing!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quiet words at the right of a page's title.
class MacAside extends StatelessWidget {
  const MacAside(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Text(text, style: inter(13, 18, color: context.ui.dim)),
  );
}

/// A heading inside a card or above some tiles.
class MacHeading extends StatelessWidget {
  const MacHeading(this.text, {super.key, this.trailing, this.color});

  final String text;
  final Widget? trailing;
  final Color? color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 28),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: sora(
                  16,
                  24,
                  weight: FontWeight.w600,
                  color: color ?? context.ui.text,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    ),
  );
}

/// An indigo link: "View all".
class MacLink extends StatelessWidget {
  const MacLink(this.label, {super.key, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Squash(
    onTap: onTap,
    label: label,
    focusRadius: 9,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Text(
        label,
        style: inter(
          14,
          20,
          weight: FontWeight.w600,
          color: context.ui.primaryText,
        ),
      ),
    ),
  );
}

/// One thing in a list: icon, name over a detail, amount.
class MacRow extends StatelessWidget {
  const MacRow({
    super.key,
    required this.title,
    this.leading,
    this.subtitle,
    this.subtitleColor,
    this.amount,
    this.amountColor,
    this.detail,
    this.mark,
    this.minHeight = 56,
    this.titleSize = 15,
    this.amountSize = 14,
    this.onTap,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final String? amount;
  final Color? amountColor;

  /// Under the amount.
  final String? detail;

  /// Small icon after the name.
  final Widget? mark;
  final double minHeight;
  final double titleSize;
  final double amountSize;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final row = ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Row(
        children: [
          if (leading != null) ...[leading!, const SizedBox(width: 12)],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: inter(
                          titleSize,
                          20,
                          weight: FontWeight.w600,
                          color: ui.text,
                        ),
                      ),
                    ),
                    if (mark != null) ...[const SizedBox(width: 5), mark!],
                  ],
                ),
                if (subtitle?.isNotEmpty ?? false)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(13, 18, color: subtitleColor ?? ui.dim),
                  ),
              ],
            ),
          ),
          if (amount != null) ...[
            const SizedBox(width: 12),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount!,
                  style: sora(
                    amountSize,
                    20,
                    weight: FontWeight.w600,
                    color: amountColor ?? ui.text,
                  ),
                ),
                if (detail != null)
                  Text(detail!, style: inter(13, 18, color: ui.dim)),
              ],
            ),
          ],
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return Squash(
      onTap: onTap,
      sx: 0.985,
      sy: 0.95,
      focusRadius: 14,
      child: row,
    );
  }
}

/// A name and its value on one line.
class MacFact extends StatelessWidget {
  const MacFact(this.label, this.value, {super.key, this.minHeight = 46});

  final String label;
  final String value;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Text(label, style: inter(14, 20, color: ui.dim)),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A figure that shrinks rather than runs out of its tile, and counts up as
/// its page opens.
class MacFigure extends StatelessWidget {
  const MacFigure(this.text, this.size, {super.key, this.color});

  final String text;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: RollingText(
      text,
      style: sora(
        size,
        (size * 1.3).roundToDouble(),
        color: color ?? context.ui.text,
      ),
    ),
  );
}

/// Nothing to show on a whole page, and where to get something.
class MacEmpty extends StatelessWidget {
  const MacEmpty({
    super.key,
    required this.icon,
    required this.message,
    this.height = 420,
  });

  final IconData icon;
  final String message;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: UiEmpty(icon: icon, message: message),
  );
}

/// Children side by side with the usual gap, all as tall as the tallest; one
/// above the other where there isn't room for that.
///
/// Lays the shorter ones out a second time instead of asking for heights
/// beforehand, which sliders and charts can't answer.
class MacPair extends MultiChildRenderObjectWidget {
  const MacPair({super.key, required super.children});

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderPair();
}

class _PairPlace extends ContainerBoxParentData<RenderBox> {}

class _RenderPair extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PairPlace>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PairPlace> {
  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PairPlace) child.parentData = _PairPlace();
  }

  static const _least = 240.0;

  @override
  void performLayout() {
    final w = (constraints.maxWidth - macGap * (childCount - 1)) / childCount;
    if (w < _least) return _stack();
    var tallest = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      c.layout(BoxConstraints.tightFor(width: w), parentUsesSize: true);
      tallest = math.max(tallest, c.size.height);
    }
    var x = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (c.size.height < tallest) {
        c.layout(
          BoxConstraints(minWidth: w, maxWidth: w, minHeight: tallest),
          parentUsesSize: true,
        );
      }
      (c.parentData! as _PairPlace).offset = Offset(x, 0);
      x += w + macGap;
    }
    size = constraints.constrain(Size(constraints.maxWidth, tallest));
  }

  void _stack() {
    var y = 0.0;
    for (var c = firstChild; c != null; c = childAfter(c)) {
      if (y > 0) y += macGap;
      c.layout(
        BoxConstraints.tightFor(width: constraints.maxWidth),
        parentUsesSize: true,
      );
      (c.parentData! as _PairPlace).offset = Offset(0, y);
      y += c.size.height;
    }
    size = constraints.constrain(Size(constraints.maxWidth, y));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

/// Equal tiles in rows of [across].
class MacGrid extends StatelessWidget {
  const MacGrid({
    super.key,
    required this.across,
    required this.height,
    required this.children,
    this.gap = macGap,
  });

  final int across;
  final double height;
  final double gap;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final w = (box.maxWidth - gap * (across - 1)) / across;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (final c in children)
            // A hair less, so rounding never pushes the last one down.
            SizedBox(key: c.key, width: w - 0.01, height: height, child: c),
        ],
      );
    },
  );
}
