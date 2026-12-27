import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'category_icons.dart';
import 'controls.dart';
import 'live_rows.dart';
import 'motion.dart';
import 'ui_theme.dart';

/// White (or dark) rounded card.
class UiCard extends StatelessWidget {
  const UiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 26,
    this.onTap,
    this.label,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final String? label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? ui.card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: color == null ? ui.cardShadow : null,
        border: color == null ? ui.cardBorder : null,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return Squash(onTap: onTap, label: label, sx: 0.97, sy: 0.93, child: card);
  }
}

/// Rounded square holding an icon, tinted or solid.
class UiIconBox extends StatelessWidget {
  const UiIconBox(
    this.icon,
    this.color, {
    super.key,
    this.size = 44,
    this.radius = 14,
    this.solid = false,
    this.iconSize,
  }) : emoji = null;

  /// A category's drawn icon in its own colour.
  const UiIconBox.category(
    String this.emoji,
    this.color, {
    super.key,
    this.size = 44,
    this.radius = 14,
    this.solid = false,
    this.iconSize,
  }) : icon = null;

  final IconData? icon;
  final String? emoji;
  final Color color;
  final double size;
  final double radius;
  final bool solid;
  final double? iconSize;

  @override
  Widget build(BuildContext context) {
    final s = iconSize ?? (size * 0.5).roundToDouble();
    final c = solid ? onSolid(color) : context.ui.icon(color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: solid ? color : tint(color),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: icon != null
          ? Icon(icon, size: s, color: c)
          : CategoryIcon(emoji!, size: s, color: c),
    );
  }
}

/// White, or plum on the few swatches too light for white.
Color onSolid(Color c) =>
    c.computeLuminance() > 0.55 ? UiPalette.navPlum : Colors.white;

/// List row: leading box, title over subtitle, amount over detail.
class UiRow extends StatelessWidget {
  const UiRow({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    this.subtitleColor,
    this.titleTrailing,
    this.amount,
    this.amountColor,
    this.detail,
    this.detailColor,
    this.trailing,
    this.minHeight = 64,
    this.titleSize = 15,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;

  /// Small mark right after the title, such as a receipt.
  final Widget? titleTrailing;
  final String? amount;
  final Color? amountColor;
  final String? detail;
  final Color? detailColor;
  final Widget? trailing;
  final double minHeight;
  final double titleSize;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return ConstrainedBox(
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
                    if (titleTrailing != null) ...[
                      const SizedBox(width: 5),
                      titleTrailing!,
                    ],
                  ],
                ),
                if (subtitle != null && subtitle!.isNotEmpty)
                  Text(
                    subtitle!,
                    maxLines: 2,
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
                    15,
                    20,
                    weight: FontWeight.w600,
                    color: amountColor ?? ui.text,
                  ),
                ),
                if (detail != null)
                  Text(
                    detail!,
                    style: inter(13, 18, color: detailColor ?? ui.dim),
                  ),
              ],
            ),
          ],
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}

/// Rows in a column with hairlines between them.
///
/// Rows with keys make room for a new one among them.
class UiDivided extends StatelessWidget {
  const UiDivided({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final line = Border(top: BorderSide(color: context.ui.line));
    final rows = [
      for (final (i, child) in children.indexed)
        i == 0 && _ownKey(child) == null
            ? child
            : DecoratedBox(
                key: _ownKey(child),
                decoration: BoxDecoration(border: i == 0 ? null : line),
                child: Padding(
                  padding: EdgeInsets.only(top: i == 0 ? 0 : 1),
                  child: child,
                ),
              ),
    ];
    return children.isNotEmpty && children.every((c) => _ownKey(c) != null)
        ? UiLiveRows(rows: rows)
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rows,
          );
  }
}

/// Section title with an optional link on the right.
class UiSection extends StatelessWidget {
  const UiSection(
    this.title, {
    super.key,
    this.action,
    this.onAction,
    this.trailing,
    this.size = 17,
    this.top = 14,
    this.inset = 4,
    this.bottom = 2,
  });

