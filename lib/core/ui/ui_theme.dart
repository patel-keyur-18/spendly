import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Colours for the phone app's redesigned screens (2026-12-22), one set per
/// theme. Kept beside [AppPalette] rather than replacing it: the macOS shell
/// still reads the older palette and is deliberately unchanged.
@immutable
class UiPalette extends ThemeExtension<UiPalette> {
  const UiPalette({
    required this.isDark,
    required this.bg,
    required this.card,
    required this.card2,
    required this.text,
    required this.dim,
    required this.line,
    required this.fill,
    required this.primaryText,
    required this.nav,
    required this.navIcon,
    required this.red,
    required this.green,
    required this.amber,
    required this.pill,
    required this.popup,
    required this.popupFill,
    required this.avatarText,
  });

  final bool isDark;
  final Color bg;
  final Color card;
  final Color card2;
  final Color text;
  final Color dim;
  final Color line;

  /// Quiet filled surface: secondary buttons, tracks, search fields.
  final Color fill;

  /// Indigo that stays readable as text and icons on [bg] and [card].
  final Color primaryText;
  final Color nav;
  final Color navIcon;
  final Color red;
  final Color green;
  final Color amber;

  /// The sliding highlight inside a segmented control.
  final Color pill;
  final Color popup;
  final Color popupFill;
  final Color avatarText;

  static const primary = Color(0xFF6366F1);
  static const primaryDeep = Color(0xFF4F46E5);
  static const pink = Color(0xFFEC4899);
  static const amberFill = Color(0xFFF59E0B);
  static const greenFill = Color(0xFF22C55E);
  static const redFill = Color(0xFFEF4444);
  static const navPlum = Color(0xFF1B1533);

  static const light = UiPalette(
    isDark: false,
    bg: Color(0xFFF5F5F7),
    card: Color(0xFFFFFFFF),
    card2: Color(0xFFFFFFFF),
    text: Color(0xFF14141C),
    dim: Color(0xFF666675),
    line: Color(0xFFE9E9EF),
    fill: Color(0xFFEDEDF3),
    primaryText: Color(0xFF4F46E5),
    nav: Color(0xFF1B1533),
    navIcon: Color(0xFFA29BC8),
    red: Color(0xFFD92D2D),
    green: Color(0xFF15803D),
    amber: Color(0xFFB45309),
    pill: Color(0xFFFFFFFF),
    popup: Color(0xFFFFFFFF),
    popupFill: Color(0xFFEDEDF3),
    avatarText: Color(0xFFB0205F),
  );

  static const dark = UiPalette(
    isDark: true,
    bg: Color(0xFF0B0B12),
    card: Color(0xFF16161F),
    card2: Color(0xFF1D1D28),
    text: Color(0xFFF4F4F8),
    dim: Color(0xFF9A9AAB),
    line: Color(0xFF26262F),
    fill: Color(0xFF1F1F2A),
    primaryText: Color(0xFFA5A8FB),
    nav: Color(0xFF201A3D),
    navIcon: Color(0xFFA79FD0),
    red: Color(0xFFF87171),
    green: Color(0xFF4ADE80),
    amber: Color(0xFFFBBF24),
    pill: Color(0xFF3A3A50),
    popup: Color(0xFF252536),
    popupFill: Color(0xFF33334A),
    avatarText: Color(0xFFF9A8D4),
  );

  /// A category (or account) colour as an icon: lifted towards white in dark
  /// mode so deep hues stay visible.
  Color icon(Color c) => isDark ? Color.lerp(Colors.white, c, 0.74)! : c;

  /// Border drawn inside a card. Light cards use a soft shadow instead.
  List<BoxShadow> get cardShadow => isDark
      ? const []
      : [
          cssShadow(const Offset(0, 1), 2, const Color(0x0A141428)),
          cssShadow(const Offset(0, 6), 20, const Color(0x0D141428)),
        ];

  BoxBorder? get cardBorder =>
      isDark ? Border.all(color: const Color(0x0FFFFFFF)) : null;

  @override
  UiPalette copyWith() => this;

  @override
  UiPalette lerp(UiPalette? o, double t) {
    if (o == null) return this;
    Color m(Color a, Color b) => Color.lerp(a, b, t)!;
    return UiPalette(
      isDark: t < 0.5 ? isDark : o.isDark,
      bg: m(bg, o.bg),
      card: m(card, o.card),
      card2: m(card2, o.card2),
      text: m(text, o.text),
      dim: m(dim, o.dim),
      line: m(line, o.line),
      fill: m(fill, o.fill),
      primaryText: m(primaryText, o.primaryText),
      nav: m(nav, o.nav),
      navIcon: m(navIcon, o.navIcon),
      red: m(red, o.red),
      green: m(green, o.green),
      amber: m(amber, o.amber),
      pill: m(pill, o.pill),
      popup: m(popup, o.popup),
      popupFill: m(popupFill, o.popupFill),
      avatarText: m(avatarText, o.avatarText),
    );
  }
}

