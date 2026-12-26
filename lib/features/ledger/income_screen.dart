import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../../core/widgets/repeat_picker.dart';
import '../accounts/account_look.dart';
import '../accounts/account_picker_sheet.dart';
import '../accounts/account_repository.dart';
import '../expenses/expense_repository.dart' show monthBounds;
import '../expenses/recurring_schedule.dart';
import '../expenses/widgets/expense_tile.dart' show relativeDayLabel;
import '../reports/report_providers.dart';
import 'account_balance_provider.dart';
import 'cashflow_math.dart';
import 'ledger_repository.dart';

/// Groups [entries] by calendar month (1-12), preserving each group's
/// existing relative order. Generic and DB-agnostic so it's unit-testable
/// without a Drift row — used to split the full-year list into
/// per-month sections without touching how the data is fetched.
Map<int, List<T>> groupByMonth<T>(
  Iterable<T> entries,
  DateTime Function(T) dateOf,
) {
  final grouped = <int, List<T>>{};
  for (final e in entries) {
    grouped.putIfAbsent(dateOf(e).month, () => []).add(e);
  }
  return grouped;
}

/// Income (schema v15): six months as bars, one month's entries at a time, or
/// the whole year grouped by month. Reached from Profile.
///
/// Everything here is a pure UI-layer transform over the same all-time stream
/// [allIncomeProvider] already fetches — no new query.
class IncomeScreen extends ConsumerStatefulWidget {
  const IncomeScreen({super.key});

  @override
  ConsumerState<IncomeScreen> createState() => _IncomeScreenState();
}

class _IncomeScreenState extends ConsumerState<IncomeScreen> {
  bool _fullYear = false;
  final _now = DateTime.now();
  late DateTime _month = DateTime(_now.year, _now.month);

  @override
  Widget build(BuildContext context) {
    const title = 'Income';
    final actions = [
      UiIconButton(
        icon: Icons.add_rounded,
        label: 'Add income',
        background: UiPalette.primary,
        color: Colors.white,
        onTap: () => showIncomeEditSheet(context),
      ),
    ];
    return ref
        .watch(allIncomeProvider)
        .when(
          loading: () => UiStatePage(
            title: title,
            actions: actions,
            white: true,
            child: const UiLoading(),
          ),
          error: (e, _) => UiStatePage(
            title: title,
            actions: actions,
            white: true,
            child: UiError(
              message: "Couldn't load income.",
              onRetry: () => ref.invalidate(allIncomeProvider),
            ),
          ),
          data: (entries) => entries.isEmpty
              ? UiStatePage(
                  title: title,
                  actions: actions,
                  white: true,
                  child: UiEmpty(
                    icon: Icons.savings_rounded,
                    color: UiPalette.greenFill,
                    message:
                        'No income yet. Add your salary or anything else '
                        'that comes in.',
                    action: 'Add income',
                    onAction: () => showIncomeEditSheet(context),
                  ),
                )
              : UiPage(
                  title: title,
                  actions: actions,
                  white: true,
                  turn: _fullYear ? _now.year : _month,
                  children: _body(context, entries),
                ),
        );
  }

