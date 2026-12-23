import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/ui/ui.dart';

/// Picks a month up to [last]: a year at a time, twelve months in view.
Future<DateTime?> pickMonth(
  BuildContext context, {
  required String title,
  required DateTime selected,
  required DateTime last,
}) => showUiSheet<DateTime>(
  context,
  title: title,
  builder: (_) => _MonthSheet(selected: selected, last: last),
);

class _MonthSheet extends StatefulWidget {
  const _MonthSheet({required this.selected, required this.last});

  final DateTime selected;
  final DateTime last;

  @override
  State<_MonthSheet> createState() => _MonthSheetState();
}

class _MonthSheetState extends State<_MonthSheet> {
  late int _year = widget.selected.year;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final canGoOn = _year < widget.last.year;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              UiIconButton(
                icon: Icons.chevron_left_rounded,
                label: 'Year before',
                background: ui.fill,
                onTap: () => setState(() => _year--),
              ),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: sora(20, 28, color: ui.text),
                  ),
                ),
              ),
              Opacity(
                opacity: canGoOn ? 1 : 0.35,
                child: UiIconButton(
                  icon: Icons.chevron_right_rounded,
                  label: 'Year after',
                  background: ui.fill,
                  onTap: () {
                    if (canGoOn) setState(() => _year++);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < 4; row++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(child: _month(context, row * 3 + i + 1)),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _month(BuildContext context, int month) {
    final ui = context.ui;
    final date = DateTime(_year, month);
    final off = date.isAfter(widget.last);
    final on = date == DateTime(widget.selected.year, widget.selected.month);
    return Opacity(
      opacity: off ? 0.35 : 1,
      child: Squash(
        onTap: off ? null : () => Navigator.of(context).pop(date),
        label: DateFormat('MMMM y').format(date),
        selected: on,
        sy: 0.86,
        child: Container(
          constraints: const BoxConstraints(minHeight: 50),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: on ? ui.text : ui.fill,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Text(
            DateFormat('MMM').format(date),
            style: inter(
              15,
              20,
              weight: FontWeight.w600,
              color: on ? ui.bg : ui.text,
            ),
          ),
        ),
      ),
    );
  }
}
