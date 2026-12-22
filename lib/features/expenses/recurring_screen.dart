import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show OverflowBoxFit;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../home/dashboard_providers.dart';
import '../ledger/income_screen.dart'
    show incomeIcon, showIncomeConfirmSheet, showIncomeEditSheet;
import '../ledger/ledger_repository.dart';
import 'quick_add_screen.dart';
import 'recurring_repository.dart';
import 'recurring_schedule.dart';
import 'widgets/expense_tile.dart' show dayInline;

/// Recurring expenses and income: the next two weeks at a glance, what is
/// waiting to be confirmed, and everything scheduled (FR-7; income added
/// schema v21).
///
/// Confirming is always a user action — the app never logs an occurrence on
/// its own (the locked PRD decision, for both kinds). Missed occurrences are
/// not collapsed into one: three unconfirmed weeks really were three
/// payments, so each gets its own confirm-or-skip decision.
class RecurringScreen extends ConsumerStatefulWidget {
  const RecurringScreen({super.key});

  @override
  ConsumerState<RecurringScreen> createState() => _RecurringScreenState();
}

/// One repeating expense or income, reduced to what this screen draws and
/// does. Both kinds go through it, so they can't drift into different looks.
class _Item {
  const _Item({
    required this.key,
    required this.title,
    required this.amount,
    required this.color,
    required this.icon,
    required this.recurrence,
    required this.next,
    required this.ends,
    required this.anchorDay,
    required this.pending,
    required this.onLog,
    required this.onSkip,
    required this.onEdit,
    required this.onStop,
    this.onEarly,
  });

  final String key;
  final String title;
  final Money amount;
  final Color color;
  final Widget Function(double size, Color color) icon;
  final Recurrence? recurrence;
  final DateTime? next;
  final DateTime? ends;
  final int anchorDay;

  /// Waiting on the user, oldest first. Only the oldest is actionable: the
  /// series is tracked by a single pointer, so resolving them out of order
  /// would mean silently swallowing the ones skipped over.
  final List<DateTime> pending;

  final void Function(DateTime) onLog;
  final void Function(DateTime) onSkip;
  final VoidCallback onEdit;
  final VoidCallback onStop;

  /// Income only: log the next one before its date. An expense's "next due"
  /// is a bill still owed, not something that can arrive ahead of schedule.
  final void Function(DateTime)? onEarly;

  Widget box({double size = 44, double radius = 15, bool solid = false}) =>
      Builder(
        builder: (context) => Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: solid ? color : tint(color),
            borderRadius: BorderRadius.circular(radius),
          ),
          child: icon(
            (size / 2).roundToDouble(),
            solid ? onSolid(color) : context.ui.icon(color),
          ),
        ),
      );
}

class _RecurringScreenState extends ConsumerState<RecurringScreen> {
  List<_Item> _expenseItems(List<RecurringSeries> series) {
    final byId = ref.watch(categoriesByIdProvider);
    final repo = ref.read(recurringRepositoryProvider);
    return [
      for (final (:template, :pending) in series)
        () {
          final category = byId[template.categoryId];
          final title = template.note?.isNotEmpty == true
              ? template.note!
              : (category?.name ?? 'Expense');
          return _Item(
            key: 'e${template.id}',
            title: title,
            amount: template.amount,
            color: category?.color ?? const Color(0xFF64748B),
            icon: (size, color) =>
                CategoryIcon(category?.icon ?? '🔁', size: size, color: color),
            recurrence: template.recurrence,
            next: template.nextDueDate,
            ends: template.recurrenceEndDate,
            anchorDay: template.date.day,
            pending: pending,
            onLog: (d) => repo.confirm(template, d),
            onSkip: (d) => repo.skip(template, d),
            onEdit: () => openQuickAddScreen(context, editing: template),
            onStop: () => _stop(
              title,
              'expense',
              () => ref.read(recurringRepositoryProvider).cancel(template),
            ),
          );
        }(),
    ];
  }