  List<Widget> _body(BuildContext context, List<LedgerEntryRow> entries) {
    final ui = context.ui;
    Money total(Iterable<LedgerEntryRow> l) =>
        l.fold(Money.zero, (sum, e) => sum + e.amount);
    List<LedgerEntryRow> inMonth(DateTime m) => [
      for (final e in entries)
        if (e.date.year == m.year && e.date.month == m.month) e,
    ];
    final months = [
      for (var i = 5; i >= 0; i--) DateTime(_now.year, _now.month - i),
    ];
    final totals = [for (final m in months) total(inMonth(m))];
    final at = months.indexOf(_month);
    final yearEntries = [
      for (final e in entries)
        if (e.date.year == _now.year) e,
    ];
    final shown = _fullYear ? yearEntries : inMonth(_month);
    final name = DateFormat(
      _month.year == _now.year ? 'MMMM' : 'MMMM yyyy',
    ).format(_month);

    return [
      Align(
        alignment: Alignment.centerLeft,
        child: SlideText(
          _fullYear ? '${_now.year}' : name,
          order: _fullYear ? DateTime(_now.year, 13) : _month,
          style: inter(14, 20, color: ui.dim),
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: RollingText(
            total(shown).show(),
            style: sora(46, 58, color: ui.text, tracking: -0.045),
          ),
        ),
      ),
      const SizedBox(height: 18),
      UiBars(
        height: 170,
        radius: 14,
        selected: _fullYear ? -1 : at,
        onSelect: (i) => setState(() {
          _month = months[i];
          _fullYear = false;
        }),
        barColor: tint(UiPalette.greenFill, 24),
        activeColor: UiPalette.greenFill,
        data: [
          for (var i = 0; i < months.length; i++)
            UiBarDatum(
              label: DateFormat.MMM().format(months[i]),
              value: totals[i].minor.toDouble(),
              spoken:
                  '${DateFormat.MMMM().format(months[i])}, ${totals[i].show()}',
            ),
        ],
      ),
      if (!_fullYear && total(shown).minor > 0) ...[
        const SizedBox(height: 17),
        Rise(
          index: 1,
          child: _LeftOver(month: _month, income: total(shown)),
        ),
      ],
      UiSection(
        'Received',
        inset: 0,
        action: _fullYear ? 'By month' : 'Full year',
        onAction: () => setState(() => _fullYear = !_fullYear),
      ),
      if (shown.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            _fullYear
                ? 'Nothing came in this year yet.'
                : 'Nothing came in during $name.',
            textAlign: TextAlign.center,
            style: inter(14, 20, color: ui.dim),
          ),
        )
      else if (!_fullYear)
        Rise(
          key: ValueKey(_month),
          index: 3,
          child: UiDivided(children: [for (final e in shown) _tile(e)]),
        )
      else
        for (final month in (groupByMonth(
          shown,
          (e) => e.date,
        ).entries.toList()..sort((a, b) => b.key.compareTo(a.key)))) ...[
          UiSection(
            DateFormat.MMMM().format(DateTime(_now.year, month.key)),
            size: 15,
            top: 6,
            inset: 0,
            trailing: Text(
              total(month.value).show(),
              style: sora(13, 20, weight: FontWeight.w600, color: ui.dim),
            ),
          ),
          UiDivided(children: [for (final e in month.value) _tile(e)]),
        ],
    ];
  }

  Widget _tile(LedgerEntryRow e) => _IncomeTile(key: ValueKey(e.id), entry: e);
}

/// What was left of one month's income after its spending.
class _LeftOver extends ConsumerWidget {
  const _LeftOver({required this.month, required this.income});

