import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// The Mac app's gradient button.
class MacosPrimaryButton extends StatelessWidget {
  const MacosPrimaryButton({super.key, required this.label, required this.onTap});
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            gradient: onTap == null ? null : AppColors.brandGradient,
            color: onTap == null
                ? Theme.of(context).disabledColor.withValues(alpha: 0.2)
                : null,
            borderRadius: BorderRadius.circular(AppRadius.button),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: const TextStyle(
              fontFamily: 'Sora',
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