  final String title;
  final String? action;
  final VoidCallback? onAction;
  final Widget? trailing;
  final double size;
  final double top;
  final double inset;
  final double bottom;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Padding(
      padding: EdgeInsets.fromLTRB(inset, top, inset, bottom),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  style: sora(
                    size,
                    24,
                    weight: FontWeight.w600,
                    color: ui.text,
                  ),
                ),
              ),
            ),
            if (action != null)
              Squash(
                onTap: onAction,
                label: action,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    action!,
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: ui.primaryText,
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
}

/// Header of a pushed screen: back button, title, actions.
class UiTopBar extends StatelessWidget {
  const UiTopBar({
    super.key,
    required this.title,
    this.actions = const [],
    this.close = false,
    this.onBack,
    this.onColor = false,
    this.back = true,
  });

  final String title;
  final List<Widget> actions;

  /// Cross instead of an arrow, for screens you cancel out of.
  final bool close;
  final VoidCallback? onBack;

  /// Sits on a coloured header: white text and see-through buttons.
  final bool onColor;

  /// Off on the four main tabs, which use the large title.
  final bool back;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final fg = onColor ? Colors.white : ui.text;
    return Container(
      constraints: const BoxConstraints(minHeight: 76),
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          if (back) ...[
            UiIconButton(
              icon: close ? Icons.close_rounded : Icons.arrow_back_rounded,
              label: close ? 'Close' : 'Back',
              background: onColor ? glassOnColor : null,
              color: fg,
              onTap: onBack ?? () => Navigator.of(context).maybePop(),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: back
                    ? sora(18, 24, weight: FontWeight.w600, color: fg)
                    : sora(27, 34, color: fg),
              ),
            ),
          ),
          for (final a in actions) ...[const SizedBox(width: 8), a],
        ],
      ),
    );
  }
}

/// See-through white used for buttons on coloured headers.
const glassOnColor = Color(0x2EFFFFFF);

/// A pushed screen: safe area, [UiTopBar], scrolling body.
class UiPage extends StatelessWidget {
  const UiPage({
    super.key,
    required this.title,
    required this.children,
    this.actions = const [],
    this.back = true,
    this.close = false,
    this.white = false,
    this.gutter,
    this.bottom = 24,
    this.controller,
    this.footer,
    this.turn,
  });

  final String title;
  final List<Widget> actions;
  final List<Widget> children;

  /// See [Chain.turn].
  final Object? turn;
  final bool back;
  final bool close;

  /// Card-coloured background, the "clean" screens.
  final bool white;
  final double? gutter;
  final double bottom;
  final ScrollController? controller;