  final DateTime month;
  final Money income;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(reportProvider(monthBounds(month))).value;
    return UiHold(
      ready: report != null,
      child: report == null
          ? const SizedBox(height: 80)
          : _card(context, report.total),
    );
  }

  Widget _card(BuildContext context, Money spent) {
    final ui = context.ui;
    final left = income - spent;
    final rate = computeCashflow(
      income: income,
      expense: spent,
    ).savingsRatePercent;
    final over = left.minor < 0;
    final now = DateTime.now();
    final when = month.year == now.year && month.month == now.month
        ? 'this month'
        : 'in ${DateFormat.MMMM().format(month)}';
    final color = over ? UiPalette.amberFill : UiPalette.greenFill;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: tint(color, 13),
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          UiIconBox(
            Icons.savings_rounded,
            over ? const Color(0xFFB45309) : const Color(0xFF15803D),
            size: 48,
            radius: 17,
            solid: true,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RollingText(
                  over
                      ? '${left.abs().show()} more went out'
                      : '${left.show()} still with you',
                  fromZero: false,
                  maxLines: 2,
                  style: inter(15, 21, weight: FontWeight.w600, color: ui.text),
                ),
                Text(
                  over
                      ? 'You spent more than came in $when'
                      : '$rate% of what came in $when',
                  style: inter(13, 20, color: ui.text),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A drawn icon for common income names; anything else gets the piggy bank.
IconData incomeIcon(String? source) {
  final s = (source ?? '').toLowerCase();
  bool has(List<String> words) => words.any(s.contains);
  if (has(['salary', 'wage', 'payroll', 'job'])) return Icons.work_rounded;
  if (has(['freelance', 'consult', 'project'])) {
    return Icons.laptop_mac_rounded;
  }
  if (has(['rent', 'house'])) return Icons.home_rounded;
  if (has(['gift', 'bonus'])) return Icons.card_giftcard_rounded;
  if (has(['interest', 'dividend', 'invest'])) {
    return Icons.trending_up_rounded;
  }
  if (has(['refund', 'cashback'])) return Icons.replay_rounded;
  return Icons.savings_rounded;
}

class _IncomeTile extends ConsumerWidget {
  const _IncomeTile({super.key, required this.entry});
  final LedgerEntryRow entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountsByIdProvider)[entry.accountId];
    final title = entry.sourceLabel?.isNotEmpty == true
        ? entry.sourceLabel!
        : 'Income';
    final day = DateFormat('d MMMM').format(entry.date);
    return UiSwipeDelete(
      key: ValueKey('income-${entry.id}'),
      // No confirm dialog, same reasoning as expense delete: the swipe is
      // already deliberate, and undo is a real recovery, not just a warning.
      onDelete: () => _deleteWithUndo(context, ref, title),
      child: Squash(
        sx: 0.98,
        sy: 0.94,
        onTap: () => showIncomeEditSheet(context, existing: entry),
        child: UiRow(
          leading: UiIconBox(
            incomeIcon(entry.sourceLabel),
            UiPalette.greenFill,
            radius: 15,
          ),
          title: title,
          subtitle: account == null ? day : '$day, ${account.name}',
          amount: entry.amount.show(),
        ),
      ),
    );
  }

  void _deleteWithUndo(BuildContext context, WidgetRef ref, String title) {
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(ledgerRepositoryProvider);
    repo.delete(entry.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Deleted "$title"'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.restore(entry),
          ),
        ),
      );
  }
}

/// Create (no [existing]) or edit an income entry: amount, date, source
/// label, account, note, repeat.
///
/// Full screen with a review step, laid out like the transfer screen: same
/// account card, same keypad, same confirm-before-you-save pause.
/// [defaultAccountId] preselects an account for a new entry.
Future<int?> showIncomeEditSheet(
  BuildContext context, {
  LedgerEntryRow? existing,
  int? defaultAccountId,
  Recurrence? initialRecurrence,
}) {
  return Navigator.of(context).push<int>(
    MaterialPageRoute(
      builder: (_) => _IncomeEditScreen(
        existing: existing,
        defaultAccountId: defaultAccountId,
        initialRecurrence: initialRecurrence,
      ),
    ),
  );
}

/// Confirms one occurrence of a recurring income [template]: the screen
/// prefills from the template at [occurrence]'s date, the user reviews or
/// edits freely, and saving both logs the entry and advances the template's
/// schedule (`LedgerRepository.confirmIncome`) — the reviewed counterpart to
/// how a recurring expense confirms in one silent tap. Reached from the
/// Recurring screen and from the "Add" notification action.
Future<int?> showIncomeConfirmSheet(
  BuildContext context, {
  required LedgerEntryRow template,
  required DateTime occurrence,
}) {
  return Navigator.of(context).push<int>(
    MaterialPageRoute(
      builder: (_) => _IncomeEditScreen(
        confirmTemplate: template,
        confirmOccurrence: occurrence,
      ),
    ),
  );
}

