import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/money/money.dart';
import '../../../core/ui/ui.dart';

/// A month of days, Monday first, each as deep as what was spent on it. Tap
/// one to read it.
class MacCalendar extends StatefulWidget {
  const MacCalendar({
    super.key,
    required this.totals,
    required this.today,
    this.cell = 31,
    this.gap = 5,
  });

  /// Spending by day of [today]'s month.
  final Map<int, Money> totals;
  final DateTime today;
  final double cell;
  final double gap;

  @override
  State<MacCalendar> createState() => _MacCalendarState();
}

class _MacCalendarState extends State<MacCalendar> {
  /// Null follows today.
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final MacCalendar(:totals, :today, :cell, :gap) = widget;
    final days = DateTime(today.year, today.month + 1, 0).day;
    final picked = math.min(_picked ?? today.day, today.day);
    final top = totals.values.fold(0, (m, v) => math.max(m, v.minor));
    final name = DateFormat('d MMMM');
    DateTime date(int day) => DateTime(today.year, today.month, day);

    Widget day(int d) {
      if (d > today.day) {
        return Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: ui.line),
          ),
          child: Text(
            '$d',
            style: inter(12, 16, weight: FontWeight.w500, color: ui.dim),
          ),
        );
      }
      final spent = totals[d]?.minor ?? 0;
      // The square root keeps one big day from washing out all the others.
      final depth = spent <= 0
          ? 0.0
          : spent == top
          ? 0.92
          : 0.08 + 0.58 * math.sqrt(spent / top);
      final here = d == picked;
      return Squash(
        onTap: () => setState(() => _picked = d),
        label: '${name.format(date(d))}, ${Money.fromMinor(spent).show()}',
        selected: here,
        focusRadius: 11,
        sx: 0.86,
        sy: 0.82,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: spent <= 0
                      ? ui.fill
                      : Color.lerp(ui.card, UiPalette.primaryDeep, depth),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Text(
                  '$d',
                  style: inter(
                    12,
                    16,
                    weight: FontWeight.w500,
                    color: depth > 0.84 ? Colors.white : ui.text,
                  ),
                ),
              ),
            ),
            if (here)
              Positioned.fill(
                left: -3.5,
                right: -3.5,
                top: -3.5,
                bottom: -3.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14.5),
                    border: Border.all(color: ui.text, width: 2.5),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final cells = <Widget>[
      for (var i = 1; i < date(1).weekday; i++) const SizedBox(),
      for (var d = 1; d <= days; d++) day(d),
    ];
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                picked == today.day ? 'Today' : name.format(date(picked)),
                style: inter(13, 18, color: ui.dim),
              ),
            ),
            RollingText(
              (totals[picked] ?? Money.zero).show(),
              fromZero: false,
              style: sora(15, 20, color: ui.text),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final (i, w) in 'MTWTFSS'.split('').indexed) ...[
              if (i > 0) SizedBox(width: gap),
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: inter(12, 18, color: ui.dim),
                  ),
                ),
              ),
            ],
          ],
        ),
        for (var r = 0; r < cells.length; r += 7) ...[
          SizedBox(height: gap),
          SizedBox(
            height: cell,
            child: Row(
              children: [
                for (var i = r; i < r + 7; i++) ...[
                  if (i > r) SizedBox(width: gap),
                  Expanded(
                    child: SizedBox.expand(
                      child: i < cells.length ? cells[i] : null,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}