  /// One real difference from expenses: confirming always opens a reviewable,
  /// prefilled form rather than logging in one silent tap — see
  /// `LedgerRepository.confirmIncome`'s doc comment for why.
  List<_Item> _incomeItems(List<IncomeRecurringSeries> series) => [
    for (final (:template, :pending) in series)
      () {
        final title = template.sourceLabel?.isNotEmpty == true
            ? template.sourceLabel!
            : 'Income';
        void review(DateTime d) =>
            showIncomeConfirmSheet(context, template: template, occurrence: d);
        return _Item(
          key: 'i${template.id}',
          title: title,
          amount: template.amount,
          color: UiPalette.greenFill,
          icon: (size, color) =>
              Icon(incomeIcon(template.sourceLabel), size: size, color: color),
          recurrence: template.recurrence,
          next: template.nextDueDate,
          ends: template.recurrenceEndDate,
          anchorDay: template.date.day,
          pending: pending,
          onLog: review,
          onSkip: (d) =>
              ref.read(ledgerRepositoryProvider).skipIncome(template, d),
          onEdit: () => showIncomeEditSheet(context, existing: template),
          onStop: () => _stop(
            title,
            'income',
            () => ref
                .read(ledgerRepositoryProvider)
                .cancelIncomeRecurrence(template),
          ),
          onEarly: review,
        );
      }(),
  ];

  Future<void> _stop(
    String title,
    String kind,
    Future<void> Function() cancel,
  ) async {
    final stop = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Stop repeating?'),
        content: Text(
          '"$title" will stop reminding you. The $kind you already logged '
          'stays in your history.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialog).pop(false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(true),
            child: const Text('Stop'),
          ),
        ],
      ),
    );
    if (stop ?? false) await cancel();
  }

  void _add() => showUiSheet<void>(
    context,
    title: 'What repeats?',
    builder: (sheet) {
      void then(VoidCallback open) {
        Navigator.of(sheet).pop();
        open();
      }

      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          UiOption(
            icon: Icons.receipt_long_rounded,
            title: 'A payment',
            subtitle: 'Rent, an EMI, a subscription',
            onTap: () => then(
              () => openQuickAddScreen(
                context,
                initialRecurrence: Recurrence.monthly,
              ),
            ),
          ),
          UiOption(
            icon: Icons.savings_rounded,
            color: UiPalette.greenFill,
            title: 'Income',
            subtitle: 'Salary, rent you receive',
            onTap: () => then(
              () => showIncomeEditSheet(
                context,
                initialRecurrence: Recurrence.monthly,
              ),
            ),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    const title = 'Recurring';
    final expenses = ref.watch(recurringSeriesProvider);
    final income = ref.watch(incomeRecurringSeriesProvider);
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add something that repeats',
        background: context.ui.fill,
        onTap: _add,
      ),
    ];
    if (!expenses.hasValue || !income.hasValue) {
      return UiStatePage(
        title: title,
        actions: actions,
        white: true,
        child: expenses.hasError || income.hasError
            ? UiError(
                message: "Couldn't load what repeats.",
                onRetry: () {
                  ref.invalidate(recurringSeriesProvider);
                  ref.invalidate(incomeRecurringSeriesProvider);
                },
              )
            : const UiLoading(),
      );
    }

    final payments = _expenseItems(expenses.value!);
    final earnings = _incomeItems(income.value!);
    if (payments.isEmpty && earnings.isEmpty) {
      return UiStatePage(
        title: title,
        actions: actions,
        white: true,
        child: UiEmpty(
          icon: Icons.repeat_rounded,
          message:
              'Nothing repeats yet. Add rent, a subscription or your salary '
              "and you'll be reminded when it's due.",
          action: 'Add something that repeats',
          onAction: _add,
        ),
      );
    }
    return UiPage(
      title: title,
      actions: actions,
      white: true,
      children: _body(context, payments, earnings),
    );
  }

  List<Widget> _body(
    BuildContext context,
    List<_Item> payments,
    List<_Item> earnings,
  ) {
    final ui = context.ui;
    final all = [...payments, ...earnings];
    List<_Item> live(List<_Item> l) => [
      for (final i in l)
        if (i.next != null && i.recurrence != null) i,
    ];
    final due = [
      for (final i in all)
        if (i.pending.isNotEmpty) i,
    ]..sort((a, b) => a.pending.first.compareTo(b.pending.first));
    List<_Item> waiting(List<_Item> l) =>
        [
          for (final i in l)
            if (i.pending.isEmpty) i,
        ]..sort(
          (a, b) =>
              (a.next ?? DateTime(9999)).compareTo(b.next ?? DateTime(9999)),
        );
    final running = live(payments);
    final (monthly, exact) = _perMonth(running);
    final sections = [
      ('Scheduled', waiting(payments)),
      ('Money in', waiting(earnings)),
    ];
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exact ? 'Every month' : 'About every month',
                  style: inter(14, 20, color: ui.dim),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: RollingText(
                    monthly.show(),
                    style: sora(40, 52, color: ui.text, tracking: -0.04),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              running.length == 1 ? '1 payment' : '${running.length} payments',
              style: inter(13, 18, color: ui.dim),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      _TwoWeeks(items: live(all)),
      const SizedBox(height: 20),
      if (due.isNotEmpty) ...[
        const UiSection('Waiting for you', top: 0, inset: 0, bottom: 0),
        for (final (i, item) in due.indexed)
          Padding(
            key: ValueKey('${item.key}-${item.pending.first}'),
            padding: const EdgeInsets.only(bottom: 10),
            child: Rise(
              index: i,
              child: _DueRow(item: item, onTap: () => _open(item)),
            ),
          ),
      ],
      for (final (i, (title, items)) in sections.indexed)
        if (items.isNotEmpty) ...[
          UiSection(
            title,
            // The last waiting row already leaves ten of the fourteen.
            top: i > 0
                ? 14
                : due.isEmpty
                ? 0
                : 4,
            inset: 0,
            bottom: 0,
          ),
          UiDivided(
            children: [
              for (final item in items)
                Squash(
                  key: ValueKey(item.key),
                  sx: 0.98,
                  sy: 0.94,
                  onTap: () => _open(item),
                  child: UiRow(
                    leading: item.box(),
                    title: item.title,
                    subtitle: _schedule(item),
                    amount: item.amount.show(),
                  ),
                ),
            ],
          ),
        ],
    ];
  }

  void _open(_Item item) {
    final next = item.next;
    void then(BuildContext sheet, VoidCallback action) {
      Navigator.of(sheet).pop();
      action();
    }

    showUiSheet<void>(
      context,
      title: item.title,
      builder: (sheet) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                [
                  '${item.amount.show()}, ${_schedule(item)}',
                  if (item.pending.length > 1)
                    'Waiting: ${item.pending.map(dayInline).join(', ')}',
                ].join('\n'),
                style: inter(14, 20, color: sheet.ui.dim),
              ),
            ),
            if (item.onEarly != null && item.pending.isEmpty && next != null)
              UiOption(
                icon: Icons.event_available_rounded,
                color: UiPalette.greenFill,
                title: 'Received early',
                subtitle: 'Log the one due ${_soon(next)} now',
                onTap: () => then(sheet, () => item.onEarly!(next)),
              ),
            UiOption(
              icon: Icons.edit_rounded,
              title: 'Edit',
              onTap: () => then(sheet, item.onEdit),
            ),
            UiOption(
              icon: Icons.event_busy_rounded,
              title: 'Stop repeating',
              danger: true,
              onTap: () => then(sheet, item.onStop),
            ),
          ],
        ),
      ),
    );
  }
}