/// The date field's starting value for [_IncomeEditScreen].
///
/// A due-or-past [confirmOccurrence] defaults to the scheduled day itself —
/// the normal confirm flow. An occurrence still in the future means this is
/// an early confirm ("Received early" on the Recurring screen): default to today, the
/// day it's actually being received, not the day it was scheduled for.
DateTime confirmSheetInitialDate({
  required DateTime? confirmOccurrence,
  required DateTime? existingDate,
  DateTime? now,
}) {
  final today = now ?? DateTime.now();
  if (confirmOccurrence != null && !confirmOccurrence.isAfter(today)) {
    return confirmOccurrence;
  }
  return existingDate ?? today;
}

class _IncomeEditScreen extends ConsumerStatefulWidget {
  const _IncomeEditScreen({
    this.existing,
    this.confirmTemplate,
    this.confirmOccurrence,
    this.defaultAccountId,
    this.initialRecurrence,
  });
  final LedgerEntryRow? existing;
  final int? defaultAccountId;
  final Recurrence? initialRecurrence;

  /// Both set together — see [showIncomeConfirmSheet].
  final LedgerEntryRow? confirmTemplate;
  final DateTime? confirmOccurrence;

  @override
  ConsumerState<_IncomeEditScreen> createState() => _IncomeEditScreenState();
}

class _IncomeEditScreenState extends ConsumerState<_IncomeEditScreen> {
  /// What to prefill from — the template being confirmed, or an existing
  /// entry being edited. Never both; [showIncomeConfirmSheet] never passes
  /// an [existing] alongside a template.
  LedgerEntryRow? get _source => widget.confirmTemplate ?? widget.existing;

  bool get _isConfirming => widget.confirmTemplate != null;

  late String _amount = seedAmount(_source?.amount);
  late final _sourceLabel = TextEditingController(
    text: _source?.sourceLabel ?? '',
  );
  late final _note = TextEditingController(text: _source?.note ?? '');
  late DateTime _date = confirmSheetInitialDate(
    confirmOccurrence: widget.confirmOccurrence,
    existingDate: widget.existing?.date,
  );
  late int? _accountId = _source == null
      ? widget.defaultAccountId
      : _source!.accountId;
  // A confirmed occurrence is never itself a template — recurrence is the
  // template's own property, edited only when editing the template directly
  // (existing != null, not confirming).
  late Recurrence? _recurrence = _isConfirming
      ? null
      : widget.existing == null
      ? widget.initialRecurrence
      : widget.existing!.recurrence;
  late DateTime? _recurrenceEndDate = _isConfirming
      ? null
      : widget.existing?.recurrenceEndDate;
  bool _saving = false;

  bool _done = false;