  /// Pinned under the scrolling part.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final g = gutter ?? (white ? 22 : uiGutter);
    final pad = MediaQuery.paddingOf(context);
    final list = ListView(
      controller: controller,
      padding: EdgeInsets.fromLTRB(
        g,
        pad.top,
        g,
        bottom + (footer == null ? pad.bottom : 0),
      ),
      children: [
        UiTopBar(title: title, actions: actions, back: back, close: close),
        ...inLine(children),
      ],
    );
    return Scaffold(
      backgroundColor: white ? ui.card : ui.bg,
      body: Chain(
        turn: turn,
        child: footer == null
            ? list
            : Column(
                children: [
                  Expanded(child: list),
                  FromBelow(
                    child: SafeArea(
                      top: false,
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(g, 8, g, 16),
                        child: footer,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// A key that can be shared with a wrapper: one that only means something among
/// siblings.
Key? _ownKey(Widget child) => child.key is GlobalKey ? null : child.key;

/// [children] coming in one after another as their page opens. Gaps don't take
/// a turn, and anything flexible keeps filling its space.
List<Widget> inLine(List<Widget> children, {int from = 0}) {
  var i = from;
  return [
    for (final child in children)
      switch (child) {
        SizedBox(child: null) || Spacer() => child,
        Flexible() => Flexible(
          key: _ownKey(child),
          flex: child.flex,
          fit: child.fit,
          child: Rise.step(index: i++, child: child.child),
        ),
        _ => Rise.step(key: _ownKey(child), index: i++, child: child),
      },
  ];
}

/// A pushed screen whose body is one state: loading, empty or failed.
class UiStatePage extends StatelessWidget {
  const UiStatePage({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.back = true,
    this.white = false,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final bool back;
  final bool white;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: white ? context.ui.card : context.ui.bg,
    body: SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: white ? 22 : uiGutter),
        child: Column(
          children: [
            UiTopBar(title: title, actions: actions, back: back),
            Expanded(child: child),
          ],
        ),
      ),
    ),
  );
}

class UiLoading extends StatelessWidget {
  const UiLoading({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: 'Loading',
      child: const SizedBox(
        width: 30,
        height: 30,
        child: CircularProgressIndicator(
          strokeWidth: 3.5,
          strokeCap: StrokeCap.round,
          color: UiPalette.primary,
        ),
      ),
    ),
  );
}

/// Nothing here yet: icon, a plain sentence, and what to do about it.
class UiEmpty extends StatelessWidget {
  const UiEmpty({
    super.key,
    required this.icon,
    required this.message,
    this.color = UiPalette.primary,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final Color color;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Rise(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            UiIconBox(icon, color, size: 84, radius: 30, iconSize: 40),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 280),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: inter(15, 22, color: context.ui.dim),
              ),
            ),
            if (action != null) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: 220,
                child: UiCta(label: action!, onTap: onAction, height: 52),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

class UiError extends StatelessWidget {
  const UiError({super.key, required this.message, this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => UiEmpty(
    icon: Icons.error_outline_rounded,
    color: UiPalette.redFill,
    message: message,
    action: onRetry == null ? null : 'Try again',
    onAction: onRetry,
  );
}

@visibleForTesting
const uiSheetFillerKey = ValueKey('sheet-filler');

/// Bottom sheet with a grab handle and a springy rise.
Future<T?> showUiSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  String? title,
  Widget? titleTrailing,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: const Color(0x800A0818),
    sheetAnimationStyle: context.calm
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 520),
            reverseDuration: Duration(milliseconds: 260),
            curve: SpringCurve.settle,
            reverseCurve: Curves.easeIn,
          ),
    builder: (sheetContext) {
      final ui = sheetContext.ui;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          // The spring lifts the sheet a little past its place; this keeps
          // the page from showing underneath while it does.
          Positioned(
            key: uiSheetFillerKey,
            left: 0,
            right: 0,
            bottom: -80,
            height: 81,
            child: ColoredBox(color: ui.card),
          ),
          Material(
            color: ui.card,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
            clipBehavior: Clip.antiAlias,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  14 + MediaQuery.viewInsetsOf(sheetContext).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 5,
                        decoration: BoxDecoration(
                          color: ui.line,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (title != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Semantics(
                              header: true,
                              child: Text(
                                title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: sora(
                                  20,
                                  28,
                                  weight: FontWeight.w600,
                                  color: ui.text,
                                ),
                              ),
                            ),
                          ),
                          ?titleTrailing,
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    Flexible(child: Builder(builder: builder)),
                  ],
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

/// One tappable option in a sheet: icon box, name, and a tick when chosen.
class UiOption extends StatelessWidget {
  const UiOption({
    super.key,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.icon,
    this.color = UiPalette.primary,
    this.leading,
    this.selected = false,
    this.danger = false,
    this.trailing,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color color;
  final Widget? leading;
  final bool selected;
  final bool danger;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final tone = danger ? UiPalette.redFill : color;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Squash(
        onTap: onTap,
        selected: selected,
        label: subtitle == null ? title : '$title, $subtitle',
        sx: 0.97,
        sy: 0.92,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.fromLTRB(12, 8, 14, 8),
          decoration: BoxDecoration(
            color: ui.fill,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? UiPalette.primary : Colors.transparent,
              width: 2.5,
            ),
          ),
          child: Row(
            children: [
              if (leading != null)
                leading!
              else if (icon != null)
                UiIconBox(icon!, tone, radius: 15),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: inter(
                        15,
                        20,
                        weight: FontWeight.w600,
                        color: danger ? ui.red : ui.text,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: inter(13, 18, color: ui.dim),
                      ),
                  ],
                ),
              ),
              ?trailing,
              if (selected)
                const Icon(
                  Icons.check_circle_rounded,
                  size: 22,
                  color: UiPalette.primary,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The small "More" popup: grows out of the button that opened it, scrolls
/// inside, and closes when something is chosen. [bottom] is its distance from
/// the bottom edge on an 844-point-tall phone.
Future<T?> showUiPopup<T>(
  BuildContext context, {
  required BuildContext anchor,
  required String title,
  required WidgetBuilder builder,
  double? height,
  Widget? footer,
  double? bottom,
  double width = 420,
  EdgeInsets padding = const EdgeInsets.fromLTRB(16, 8, 16, 26),
}) {
  final box = anchor.findRenderObject()! as RenderBox;
  final center = box.localToGlobal(box.size.center(Offset.zero));
  return showUiOverlay<T>(
    context,
    open: const Duration(milliseconds: 520),
    close: const Duration(milliseconds: 130),
    motion: (context, v, leaving, child) {
      final screen = MediaQuery.sizeOf(context);
      // On the way out it only fades and gives a little, in one quick move,
      // rather than shrinking all the way back.
      final t = leaving ? 0.86 + 0.14 * v : SpringCurve.settle.transform(v);
      // Grows from the button's side, which reads as coming out of it.
      final pivot = Alignment(
        (center.dx / screen.width * 2 - 1).clamp(-1, 1),
        (center.dy / screen.height * 2 - 1).clamp(-1, 1),
      );
      return Opacity(
        opacity: (leaving ? v : v * 4).clamp(0.0, 1.0),
        child: Transform(
          alignment: pivot,
          transform: Matrix4.diagonal3Values(0.25 + 0.75 * t, 0.2 + 0.8 * t, 1),
          child: child,
        ),
      );
    },
    page: (context) => _UiPopup(
      center: center,
      bottom: bottom,
      title: title,
      width: width,
      height: height,
      padding: padding,
      footer: footer,
      child: Builder(builder: builder),
    ),
  );
}

/// How an overlay moves: [t] runs 0 to 1 as it comes, and 1 to 0 as it leaves.
typedef OverlayMotion =
    Widget Function(BuildContext context, double t, bool leaving, Widget child);

/// Shows [page] over a dimmed screen, leaving quicker than it came: what was
/// chosen is what matters by then, and the dimmed screen can't be used until
/// it has gone.
Future<T?> showUiOverlay<T>(
  BuildContext context, {
  required WidgetBuilder page,
  required Duration open,
  required Duration close,
  required OverlayMotion motion,
}) {
  final calm = context.calm;
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push<T>(
    _OverlayRoute<T>(
      open: calm ? Duration.zero : open,
      close: calm ? Duration.zero : close,
      motion: motion,
      pageBuilder: (context, _, _) => themes.wrap(Builder(builder: page)),
    ),
  );
}

class _OverlayRoute<T> extends RawDialogRoute<T> {
  _OverlayRoute({
    required this.open,
    required this.close,
    required this.motion,
    required super.pageBuilder,
  }) : super(barrierLabel: 'Close', barrierColor: const Color(0x800A0818));

  final Duration open;
  final Duration close;
  final OverlayMotion motion;

  /// How far in it was when it was told to go, so one closed while still
  /// opening leaves from there instead of jumping.
  double _from = 1;

  @override
  bool didPop(T? result) {
    _from = math.max(0.01, controller!.value);
    return super.didPop(result);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => AnimatedBuilder(
    animation: animation,
    child: child,
    builder: (context, child) {
      final leaving = animation.status == AnimationStatus.reverse;
      return motion(
        context,
        leaving ? (animation.value / _from).clamp(0.0, 1.0) : animation.value,
        leaving,
        child!,
      );
    },
  );

  @override
  Duration get transitionDuration => open;

  @override
  Duration get reverseTransitionDuration => close;
}

class _UiPopup extends StatelessWidget {
  const _UiPopup({
    required this.center,
    required this.bottom,
    required this.title,
    required this.child,
    required this.padding,
    required this.width,
    this.height,
    this.footer,
  });

  final Offset center;
  final double? bottom;
  final String title;
  final double width;
  final double? height;
  final EdgeInsets padding;
  final Widget child;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final safe = MediaQuery.paddingOf(context);
    return CustomSingleChildLayout(
      delegate: _PopupPlacement(
        center,
        bottom,
        safe,
        width,
        height,
        beside: UiDesktop.of(context),
      ),
      child: Material(
        color: ui.popup,
        elevation: 0,
        borderRadius: BorderRadius.circular(30),
        clipBehavior: Clip.antiAlias,
        shadowColor: Colors.transparent,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: ui.line),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: sora(
                            17,
                            24,
                            weight: FontWeight.w600,
                            color: ui.text,
                          ),
                        ),
                      ),
                    ),
                    UiIconButton(
                      icon: Icons.close_rounded,
                      label: 'Close',
                      background: ui.popupFill,
                      onTap: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: const [
                      Color(0x00000000),
                      Color(0xFF000000),
                      Color(0xFF000000),
                      Color(0x00000000),
                    ],
                    stops: [
                      0,
                      (10 / r.height).clamp(0, 0.5),
                      (1 - (footer == null ? 34 : 14) / r.height).clamp(0.5, 1),
                      1,
                    ],
                  ).createShader(r),
                  child: SingleChildScrollView(padding: padding, child: child),
                ),
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PopupPlacement extends SingleChildLayoutDelegate {
  _PopupPlacement(
    this.center,
    this.bottom,
    this.safe,
    this.width,
    this.height, {
    required this.beside,
  });

  final Offset center;
  final double? bottom;
  final EdgeInsets safe;
  final double width;
  final double? height;

  /// Right under its button, as a menu would be, rather than across the
  /// middle of a phone.
  final bool beside;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) {
    final room = c.maxHeight - safe.vertical - 24;
    final max = height == null ? room : height!.clamp(0.0, room);
    return BoxConstraints(
      minWidth: (c.maxWidth - 40).clamp(0, width),
      maxWidth: (c.maxWidth - 40).clamp(0, width),
      maxHeight: max,
    );
  }

  @override
  Offset getPositionForChild(Size size, Size child) {
    if (beside) {
      return Offset(
        (center.dx - child.width * 0.7).clamp(
          12,
          size.width - 12 - child.width,
        ),
        (center.dy + 30).clamp(12, size.height - 12 - child.height),
      );
    }
    // Where the design puts it, else over its button, a little above centre;
    // always kept on screen.
    final wanted = bottom != null
        ? size.height * (1 - bottom! / 844) - child.height
        : center.dy - child.height * 0.68;
    final top = wanted.clamp(
      safe.top + 12,
      size.height - safe.bottom - 12 - child.height,
    );
    return Offset((size.width - child.width) / 2, top);
  }

  @override
  bool shouldRelayout(_PopupPlacement old) =>
      old.center != center ||
      old.bottom != bottom ||
      old.width != width ||
      old.safe != safe ||
      old.height != height;
}

/// The "More" pill that ends a folded row or grid.
class UiMore extends StatelessWidget {
  const UiMore({
    super.key,
    required this.label,
    required this.onTap,
    this.width,
    this.height = 44,
    this.radius = 16,
    this.color,
  });

  /// Spoken name, e.g. "More icons".
  final String label;

  /// Receives this button's own context, to anchor [showUiPopup].
  final void Function(BuildContext anchor) onTap;
  final double? width;
  final double height;
  final double radius;
  final Color? color;

  @override
  Widget build(BuildContext context) => Builder(
    builder: (anchor) => Squash(
      onTap: () => onTap(anchor),
      label: label,
      sx: 0.88,
      sy: 0.8,
      child: Container(
        width: width,
        height: height,
        padding: width == null
            ? const EdgeInsets.symmetric(horizontal: 14)
            : EdgeInsets.zero,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color ?? context.ui.fill,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              'More',
              maxLines: 1,
              style: inter(
                13,
                18,
                weight: FontWeight.w600,
                color: context.ui.primaryText,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Label and value on one line, for reviews and previews.
class UiFact extends StatelessWidget {
  const UiFact(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: inter(14, 20, color: ui.dim)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: inter(14, 20, weight: FontWeight.w600, color: ui.text),
            ),
          ),
        ],
      ),
    );
  }
}