String _every(Recurrence? r) => switch (r) {
  Recurrence.daily => 'Every day',
  Recurrence.weekly => 'Every week',
  Recurrence.monthly => 'Every month',
  null => '',
};

/// "2 Jan" for a coming date; the year only once it's far enough off to be
/// unclear.
String _soon(DateTime d) => DateFormat(
  d.difference(DateTime.now()).inDays > 300 ? 'd MMM y' : 'd MMM',
).format(d);

String _schedule(_Item item) => [
  _every(item.recurrence),
  // A pre-v10 row can be flagged recurring with nothing scheduled; say so
  // rather than showing a blank date.
  if (item.next == null)
    'no date set'
  else if (item.pending.isEmpty)
    'next ${_soon(item.next!)}',
  if (item.ends != null) 'ends ${_soon(item.ends!)}',
].where((s) => s.isNotEmpty).join(', ');

/// What everything adds up to in a month, and whether that is exact — daily
/// and weekly series only average out to a monthly figure, by the same rule
/// as `monthlySubscriptionsTotal` on the Insights screen.
(Money, bool) _perMonth(List<_Item> items) {
  var minor = 0.0;
  var exact = true;
  for (final i in items) {
    switch (i.recurrence!) {
      case Recurrence.monthly:
        minor += i.amount.minor;
      case Recurrence.weekly:
        minor += i.amount.minor * 365 / 12 / 7;
        exact = false;
      case Recurrence.daily:
        minor += i.amount.minor * 365 / 12;
        exact = false;
    }
  }
  // Averages are shown to the rupee; the paise would be made up.
  final m = exact ? minor.round() : (minor / 100).round() * 100;
  return (Money.fromMinor(m), exact);
}

/// This week and the next, with a dot in each payment's colour on its day.
class _TwoWeeks extends StatelessWidget {
  const _TwoWeeks({required this.items});

