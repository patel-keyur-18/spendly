import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../expenses/all_transactions_screen.dart' show groupExpensesByDay;
import '../expenses/receipt_repository.dart';
import '../expenses/widgets/expense_tile.dart';
import '../home/dashboard_providers.dart';
import '../ledger/cashflow_math.dart';
import '../ledger/ledger_repository.dart';
import '../profile/profile_provider.dart';
import '../tags/tag_repository.dart';
import 'report_model.dart';
import 'report_providers.dart';
import 'report_widgets.dart';

/// Custom-range report (FR-19). Quick chips + native date-range picker;
/// recomputes via [reportProvider] on range change.
class CustomReportScreen extends ConsumerStatefulWidget {
  const CustomReportScreen({super.key});

  @override
  ConsumerState<CustomReportScreen> createState() => _CustomReportScreenState();
}

class _CustomReportScreenState extends ConsumerState<CustomReportScreen> {
  static const _chips = ['Last 7 days', 'Last 30 days', 'This year', 'Custom'];
  int _selected = 1; // Last 30 days
  late DateRange _range = _presetRange(1);
  ReportData? _shown;

  /// Half-open [start, end) for a preset chip, anchored to today.
  DateRange _presetRange(int chip) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = today.add(const Duration(days: 1)); // include today
    switch (chip) {
      case 0:
        return (today.subtract(const Duration(days: 6)), end);
      case 2:
        return (DateTime(now.year, 1, 1), end);
      case 1:
      default:
        return (today.subtract(const Duration(days: 29)), end);
    }
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year, now.month, now.day),
      initialDateRange: DateTimeRange(
        start: _range.$1,
        end: _range.$2.subtract(const Duration(days: 1)),
      ),
    );
    if (picked == null) return;
    final start = DateTime(
      picked.start.year,
      picked.start.month,
      picked.start.day,
    );
    final end = DateTime(
      picked.end.year,
      picked.end.month,
      picked.end.day,
    ).add(const Duration(days: 1)); // half-open, inclusive of picked end
    setState(() {
      _selected = 3;
      _range = (start, end);
    });
  }

  void _selectChip(int i) {
    if (i == 3) {
      _pickCustom();
      return;
    }
    setState(() {
      _selected = i;
      _range = _presetRange(i);
    });
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('d MMM yyyy');
    final async = ref.watch(reportProvider(_range));
    if (async.hasValue) _shown = async.value;
    // The last range stays up while the next one loads, so it moves from one
    // to the other.
    final data = _shown;
    final last = _range.$2.subtract(const Duration(days: 1));

    return UiPage(
      title: 'Custom report',
      turn: data == null ? null : (data.start, data.end),
      children: [
        const SizedBox(height: 4),
        LayoutBuilder(
          builder: (context, box) {
            // All four always show, sharing any room left over.
            const gap = 6.0;
            final wanted = [
              for (final c in _chips)
                UiChip.measure(context, c, hPadding: 8, fontSize: 13),
            ];
            final spare =
                box.maxWidth -
                gap * (wanted.length - 1) -
                wanted.fold(0.0, (a, b) => a + b);
            Widget chip(int i) => UiChip(
              label: _chips[i],
              selected: _selected == i,
              isToggle: true,
              hPadding: 8,
              fontSize: 13,
              onTap: () => _selectChip(i),
            );
            // Larger text takes a second row rather than cutting words off.
            if (spare < 0) {
              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [for (var i = 0; i < _chips.length; i++) chip(i)],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < _chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: gap),
                  SizedBox(
                    width: wanted[i] + spare / wanted.length,
                    child: chip(i),
                  ),
                ],
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _RangeBox(
                label: 'From',
                value: df.format(_range.$1),
                onTap: _pickCustom,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RangeBox(
                label: 'To',
                value: df.format(last),
                onTap: _pickCustom,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (async.hasError)
          UiError(
            message: 'Could not load this report.',
            onRetry: () => ref.invalidate(reportProvider(_range)),
          )
        else if (data == null)
          const SizedBox(height: 300, child: UiLoading())
        else if (data.txnCount == 0)
          const UiEmpty(
            icon: Icons.receipt_long_rounded,
            message: 'No transactions in this range.',
          )
        else
          ..._report(context, data),
      ],
    );
  }

  List<Widget> _report(BuildContext context, ReportData data) {
    final range = (data.start, data.end);
    final last = range.$2.subtract(const Duration(days: 1));
    final byId = ref.watch(categoriesByIdProvider);
    final income =
        ref.watch(incomeTotalByRangeProvider(range)).value ?? Money.zero;
    final rate = income.minor > 0
        ? computeCashflow(
            income: income,
            expense: data.total,
          ).savingsRatePercent
        : null;
    final perDay = Money.fromMinor(data.dailyAverage.minor ~/ 100 * 100);
    final short = DateFormat('MMM d');
    return [
      Rise(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
          decoration: BoxDecoration(
            gradient: UiGradients.hero,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total spent',
                          style: inter(14, 20, color: Colors.white),
                        ),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: RollingText(
                            data.total.show(),
                            fromZero: false,
                            style: sora(38, 50, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: ChangeChip(data: data, against: 'the period before'),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 16,
                  children: [
                    RollingText(
                      '${perDay.show()} a day',
                      fromZero: false,
                      style: inter(14, 20, color: Colors.white),
                    ),
                    // Only shown once income has actually been logged for this
                    // range — see the same gate on the monthly report.
                    if (rate != null)
                      Text(
                        '${income.show()} income, $rate% saved',
                        style: inter(14, 20, color: Colors.white),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      const UiSection('Spending trend'),
      WeekTrendCard(data: data),
      const UiSection('By category'),
      CategoryBars(slices: data.breakdown),
      const UiSection('Transactions', bottom: 0),
      for (final (i, entry) in groupExpensesByDay(
        data.expenses,
      ).entries.indexed) ...[
        DayGroupHeader(
          entry.key,
          first: i == 0,
          total: entry.value.fold(Money.zero, (sum, e) => sum + e.amount),
        ),
        for (final e in entry.value)
          Padding(
            key: ValueKey((range, e.id)),
            padding: const EdgeInsets.only(bottom: 8),
            child: ExpenseTile(expense: e, category: byId[e.categoryId]),
          ),
      ],
      ExportRow(
        data: data,
        byId: byId,
        title: 'Report ${short.format(range.$1)} to ${short.format(last)}',
        profile: ref.watch(profileProvider).value,
        tagById: ref.watch(tagsByIdProvider),
        accountById: ref.watch(accountsByIdProvider),
        expenseIdsWithReceipt:
            ref.watch(expenseIdsWithReceiptProvider).value ?? const {},
      ),
    ];
  }
}

class _RangeBox extends StatelessWidget {
  const _RangeBox({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return UiCard(
      radius: 22,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      onTap: onTap,
      label: '$label, $value',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: inter(13, 18, color: ui.dim)),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    value,
                    style: inter(
                      14,
                      20,
                      weight: FontWeight.w600,
                      color: ui.text,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.calendar_month_rounded, size: 20, color: ui.primaryText),
        ],
      ),
    );
  }
}

/// A period split into weeks. Tap a bar to read that week. Shared by the
/// custom report and a trip.
class WeekTrendCard extends StatefulWidget {
  const WeekTrendCard({super.key, required this.data});

  final ReportData data;

  @override
  State<WeekTrendCard> createState() => _WeekTrendCardState();
}

class _WeekTrendCardState extends State<WeekTrendCard> {
  int? _picked;

  @override
  void didUpdateWidget(WeekTrendCard old) {
    super.didUpdateWidget(old);
    if (old.data.start != widget.data.start ||
        old.data.end != widget.data.end) {
      _picked = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final weeks = widget.data.weekly;
    final first = widget.data.start;
    final last = widget.data.end.subtract(const Duration(days: 1));
    final at = (_picked ?? weeks.length - 1).clamp(0, weeks.length - 1);
    final df = DateFormat('d MMM');
    DateTime from(int i) =>
        DateTime(first.year, first.month, first.day + i * 7);
    // The last bar holds everything after the ones before it, so its label
    // runs to the end of the period.
    DateTime to(int i) => i == weeks.length - 1
        ? last
        : DateTime(first.year, first.month, first.day + i * 7 + 6);
    String span(int i) => DateUtils.isSameDay(from(i), to(i))
        ? df.format(from(i))
        : from(i).month == to(i).month
        ? '${from(i).day} to ${df.format(to(i))}'
        : '${df.format(from(i))} to ${df.format(to(i))}';
    final every = weeks.length <= 6 ? 1 : (weeks.length / 4).ceil();

    return UiCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(span(at), style: inter(13, 18, color: ui.dim)),
              ),
              RollingText(
                weeks[at].$2.show(),
                fromZero: false,
                style: sora(14, 20, color: ui.text),
              ),
            ],
          ),
          const SizedBox(height: 12),
          UiBars(
            height: 120,
            gap: weeks.length > 8 ? 5 : 10,
            selected: at,
            onSelect: (i) => setState(() => _picked = i),
            data: [
              for (var i = 0; i < weeks.length; i++)
                UiBarDatum(
                  label: i % every == 0 ? df.format(from(i)) : '',
                  value: weeks[i].$2.minor.toDouble(),
                  spoken: '${span(i)}, ${weeks[i].$2.show()}',
                ),
            ],
          ),
        ],
      ),
    );
  }
}
