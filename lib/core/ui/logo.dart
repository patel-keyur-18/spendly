import 'package:flutter/material.dart';

/// The app icon, rounded like the rest of the app.
class SpendlyLogo extends StatelessWidget {
  const SpendlyLogo({super.key, required this.size, required this.radius});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(radius),
    child: Image.asset(
      'assets/logo/app_logo_small.png',
      width: size,
      height: size,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    ),
  );
}
