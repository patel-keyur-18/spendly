import 'package:flutter/material.dart';

import '../../../core/money/money.dart';
import '../../../core/theme/tokens.dart';
import '../../../features/expenses/widgets/expense_tile.dart'
    show relativeDayLabel;

/// Day heading in the macOS transaction list, with the day's total in a
/// tinted pill.
class MacosDayHeader extends StatelessWidget {
  const MacosDayHeader(this.day, {required this.total, super.key});

  final DateTime day;
  final Money total;

  @override
  Widget build(BuildContext context) {
    final palette = Theme.of(context).extension<AppPalette>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xs,
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            relativeDayLabel(day),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textDim,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: 3,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(AppRadius.chip),
            ),
            child: Text(
              total.format(locale: 'en_IN'),
              style: const TextStyle(
                fontFamily: 'Sora',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