  /// True once the form has passed validation and is showing the
  /// confirm-before-you-save summary instead of the editable fields — same
  /// pattern as `_TransferScreenState._reviewing`.
  bool _reviewing = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _sourceLabel.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
    );
    if (picked == null) return;
    setState(() => _date = picked);
  }

  /// Shared by the review step and the save, so the review never waves
  /// through something the save would then reject.
  String? _validate() {
    final amount = Money.parse(_amount);
    if (amount.minor <= 0) return 'Enter an amount';
    return null;
  }

  void _proceedToReview() {
    final error = _validate();
    if (error != null) {
      showUiToast(context, error);
      return;
    }
    setState(() => _reviewing = true);
  }

  Future<void> _save() async {
    final error = _validate();
    if (error != null) {
      showUiToast(context, error);
      return;
    }
    setState(() => _saving = true);
    final amount = Money.parse(_amount);
    final repo = ref.read(ledgerRepositoryProvider);
    final sourceLabel = _sourceLabel.text.trim();
    final note = _note.text.trim();

    if (_isConfirming) {
      await repo.confirmIncome(
        widget.confirmTemplate!,
        widget.confirmOccurrence!,
        amount: amount,
        date: _date,
        accountId: _accountId,
        sourceLabel: sourceLabel.isEmpty ? null : sourceLabel,
        note: note.isEmpty ? null : note,
      );
      await _finish(widget.confirmTemplate!.id);
      return;
    }

    // A changed schedule (or a template that never had a pointer, as a
    // pre-recurring row wouldn't) earns a fresh next-due date; an unchanged
    // one keeps its existing pointer rather than resetting it.
    final previous = widget.existing;
    final scheduleChanged =
        _recurrence != previous?.recurrence ||
        _recurrenceEndDate != previous?.recurrenceEndDate ||
        previous?.nextDueDate == null;
    final nextDue = _recurrence == null
        ? null
        : scheduleChanged
        ? firstDueDate(_date, _recurrence, endDate: _recurrenceEndDate)
        : previous!.nextDueDate;

    final int id;
    if (_isEdit) {
      final existing = widget.existing!;
      id = existing.id;
      if (existing.templateOnly || existing.isRecurring) {
        // Already its own template row, or a legacy pre-split shared-row
        // template (kept as-is — forward-only fix, see
        // `LedgerRepository.addIncomeWithRecurrence`'s doc comment) — safe
        // to edit every field on this same row.
        await repo.update(
          id,
          amount: amount,
          date: _date,
          accountId: _accountId,
          clearAccount: _accountId == null,
          sourceLabel: sourceLabel.isEmpty ? null : sourceLabel,
          note: note.isEmpty ? null : note,
          isRecurring: _recurrence != null && nextDue != null,
          recurrence: Value(_recurrence),
          nextDueDate: Value(nextDue),
          recurrenceEndDate: Value(_recurrenceEndDate),
        );
      } else {
        // A genuinely plain income entry — turning "Repeat" on here must
        // not turn this historical transaction into the shared template row.
        await repo.updateIncomeWithRecurrence(
          id: id,
          amount: amount,
          date: _date,
          accountId: _accountId,
          clearAccount: _accountId == null,
          sourceLabel: sourceLabel.isEmpty ? null : sourceLabel,
          note: note.isEmpty ? null : note,
          recurrence: _recurrence,
          nextDueDate: nextDue,
          recurrenceEndDate: _recurrenceEndDate,
        );
      }
    } else {
      id = await repo.addIncomeWithRecurrence(
        amount: amount,
        date: _date,
        accountId: _accountId,
        sourceLabel: sourceLabel.isEmpty ? null : sourceLabel,
        note: note.isEmpty ? null : note,
        recurrence: _recurrence,
        nextDueDate: nextDue,
        recurrenceEndDate: _recurrenceEndDate,
      );
    }
    await _finish(id);
  }

  Future<void> _finish(int id) async {
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick(context, id);
  }

  Future<void> _confirmDelete() async {
    final entry = widget.existing!;
    final confirmed = await confirmUiDelete(
      context,
      title: 'Delete this income?',
      message: 'You would need to enter it again to get it back.',
      item: (
        leading: UiIconBox(
          incomeIcon(entry.sourceLabel),
          UiPalette.greenFill,
          solid: true,
          size: 42,
        ),
        title: entry.sourceLabel ?? 'Income',
        subtitle: DateFormat('d MMMM y').format(entry.date),
        amount: '+${entry.amount.show()}',
      ),
    );
    if (!confirmed) return;
    await ref.read(ledgerRepositoryProvider).delete(widget.existing!.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _openAccountPicker(
    List<AccountRow> accounts,
    Map<int, Money> balances,
  ) async {
    final chosen = await showAccountPickerSheet(
      context,
      accounts: accounts,
      selected: _accountId,
      balances: balances,
    );
    if (chosen == null || !mounted) return;
    setState(() => _accountId = chosen == noAccountChoice ? null : chosen);
  }

  Future<void> _editText(
    TextEditingController text,
    String title,
    String hint,
  ) async {
    final typed = await showUiTextSheet(
      context,
      title: title,
      initial: text.text,
      hint: hint,
    );
    if (typed != null && mounted) setState(() => text.text = typed);
  }

  @override
  Widget build(BuildContext context) {
    final accounts =
        ref.watch(activeAccountsProvider).value ?? const <AccountRow>[];
    final account = accounts
        .where((a) => a.id == _accountId)
        .cast<AccountRow?>()
        .firstOrNull;
    return UiBackGuard(
      canPop: !_reviewing,
      onBack: () => setState(() => _reviewing = false),
      child: _reviewing ? _review(account) : _form(context, accounts, account),
    );
  }

  Widget _form(
    BuildContext context,
    List<AccountRow> accounts,
    AccountRow? account,
  ) {
    final ui = context.ui;
    final balances = ref.watch(accountBalancesProvider);
    final balance = balances[_accountId];
    final source = _sourceLabel.text.trim();
    final note = _note.text.trim();
    return UiFillPage(
      title: _isConfirming
          ? 'Confirm income'
          : _isEdit
          ? 'Edit income'
          : 'Add income',
      close: true,
      actions: [
        if (_isEdit)
          UiIconButton(
            icon: Icons.delete_rounded,
            label: 'Delete entry',
            onTap: _confirmDelete,
          ),
      ],
      children: [
        Rise(
          child: UiChoiceCard(
            label: 'From',
            leading: UiIconBox(
              incomeIcon(source),
              UiPalette.greenFill,
              size: 46,
              radius: 16,
              solid: source.isNotEmpty,
            ),
            title: source.isEmpty ? 'Who it came from' : source,
            subtitle: source.isEmpty ? 'Salary, Freelance' : null,
            onTap: () => _editText(_sourceLabel, 'Source', 'Salary, Freelance'),
          ),
        ),
        const SizedBox(height: 8),
        Rise(
          index: 1,
          child: UiChoiceCard(
            label: 'Into',
            leading: account == null
                ? UiIconBox(
                    Icons.account_balance_wallet_rounded,
                    ui.dim,
                    size: 46,
                    radius: 16,
                  )
                : AccountBox(account, size: 46, radius: 16, solid: true),
            title: account?.name ?? 'No account',
            subtitle: account == null || balance == null
                ? null
                : '${balance.show()} now',
            onTap: () => _openAccountPicker(accounts, balances),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Center(child: UiAmount(_amount, size: 60, lineHeight: 74)),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            UiChip(
              icon: Icons.calendar_month_rounded,
              label: relativeDayLabel(_date),
              semanticLabel: 'Date, ${DateFormat('d MMMM y').format(_date)}',
              onTap: _pickDate,
            ),
            // Recurrence belongs to the template, not to one confirmed
            // occurrence — hidden while confirming.
            if (!_isConfirming)
              UiChip(
                icon: Icons.repeat_rounded,
                label: _recurrence == null
                    ? 'Repeat'
                    : recurrenceLabel(_recurrence!),
                onTap: () => showRepeatPickerSheet(
                  context,
                  recurrence: _recurrence,
                  endDate: _recurrenceEndDate,
                  anchorDate: _date,
                  onRecurrenceChanged: (r) => setState(() => _recurrence = r),
                  onEndDateChanged: (d) =>
                      setState(() => _recurrenceEndDate = d),
                ),
              ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: UiChip(
                icon: Icons.notes_rounded,
                label: note.isEmpty ? 'Add a note' : note,
                onTap: () => _editText(_note, 'Note', 'What it was for'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        UiKeypad(
          onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
        ),
        const SizedBox(height: 12),
        UiCta(label: 'Review income', onTap: _proceedToReview),
      ],
    );
  }

  Widget _review(AccountRow? account) {
    final source = _sourceLabel.text.trim();
    final note = _note.text.trim();
    return UiFillPage(
      title: 'Review income',
      onBack: () => setState(() => _reviewing = false),
      children: [
        UiReview(
          caption: 'Coming in',
          amount: Money.parse(_amount).show(),
          facts: [
            if (source.isNotEmpty) ('From', source),
            ('Into', account?.name ?? 'No account'),
            ('Date', DateFormat('d MMMM y').format(_date)),
            if (!_isConfirming && _recurrence != null)
              ('Repeat', recurrenceLabel(_recurrence!)),
            if (note.isNotEmpty) ('Note', note),
          ],
        ),
        const Spacer(),
        const SizedBox(height: 20),
        UiCta(
          label: _isEdit ? 'Save changes' : 'Confirm income',
          done: _done,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}
