import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Frosted glass surface: blurred translucent tint + hairline border. The
/// shared primitive behind [AppCard] (`app_card.dart`) and [showGlassSheet]
/// below — anything drawn behind this widget is blurred by
/// [AppRadius.glassBlurSigma] before the tint/border paint on top.
class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppRadius.card),
    ),
    this.color,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// Overrides [AppPalette.glassCard] — for a surface that needs its own
  /// tint (e.g. a balance card blending in a red/green sign tint) while
  /// staying blurred glass rather than falling back to a flat color.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = theme.extension<AppPalette>()!;
    final isDark = theme.brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter(
        filter: ImageFilter.blur(
          sigmaX: AppRadius.glassBlurSigma,
          sigmaY: AppRadius.glassBlurSigma,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: color ?? palette.glassCard,
            borderRadius: borderRadius,
            border: Border.all(color: palette.glassBorder),
            boxShadow: [
              // Dark glass needs a deeper, softer shadow to read as
              // elevated — a light-mode-strength shadow disappears against
              // a dark ground.
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.32 : 0.05),
                blurRadius: isDark ? 24 : 10,
                offset: Offset(0, isDark ? 8 : 2),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