  final List<_Item> items;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    final days = [
      for (var i = 0; i < 14; i++)
        DateTime(monday.year, monday.month, monday.day + i),
    ];
    final dots = <DateTime, List<_Item>>{};
    for (final item in items) {
      for (final d in pendingOccurrences(
        nextDueDate: item.next,
        recurrence: item.recurrence,
        endDate: item.ends,
        anchorDay: item.anchorDay,
        now: days.last,
        max: 400,
      )) {
        (dots[DateTime(d.year, d.month, d.day)] ??= []).add(item);
      }
    }
    Widget day(int i) {
      final d = days[i];
      final on = dots[d] ?? const <_Item>[];
      final today = DateUtils.isSameDay(d, now);
      return Expanded(
        child: Semantics(
          label:
              '${DateFormat('EEEE d MMMM').format(d)}'
              '${today ? ', today' : ''}'
              '${on.isEmpty ? '' : ', ${on.map((e) => e.title).join(', ')}'}',
          excludeSemantics: true,
          child: Container(
            constraints: const BoxConstraints(minHeight: 56),
            decoration: BoxDecoration(
              color: today ? ui.fill : null,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${d.day}',
                  style: inter(
                    14,
                    20,
                    weight: today ? FontWeight.w700 : FontWeight.w400,
                    // The month after this one sits back a little.
                    color: d.month == now.month && d.year == now.year
                        ? ui.text
                        : ui.dim,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  height: 8,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (final (n, item) in on.take(3).indexed) ...[
                        if (n > 0) const SizedBox(width: 3),
                        Rise(
                          index: i,
                          child: Container(
                            width: on.length > 1 ? 6 : 8,
                            height: on.length > 1 ? 6 : 8,
                            decoration: BoxDecoration(
                              color: item.color,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, box) => OverflowBox(
        // The outer numbers line up with the text above, so the cells
        // reach a little past the margin.
        maxWidth: box.maxWidth + 12,
        fit: OverflowBoxFit.deferToChild,
        child: Column(
          children: [
            Row(children: [for (var i = 0; i < 7; i++) day(i)]),
            Row(children: [for (var i = 7; i < 14; i++) day(i)]),
          ],
        ),
      ),
    );
  }
}

/// One series with something waiting: tick logs the oldest, cross skips it.
class _DueRow extends StatefulWidget {
  const _DueRow({required this.item, required this.onTap});

  final _Item item;
  final VoidCallback onTap;

  @override
  State<_DueRow> createState() => _DueRowState();
}

class _DueRowState extends State<_DueRow> {
  /// Set by the first tap, so a second one can't log the next occurrence
  /// before this row has gone.
  bool _busy = false;

  @override
  void didUpdateWidget(_DueRow old) {
    super.didUpdateWidget(old);
    if (old.item.pending.first != widget.item.pending.first) _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    final item = widget.item;
    final oldest = item.pending.first;
    final more = item.pending.length - 1;
    // Income opens a form that may be closed without saving, so its row stays
    // usable; an expense is logged there and then.
    final once = item.onEarly == null;
    void act(void Function(DateTime) f, {required bool locks}) {
      if (_busy) return;
      if (locks) setState(() => _busy = true);
      f(oldest);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(12, 4, 10, 4),
      decoration: BoxDecoration(
        color: tint(item.color),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          Expanded(
            child: Squash(
              sx: 0.97,
              sy: 0.93,
              onTap: widget.onTap,
              child: UiRow(
                leading: item.box(size: 46, radius: 16, solid: true),
                title: item.title,
                subtitle:
                    '${item.amount.show()}, due ${dayInline(oldest)}'
                    '${more == 0 ? '' : ', $more more'}',
                subtitleColor: ui.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Squash(
            onTap: () => act(item.onSkip, locks: true),
            label: 'Skip ${item.title}, due ${dayInline(oldest)}',
            sx: 0.86,
            sy: 0.82,
            child: Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: ui.card2,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(Icons.close_rounded, size: 22, color: ui.text),
            ),
          ),
          const SizedBox(width: 8),
          Squash(
            onTap: () => act(item.onLog, locks: once),
            label: 'Log ${item.title}, due ${dayInline(oldest)}',
            sx: 0.86,
            sy: 0.82,
            child: Container(
              width: 60,
              height: 48,
              decoration: BoxDecoration(
                color: item.color,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Icon(
                Icons.check_rounded,
                size: 24,
                color: onSolid(item.color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