extension UiContext on BuildContext {
  /// The redesign's colours. Falls back to the theme's brightness so a widget
  /// pumped without the app theme (tests, previews) still renders.
  UiPalette get ui {
    final theme = Theme.of(this);
    return theme.extension<UiPalette>() ??
        (theme.brightness == Brightness.dark
            ? UiPalette.dark
            : UiPalette.light);
  }

  /// True when the user asked the system to reduce motion.
  bool get calm => MediaQuery.maybeDisableAnimationsOf(this) ?? false;
}

/// [c] at [percent] opacity — the tinted tile backgrounds.
Color tint(Color c, [double percent = 14]) =>
    c.withValues(alpha: percent / 100);

/// The design was drawn with CSS shadows, whose blur is twice the sigma;
/// Flutter derives sigma differently, so convert once here.
BoxShadow cssShadow(
  Offset offset,
  double blur,
  Color color, [
  double spread = 0,
]) => BoxShadow(
  color: color,
  offset: offset,
  blurRadius: math.max(0, (blur / 2 - 0.5) / 0.57735),
  spreadRadius: spread,
);

/// A linear gradient at a CSS angle. Flutter's own takes two alignments, which
/// only equals an angle on a square box.
class AngleGradient extends LinearGradient {
  const AngleGradient(this.degrees, {required super.colors, super.stops});

  final double degrees;

  @override
  Shader createShader(Rect rect, {TextDirection? textDirection}) {
    final a = degrees * math.pi / 180;
    final dir = Offset(math.sin(a), -math.cos(a));
    final half =
        (rect.width * math.sin(a).abs() + rect.height * math.cos(a).abs()) / 2;
    final s =
        stops ??
        [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)];
    // Stops may run past 100% (the hero's last colour does), which the engine
    // rejects, so stretch the line and rescale instead.
    final end = math.max(1.0, s.last);
    final from = rect.center - dir * half;
    return ui.Gradient.linear(from, from + dir * (half * 2 * end), colors, [
      for (final v in s) v / end,
    ]);
  }

  @override
  LinearGradient scale(double factor) => AngleGradient(
    degrees,
    colors: [for (final c in colors) Color.lerp(null, c, factor)!],
    stops: stops,
  );

  @override
  LinearGradient withOpacity(double opacity) => AngleGradient(
    degrees,
    colors: [for (final c in colors) c.withValues(alpha: opacity)],
    stops: stops,
  );
}

class UiGradients {
  UiGradients._();

  static const hero = AngleGradient(
    130,
    colors: [
      Color(0xFF4F46E5),
      Color(0xFF6366F1),
      Color(0xFFA855C9),
      Color(0xFFEC4899),
    ],
    stops: [0, 0.52, 0.84, 1.12],
  );

  /// Primary buttons and the add button.
  static const button = AngleGradient(
    100,
    colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFFC94AA6)],
    stops: [0, 0.5, 1.05],
  );

  static const trip = AngleGradient(
    125,
    colors: [Color(0xFF4F46E5), Color(0xFF6366F1), Color(0xFFC94AA6)],
    stops: [0, 0.55, 1.15],
  );
}

/// Inter, the body face. [height] is the line height in logical pixels, laid
/// out evenly above and below the text as in the design.
TextStyle inter(
  double size,
  double height, {
  FontWeight weight = FontWeight.w400,
  Color? color,
}) => TextStyle(
  fontFamily: 'Inter',
  fontSize: size,
  height: height / size,
  fontWeight: weight,
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  leadingDistribution: TextLeadingDistribution.even,
  letterSpacing: 0,
  color: color,
);

/// Sora, for headings and every amount.
TextStyle sora(
  double size,
  double height, {
  FontWeight weight = FontWeight.w700,
  Color? color,
  double tracking = -0.02,
}) => TextStyle(
  fontFamily: 'Sora',
  // The bundled Sora has no ₹ (or ฿), so borrow Inter's at the same weight
  // instead of leaving it to whatever the phone falls back to.
  fontFamilyFallback: const ['Inter'],
  fontSize: size,
  height: height / size,
  fontWeight: weight,
  fontVariations: [FontVariation('wght', weight.value.toDouble())],
  leadingDistribution: TextLeadingDistribution.even,
  letterSpacing: size * tracking,
  color: color,
);

/// Space reserved under scrolling content on the four main tabs so the last
/// row clears the floating bar.
const uiNavClearance = 112.0;

/// Side margin of every screen.
const uiGutter = 16.0;
