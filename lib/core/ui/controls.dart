import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'motion.dart';
import 'ui_theme.dart';

/// 44px rounded icon button used in every header.
class UiIconButton extends StatelessWidget {
  const UiIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.background,
    this.color,
    this.size = 44,
    this.iconSize = 22,
    this.badge,
  });

  final IconData icon;

  /// Spoken name; also the long-press tooltip.
  final String label;
  final VoidCallback? onTap;

  /// Defaults to a raised card. Any other colour drops the shadow.
  final Color? background;
  final Color? color;
  final double size;
  final double iconSize;

  /// Small count drawn on the corner, e.g. active filters.
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final raised = background == null;
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Squash(
        onTap: onTap,
        label: badge == null || badge == 0 ? label : '$label, $badge active',
        sx: 0.88,
        sy: 0.84,
        child: Opacity(
          opacity: onTap == null ? 0.4 : 1,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: background ?? ui.card,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: raised ? ui.cardShadow : null,
                  border: raised ? ui.cardBorder : null,
                ),
                alignment: Alignment.center,
                child: Icon(icon, size: iconSize, color: color ?? ui.text),
              ),
              if (badge != null && badge! > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 20),
                    height: 20,
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: BoxDecoration(
                      color: UiPalette.primaryDeep,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$badge',
                      style: inter(
                        12,
                        14,
                        weight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The main call to action: gradient, and a tick when [done].
class UiCta extends StatelessWidget {
  const UiCta({
    super.key,
    required this.label,
    required this.onTap,
    this.done = false,
    this.icon,
    this.semanticLabel,
    this.height = 56,
    this.radius = 18,
  });

  final String label;
  final VoidCallback? onTap;

  /// Swaps the label for a springy tick, shown for a beat before a screen
  /// that has just saved closes itself.
  final bool done;
  final IconData? icon;
  final String? semanticLabel;
  final double height;
  final double radius;

  /// How long a screen should hold the tick before leaving.
  static const doneHold = Duration(milliseconds: 420);

  @override
  Widget build(BuildContext context) {
    const d = Duration(milliseconds: 350);
    return Squash(
      onTap: done ? null : onTap,
      label: done ? 'Done' : (semanticLabel ?? label),
      sx: 0.96,
      sy: 0.86,
      child: Opacity(
        opacity: onTap == null && !done ? 0.45 : 1,
        child: Container(
          height: height,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: UiGradients.button,
            borderRadius: BorderRadius.circular(radius),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedSlide(
                duration: context.calm ? Duration.zero : d,
                curve: const Cubic(0.3, 0, 0.1, 1),
                offset: Offset(0, done ? -0.45 : 0),
                child: AnimatedOpacity(
                  duration: context.calm ? Duration.zero : d,
                  opacity: done ? 0 : 1,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, size: 26, color: Colors.white),
                        const SizedBox(width: 10),
                      ],
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: sora(
                            16,
                            20,
                            weight: FontWeight.w600,
                            color: Colors.white,
                            tracking: 0,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedScale(
                scale: done ? 1 : 0,
                duration: context.calm
                    ? Duration.zero
                    : const Duration(milliseconds: 500),
                curve: done ? SpringCurve.bounce : Curves.easeIn,
                child: const Icon(
                  Icons.check_rounded,
                  size: 26,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Quiet filled button beside or under a [UiCta].
class UiButton extends StatelessWidget {
  const UiButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.background,
    this.color,
    this.height = 56,
    this.radius = 18,
    this.display = false,
    this.raised = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;
  final Color? background;
  final Color? color;
  final double height;
  final double radius;

  /// Sora 16 like the main button, instead of Inter 14.
  final bool display;

  /// White card with a soft shadow instead of a flat fill.
  final bool raised;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final fg = color ?? ui.text;
    return Squash(
      onTap: onTap,
      label: semanticLabel ?? label,
      sy: 0.86,
      child: Opacity(
        opacity: onTap == null ? 0.45 : 1,
        child: Container(
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: background ?? (raised ? ui.card : ui.fill),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: raised ? ui.cardShadow : null,
            border: raised ? ui.cardBorder : null,
          ),
          child: Row(
            // Fills its cell when it has one, hugs its label when it doesn't.
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 22, color: iconColor ?? fg),
                const SizedBox(width: 9),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: display
                      ? sora(
                          16,
                          20,
                          weight: FontWeight.w600,
                          color: fg,
                          tracking: 0,
                        )
                      : inter(14, 20, weight: FontWeight.w600, color: fg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Text-only action: "Archive this category", "Delete all data".
class UiTextButton extends StatelessWidget {
  const UiTextButton({
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.height = 48,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final double height;
  final bool expand;

  @override
  Widget build(BuildContext context) => Squash(
    onTap: onTap,
    label: label,
    child: Container(
      height: height,
      width: expand ? double.infinity : null,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: inter(
          14,
          20,
          weight: FontWeight.w600,
          color: color ?? context.ui.dim,
        ),
      ),
    ),
  );
}

/// Pill chip: filters, dates, accounts.
class UiChip extends StatelessWidget {
  const UiChip({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.iconColor,
    this.selected = false,
    this.flat = false,
    this.hPadding = 14,
    this.gap = 7,
    this.fontSize = 14,
    this.semanticLabel,
    this.isToggle = false,
    this.accent,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? iconColor;

  /// Filled dark, with inverted text.
  final bool selected;

  /// Grey fill and no shadow, for use on a white surface.
  final bool flat;
  final double hPadding;
  final double gap;
  final double fontSize;
  final String? semanticLabel;
  final bool isToggle;

  /// Marks a value the user has set away from its default: tinted and
  /// outlined in this colour.
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final fg = selected
        ? ui.bg
        : accent != null
        ? ui.icon(accent!)
        : ui.text;
    return Squash(
      onTap: onTap,
      label: semanticLabel ?? label,
      selected: isToggle || selected ? selected : null,
      sx: 0.93,
      sy: 0.86,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        height: 40,
        padding: EdgeInsets.symmetric(horizontal: hPadding),
        decoration: BoxDecoration(
          color: selected
              ? ui.text
              : accent != null
              ? Color.alphaBlend(tint(accent!), ui.card)
              : flat
              ? ui.fill
              : ui.card,
          borderRadius: BorderRadius.circular(20),
          boxShadow: flat || selected ? null : ui.cardShadow,
          border: flat || selected ? null : ui.cardBorder,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 18, color: selected ? fg : (iconColor ?? fg)),
              SizedBox(width: gap),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: inter(fontSize, 20, weight: FontWeight.w600, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Width this chip needs, for folding a row into "More".
  static double measure(
    BuildContext context,
    String label, {
    bool icon = false,
    double hPadding = 14,
    double gap = 7,
    double fontSize = 14,
  }) {
    final p = TextPainter(
      text: TextSpan(
        text: label,
        style: inter(fontSize, 20, weight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout();
    final w = p.width + hPadding * 2 + (icon ? 18 + gap : 0);
    p.dispose();
    return w.ceilToDouble() + 1;
  }
}

/// How many leading items fit in [width], keeping room for a "More" button
/// whenever something has to be left out. The one rule behind every row that
/// folds instead of running off the screen.
int fitCount(
  List<double> widths,
  double width, {
  required double gap,
  required double moreWidth,
}) {
  double total(int n) =>
      widths.take(n).fold(0.0, (a, b) => a + b) + gap * math.max(0, n - 1);
  if (total(widths.length) <= width) return widths.length;
  for (var n = widths.length - 1; n > 0; n--) {
    if (total(n) + gap + moreWidth <= width) return n;
  }
  return 0;
}

/// Segmented control whose highlight stretches as it slides.
class UiSegment extends StatefulWidget {
  const UiSegment({
    super.key,
    required this.labels,
    required this.index,
    required this.onChanged,
  });

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  State<UiSegment> createState() => _UiSegmentState();
}

class _UiSegmentState extends State<UiSegment>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 480),
    value: 1,
  );
  late int _from = widget.index;

  @override
  void didUpdateWidget(UiSegment old) {
    super.didUpdateWidget(old);
    if (old.index == widget.index) return;
    _from = old.index;
    context.calm ? _c.value = 1 : _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final n = widget.labels.length;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ui.fill,
        borderRadius: BorderRadius.circular(24),
      ),
      child: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth / n;
          return Stack(
            children: [
              AnimatedBuilder(
                animation: _c,
                builder: (context, _) {
                  final t = const Cubic(0.3, 0, 0.2, 1).transform(_c.value);
                  final a = _from * w, b = widget.index * w;
                  double left, right, sy;
                  if (t < 0.32) {
                    final k = t / 0.32;
                    left = a + (math.min(a, b) - a) * k;
                    right = a + w + (math.max(a, b) - a) * k;
                    sy = 1 - 0.14 * k;
                  } else if (t < 0.7) {
                    final k = (t - 0.32) / 0.38;
                    left = math.min(a, b) + (b - math.min(a, b)) * k;
                    right = math.max(a, b) + w + (b - math.max(a, b)) * k;
                    sy = 0.86 + 0.17 * k;
                  } else {
                    left = b;
                    right = b + w;
                    sy = 1.03 - 0.03 * (t - 0.7) / 0.3;
                  }
                  return Positioned(
                    left: left,
                    width: right - left,
                    top: 0,
                    bottom: 0,
                    child: Transform.scale(
                      scaleY: sy,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: ui.pill,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            cssShadow(
                              const Offset(0, 1),
                              4,
                              const Color(0x1F141428),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              Row(
                children: [
                  for (var i = 0; i < n; i++)
                    Expanded(
                      child: Squash(
                        onTap: () {
                          if (i != widget.index) widget.onChanged(i);
                        },
                        label: widget.labels[i],
                        selected: i == widget.index,
                        sx: 0.96,
                        sy: 0.92,
                        child: SizedBox(
                          height: 40,
                          child: Center(
                            child: AnimatedDefaultTextStyle(
                              duration: const Duration(milliseconds: 250),
                              style: inter(
                                14,
                                20,
                                weight: FontWeight.w600,
                                color: i == widget.index ? ui.text : ui.dim,
                              ),
                              child: Text(
                                widget.labels[i],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Switch with a springy knob that widens while held.
class UiSwitch extends StatefulWidget {
  const UiSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;

  @override
  State<UiSwitch> createState() => _UiSwitchState();
}

class _UiSwitchState extends State<UiSwitch> {
  bool _held = false;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final calm = context.calm;
    final knob = _held ? 32.0 : 26.0;
    final enabled = widget.onChanged != null;
    void toggle() => widget.onChanged!(!widget.value);
    final knobbed = Semantics(
      toggled: widget.value,
      enabled: enabled,
      label: widget.label,
      onTap: enabled ? toggle : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _held = true) : null,
        onTapUp: enabled ? (_) => setState(() => _held = false) : null,
        onTapCancel: enabled ? () => setState(() => _held = false) : null,
        onTap: enabled ? toggle : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.4,
          child: SizedBox(
            width: 54,
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 54,
                height: 32,
                decoration: BoxDecoration(
                  color: widget.value ? UiPalette.primary : ui.line,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: calm
                          ? Duration.zero
                          : const Duration(milliseconds: 500),
                      curve: SpringCurve.bounce,
                      top: 3,
                      left: widget.value ? 51 - knob : 3,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: knob,
                        height: 26,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(13),
                          boxShadow: [
                            cssShadow(
                              const Offset(0, 1),
                              4,
                              const Color(0x40000000),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    return UiDesktop.of(context)
        ? UiFocusable(
            onTap: enabled ? toggle : null,
            radius: 22,
            lifts: false,
            child: knobbed,
          )
        : knobbed;
  }
}

/// Labelled text field for forms.
class UiField extends StatefulWidget {
  const UiField({
    super.key,
    required this.controller,
    this.label,
    this.hint,
    this.focusNode,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
    this.prefix,
    this.suffix,
    this.autofocus = false,
    this.obscure = false,
    this.onChanged,
    this.maxLength,
    this.textInputAction,
  });

  final TextEditingController controller;
  final String? label;
  final String? hint;
  final FocusNode? focusNode;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;
  final String? prefix;
  final String? suffix;
  final bool autofocus;
  final bool obscure;
  final ValueChanged<String>? onChanged;
  final int? maxLength;
  final TextInputAction? textInputAction;

  @override
  State<UiField> createState() => _UiFieldState();
}

class _UiFieldState extends State<UiField> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void initState() {
    super.initState();
    _focus.addListener(_changed);
  }

  void _changed() => setState(() {});

  @override
  void dispose() {
    _focus.removeListener(_changed);
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final field = AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      constraints: const BoxConstraints(minHeight: 54),
      decoration: BoxDecoration(
        color: ui.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _focus.hasFocus ? UiPalette.primary : ui.line,
          width: _focus.hasFocus ? 2 : 1.5,
        ),
      ),
      padding: EdgeInsets.symmetric(horizontal: _focus.hasFocus ? 14 : 14.5),
      alignment: Alignment.centerLeft,
      child: TextField(
        controller: widget.controller,
        focusNode: _focus,
        autofocus: widget.autofocus,
        obscureText: widget.obscure,
        keyboardType: widget.keyboardType,
        textCapitalization: widget.capitalization,
        textInputAction: widget.textInputAction,
        onChanged: widget.onChanged,
        maxLength: widget.maxLength,
        style: inter(16, 22, color: ui.text),
        cursorColor: UiPalette.primary,
        decoration: uiInput(
          context,
          hint: widget.hint,
          prefix: widget.prefix,
          suffix: widget.suffix,
        ),
      ),
    );
    if (widget.label == null) return field;
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
            child: Text(
              widget.label!,
              style: inter(13, 20, weight: FontWeight.w500, color: ui.dim),
            ),
          ),
          field,
        ],
      ),
    );
  }
}

/// Bare decoration for a text field that sits on a surface of ours.
InputDecoration uiInput(
  BuildContext context, {
  String? hint,
  String? prefix,
  String? suffix,
  TextStyle? hintStyle,
}) => InputDecoration(
  isDense: true,
  filled: false,
  contentPadding: const EdgeInsets.symmetric(vertical: 14),
  border: InputBorder.none,
  enabledBorder: InputBorder.none,
  focusedBorder: InputBorder.none,
  counterText: '',
  hintText: hint,
  hintStyle: hintStyle ?? inter(16, 22, color: context.ui.dim),
  prefixText: prefix,
  prefixStyle: inter(16, 22, color: context.ui.dim),
  suffixText: suffix,
  suffixStyle: inter(14, 22, weight: FontWeight.w600, color: context.ui.dim),
);

/// Grey pill showing a chosen value that opens a picker when tapped: dates,
/// repeat, currency.
class UiPickerField extends StatelessWidget {
  const UiPickerField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
    this.icon,
    this.leading,
    this.muted = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final IconData? icon;
  final Widget? leading;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return Squash(
      onTap: onTap,
      label: '$label, $value',
      sx: 0.97,
      sy: 0.92,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: ui.fill,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: inter(13, 18, color: ui.dim)),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: inter(
                      15,
                      20,
                      weight: FontWeight.w600,
                      color: muted ? ui.dim : ui.text,
                    ),
                  ),
                ],
              ),
            ),
            if (icon != null) Icon(icon, size: 20, color: ui.primaryText),
          ],
        ),
      ),
    );
  }
}

/// ‹ December › — one control for stepping through months.
class UiMonthStepper extends StatefulWidget {
  const UiMonthStepper({
    super.key,
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  State<UiMonthStepper> createState() => _UiMonthStepperState();
}

class _UiMonthStepperState extends State<UiMonthStepper> {
  /// Where it is relative to where it began, for the label to slide by.
  int _at = 0;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    VoidCallback? step(int by, VoidCallback? then) => then == null
        ? null
        : () {
            _at += by;
            then();
          };
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ui.card,
        borderRadius: BorderRadius.circular(26),
        boxShadow: ui.cardShadow,
        border: ui.cardBorder,
      ),
      child: Row(
        children: [
          UiIconButton(
            icon: Icons.chevron_left_rounded,
            iconSize: 24,
            label: 'Previous month',
            background: ui.fill,
            onTap: step(-1, widget.onPrevious),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              child: Center(
                child: SlideText(
                  widget.label,
                  order: _at,
                  style: sora(17, 20, weight: FontWeight.w600, color: ui.text),
                ),
              ),
            ),
          ),
          UiIconButton(
            icon: Icons.chevron_right_rounded,
            iconSize: 24,
            label: 'Next month',
            background: ui.fill,
            onTap: step(1, widget.onNext),
          ),
        ],
      ),
    );
  }
}

/// Light status-bar icons over the coloured headers.
class UiLightStatusBar extends StatelessWidget {
  const UiLightStatusBar({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
    ),
    child: child,
  );
}

/// A thick rounded track with a square-ish knob that swells while held.
class UiSlider extends StatefulWidget {
  const UiSlider({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    required this.text,
    this.divisions,
    this.color = UiPalette.primary,
  });

  /// 0 to 1.
  final double value;
  final int? divisions;
  final ValueChanged<double> onChanged;
  final Color color;

  /// What it sets, and what it is set to, for screen readers.
  final String label;
  final String text;

  @override
  State<UiSlider> createState() => _UiSliderState();
}

class _UiSliderState extends State<UiSlider> {
  bool _held = false;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      const knob = 32.0;
      final reach = math.max(1.0, box.maxWidth - knob);
      double snap(double v) {
        final d = widget.divisions;
        final held = v.clamp(0.0, 1.0);
        return d == null ? held : (held * d).round() / d;
      }

      void move(double x) => widget.onChanged(snap((x - knob / 2) / reach));
      final step = 1 / (widget.divisions ?? 20);
      final v = widget.value.clamp(0.0, 1.0);
      final slider = Semantics(
        slider: true,
        label: widget.label,
        value: widget.text,
        increasedValue: 'More',
        decreasedValue: 'Less',
        onIncrease: () => widget.onChanged(snap(v + step)),
        onDecrease: () => widget.onChanged(snap(v - step)),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            setState(() => _held = true);
            move(d.localPosition.dx);
          },
          onTapUp: (_) => setState(() => _held = false),
          onHorizontalDragStart: (d) {
            setState(() => _held = true);
            move(d.localPosition.dx);
          },
          onHorizontalDragUpdate: (d) => move(d.localPosition.dx),
          onHorizontalDragEnd: (_) => setState(() => _held = false),
          onHorizontalDragCancel: () => setState(() => _held = false),
          child: SizedBox(
            height: 44,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 12,
                  decoration: BoxDecoration(
                    color: context.ui.fill,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                Container(
                  height: 12,
                  width: knob / 2 + reach * v,
                  decoration: BoxDecoration(
                    color: widget.color,
                    borderRadius: BorderRadius.circular(9),
                  ),
                ),
                Positioned(
                  left: reach * v,
                  child: AnimatedScale(
                    scale: _held ? 1.15 : 1,
                    duration: context.calm
                        ? Duration.zero
                        : const Duration(milliseconds: 420),
                    curve: SpringCurve.bounce,
                    child: Container(
                      width: knob,
                      height: knob,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: widget.color, width: 7),
                        boxShadow: [
                          cssShadow(
                            const Offset(0, 2),
                            10,
                            const Color(0x47141428),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      if (!UiDesktop.of(context)) return slider;
      void by(int steps) => widget.onChanged(snap(v + step * steps));
      return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () => by(1),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () => by(-1),
        },
        child: UiFocusable(
          onTap: () {},
          radius: 14,
          lifts: false,
          child: slider,
        ),
      );
    },
  );
}
