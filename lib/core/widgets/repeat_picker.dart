import 'package:flutter/material.dart';

import '../../features/expenses/recurring_schedule.dart';
import '../../features/expenses/widgets/expense_tile.dart' show dayInline;
import '../db/database.dart';
import '../ui/ui.dart';

/// The "Repeat" bottom sheet — originally Quick Add's own, extracted so
/// Income's recurring toggle looks and behaves identically rather than
/// growing a near-duplicate.
/// Schedule and end-date live in the caller (`onRecurrenceChanged`/
/// `onEndDateChanged`); the sheet stays open after a choice so picking
/// "Monthly" and then setting an end date is still one sheet visit, not two.
Future<void> showRepeatPickerSheet(
  BuildContext context, {
  required Recurrence? recurrence,
  required DateTime? endDate,
  required DateTime anchorDate,
  required ValueChanged<Recurrence?> onRecurrenceChanged,
  required ValueChanged<DateTime?> onEndDateChanged,
}) {
  var sheetRecurrence = recurrence;
  var sheetEndDate = endDate;
  return showUiSheet<void>(
    context,
    title: 'Repeat',
    builder: (_) => StatefulBuilder(
      builder: (sheetContext, setSheetState) {
        void choose(Recurrence? r) {
          setSheetState(() {
            sheetRecurrence = r;
            // An end date without a schedule is meaningless, and leaving a
            // stale one behind would silently truncate the series if repeat
            // were switched back on later.
            if (r == null) sheetEndDate = null;
          });
          onRecurrenceChanged(r);
          if (r == null) onEndDateChanged(null);
        }

        Future<void> pickEnd() async {
          final picked = await showDatePicker(
            context: sheetContext,
            initialDate:
                sheetEndDate ?? DateTime.now().add(const Duration(days: 365)),
            firstDate: anchorDate,
            lastDate: DateTime(DateTime.now().year + 20),
          );
          if (picked == null) return;
          setSheetState(() => sheetEndDate = picked);
          onEndDateChanged(picked);
        }

        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              UiOption(
                icon: Icons.block_rounded,
                color: const Color(0xFF64748B),
                title: 'Does not repeat',
                selected: sheetRecurrence == null,
                onTap: () => choose(null),
              ),
              for (final (r, icon) in const [
                (Recurrence.daily, Icons.wb_sunny_rounded),
                (Recurrence.weekly, Icons.view_week_rounded),
                (Recurrence.monthly, Icons.calendar_month_rounded),
              ])
                UiOption(
                  icon: icon,
                  title: recurrenceLabel(r),
                  selected: sheetRecurrence == r,
                  onTap: () => choose(r),
                ),
              if (sheetRecurrence != null) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: UiPickerField(
                        label: 'Ends',
                        value: sheetEndDate == null
                            ? 'Never, until you switch it off'
                            : dayInline(sheetEndDate!),
                        icon: Icons.calendar_month_rounded,
                        onTap: pickEnd,
                      ),
                    ),
                    if (sheetEndDate != null) ...[
                      const SizedBox(width: 8),
                      UiIconButton(
                        icon: Icons.close_rounded,
                        label: 'Clear end date',
                        background: sheetContext.ui.fill,
                        onTap: () {
                          setSheetState(() => sheetEndDate = null);
                          onEndDateChanged(null);
                        },
                      ),
                    ],
                  ],
                ),
              ],
              const SizedBox(height: 14),
              UiCta(
                label: 'Done',
                onTap: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        );
      },
    ),
  );
}
