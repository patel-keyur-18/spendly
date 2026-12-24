import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import 'plan_math.dart';

typedef EntryAnswer = ({Money amount, DateTime date});

/// An amount and the day it belongs to, on one sheet. Null when dismissed.
/// [note] says what will happen for the day chosen.
Future<EntryAnswer?> showEntrySheet(
  BuildContext context, {
  required String title,
  required Money amount,
  required DateTime date,
  required DateTime first,
  required DateTime last,
  String action = 'Save',
  String? Function(DateTime day)? note,
}) => showUiSheet<EntryAnswer>(
  context,
  title: title,
  builder: (_) => _EntrySheet(
    amount: amount,
    date: dayOf(date),
    first: first,
    last: last,
    action: action,
    note: note,
  ),
);

/// "Today" or "5 March 2025", opening the calendar.
class DayChip extends StatelessWidget {
  const DayChip({
    super.key,
    required this.date,
    required this.first,
    required this.last,
    required this.onChanged,
  });

  final DateTime date;
  final DateTime first;
  final DateTime last;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final full = DateFormat('d MMMM y').format(date);
    return UiChip(
      icon: Icons.calendar_month_rounded,
      label: DateUtils.isSameDay(date, DateTime.now()) ? 'Today' : full,
      semanticLabel: 'Date, $full',
      onTap: () async {
        final from = first.isAfter(date) ? date : first;
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: from,
          lastDate: last.isBefore(date) ? date : last,
        );
        if (picked != null) onChanged(picked);
      },
    );
  }
}

class _EntrySheet extends StatefulWidget {
  const _EntrySheet({
    required this.amount,
    required this.date,
    required this.first,
    required this.last,
    required this.action,
    required this.note,
  });

  final Money amount;
  final DateTime date;
  final DateTime first;
  final DateTime last;
  final String action;
  final String? Function(DateTime day)? note;

  @override
  State<_EntrySheet> createState() => _EntrySheetState();
}

class _EntrySheetState extends State<_EntrySheet> {
  late String _amount = seedAmount(widget.amount);
  late DateTime _date = widget.date;

  @override
  Widget build(BuildContext context) {
    final note = widget.note?.call(_date);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiAmount(_amount),
          const SizedBox(height: 8),
          DayChip(
            date: _date,
            first: widget.first,
            last: widget.last,
            onChanged: (d) => setState(() => _date = d),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                note,
                textAlign: TextAlign.center,
                style: inter(13, 18, color: context.ui.dim),
              ),
            ),
          const SizedBox(height: 8),
          UiKeypad(
            onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
          ),
          const SizedBox(height: 12),
          UiCta(
            label: widget.action,
            onTap: () => Navigator.of(
              context,
            ).pop((amount: Money.parse(_amount), date: _date)),
          ),
        ],
      ),
    );
  }
}
