import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_look.dart';
import '../accounts/account_picker_sheet.dart';
import '../accounts/account_repository.dart';
import '../expenses/widgets/expense_tile.dart' show relativeDayLabel;
import 'account_balance_provider.dart';
import 'ledger_repository.dart';

/// Move money between two of the user's own accounts (Phase 6). Neither
/// side is spend or income — see [LedgerEntries]'s `kind` doc comment.
///
/// Full screen with a review step rather than a bottom sheet: a transfer
/// benefits from a "did I get this right" pause a single-tap save doesn't
/// offer.
Future<int?> showTransferEditSheet(
  BuildContext context, {
  LedgerEntryRow? existing,
  int? defaultFromAccountId,
  int? defaultToAccountId,
}) {
  return Navigator.of(context).push<int>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => _TransferScreen(
        existing: existing,
        defaultFromAccountId: defaultFromAccountId,
        defaultToAccountId: defaultToAccountId,
      ),
    ),
  );
}

class _TransferScreen extends ConsumerStatefulWidget {
  const _TransferScreen({
    this.existing,
    this.defaultFromAccountId,
    this.defaultToAccountId,
  });
  final LedgerEntryRow? existing;
  final int? defaultFromAccountId;
  final int? defaultToAccountId;

  @override
  ConsumerState<_TransferScreen> createState() => _TransferScreenState();
}

class _TransferScreenState extends ConsumerState<_TransferScreen> {
  late String _amount = seedAmount(widget.existing?.amount);
  late final _note = TextEditingController(text: widget.existing?.note ?? '');
  late DateTime _date = widget.existing?.date ?? DateTime.now();
  late int? _fromAccountId =
      widget.existing?.accountId ?? widget.defaultFromAccountId;
  late int? _toAccountId =
      widget.existing?.counterAccountId ?? widget.defaultToAccountId;
  bool _saving = false;

  bool _done = false;

  /// True once the form has passed validation and is showing the
  /// confirm-before-you-save summary instead of the editable fields.
  bool _reviewing = false;

  bool get _isEdit => widget.existing != null;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _swap() => setState(() {
    final from = _fromAccountId;
    _fromAccountId = _toAccountId;
    _toAccountId = from;
  });

  Future<void> _editNote() async {
    final text = await showUiTextSheet(
      context,
      title: 'Note',
      initial: _note.text,
      hint: 'What it was for',
    );
    if (text != null && mounted) setState(() => _note.text = text);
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

  Future<void> _pickFrom(
    List<AccountRow> accounts,
    Map<int, Money> balances,
  ) async {
    final chosen = await showAccountPickerSheet(
      context,
      accounts: accounts,
      balances: balances,
      selected: _fromAccountId,
      allowNone: false,
      exclude: _toAccountId == null ? const {} : {_toAccountId!},
      title: 'From account',
    );
    if (chosen == null || !mounted) return;
    setState(() => _fromAccountId = chosen);
  }

  Future<void> _pickTo(
    List<AccountRow> accounts,
    Map<int, Money> balances,
  ) async {
    final chosen = await showAccountPickerSheet(
      context,
      accounts: accounts,
      balances: balances,
      selected: _toAccountId,
      allowNone: false,
      exclude: _fromAccountId == null ? const {} : {_fromAccountId!},
      title: 'To account',
    );
    if (chosen == null || !mounted) return;
    setState(() => _toAccountId = chosen);
  }

  /// Shared by the review step and the save, so the review never waves
  /// through something the save would then reject.
  String? _validate() {
    final amount = Money.parse(_amount);
    if (amount.minor <= 0) return 'Enter an amount';
    if (_fromAccountId == null || _toAccountId == null) {
      return 'Pick both accounts';
    }
    if (_fromAccountId == _toAccountId) return 'Pick two different accounts';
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
    final note = _note.text.trim();
    final int id;
    if (_isEdit) {
      id = widget.existing!.id;
      await repo.update(
        id,
        amount: amount,
        date: _date,
        accountId: _fromAccountId,
        counterAccountId: _toAccountId,
        note: note.isEmpty ? null : note,
      );
    } else {
      id = await repo.addTransfer(
        amount: amount,
        date: _date,
        fromAccountId: _fromAccountId!,
        toAccountId: _toAccountId!,
        note: note.isEmpty ? null : note,
      );
    }
    if (!mounted) return;
    setState(() => _done = true);
    await closeAfterTick(context, id);
  }

  Future<void> _confirmDelete(AccountRow? from, AccountRow? to) async {
    final entry = widget.existing!;
    final confirmed = await confirmUiDelete(
      context,
      title: 'Delete this transfer?',
      message: 'Both balances go back to what they were without it.',
      item: (
        leading: const UiIconBox(
          Icons.swap_horiz_rounded,
          UiPalette.primary,
          solid: true,
          size: 42,
        ),
        title: from == null || to == null
            ? 'Transfer'
            : '${from.name} to ${to.name}',
        subtitle: DateFormat('d MMMM y').format(entry.date),
        amount: entry.amount.show(),
      ),
    );
    if (!confirmed) return;
    await ref.read(ledgerRepositoryProvider).delete(widget.existing!.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final accounts =
        ref.watch(activeAccountsProvider).value ?? const <AccountRow>[];
    AccountRow? find(int? id) =>
        accounts.where((a) => a.id == id).cast<AccountRow?>().firstOrNull;
    final from = find(_fromAccountId);
    final to = find(_toAccountId);
    return PopScope(
      canPop: !_reviewing,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _reviewing = false);
      },
      child: _reviewing
          ? _review(from, to)
          : _form(context, accounts, from, to),
    );
  }

  Widget _form(
    BuildContext context,
    List<AccountRow> accounts,
    AccountRow? from,
    AccountRow? to,
  ) {
    final ui = context.ui;
    final balances = ref.watch(accountBalancesProvider);
    Widget card(String label, AccountRow? a, String after, VoidCallback pick) =>
        UiChoiceCard(
          label: label,
          leading: a == null
              ? UiIconBox(
                  Icons.account_balance_wallet_rounded,
                  ui.dim,
                  size: 46,
                  radius: 16,
                )
              : AccountBox(a, size: 46, radius: 16, solid: true),
          title: a?.name ?? 'Pick an account',
          subtitle: a == null
              ? null
              : '${(balances[a.id] ?? Money.zero).show()} $after',
          onTap: pick,
        );
    final note = _note.text.trim();
    final today = DateUtils.isSameDay(_date, DateTime.now());
    return UiFillPage(
      title: _isEdit ? 'Edit transfer' : 'Transfer money',
      close: true,
      actions: [
        if (_isEdit)
          UiIconButton(
            icon: Icons.delete_rounded,
            label: 'Delete transfer',
            onTap: () => _confirmDelete(from, to),
          ),
      ],
      children: [
        Stack(
          alignment: Alignment.centerRight,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Rise(
                  child: card(
                    'From',
                    from,
                    'available',
                    () => _pickFrom(accounts, balances),
                  ),
                ),
                const SizedBox(height: 8),
                Rise(
                  index: 1,
                  child: card(
                    'To',
                    to,
                    'now',
                    () => _pickTo(accounts, balances),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: _SwapButton(onTap: _swap),
            ),
          ],
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 12),
            child: Center(child: UiAmount(_amount, size: 60, lineHeight: 74)),
          ),
        ),
        Row(
          children: [
            UiChip(
              icon: Icons.calendar_month_rounded,
              label: today ? 'Today' : relativeDayLabel(_date),
              semanticLabel: 'Date, ${DateFormat('d MMMM y').format(_date)}',
              onTap: _pickDate,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: UiChip(
                icon: Icons.notes_rounded,
                label: note.isEmpty ? 'Add a note' : note,
                onTap: _editNote,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        UiKeypad(
          onKey: (k) => setState(() => _amount = applyAmountKey(_amount, k)),
        ),
        const SizedBox(height: 12),
        UiCta(
          label: _isEdit ? 'Review changes' : 'Transfer',
          onTap: _proceedToReview,
        ),
      ],
    );
  }

  Widget _review(AccountRow? from, AccountRow? to) {
    final note = _note.text.trim();
    return UiFillPage(
      title: 'Review transfer',
      onBack: () => setState(() => _reviewing = false),
      children: [
        UiReview(
          caption: 'You are moving',
          amount: Money.parse(_amount).show(),
          facts: [
            ('From', from?.name ?? ''),
            ('To', to?.name ?? ''),
            ('Date', DateFormat('d MMMM y').format(_date)),
            if (note.isNotEmpty) ('Note', note),
          ],
        ),
        const Spacer(),
        const SizedBox(height: 20),
        UiCta(
          label: _isEdit ? 'Save changes' : 'Confirm transfer',
          done: _done,
          onTap: _saving ? null : _save,
        ),
      ],
    );
  }
}

/// Sits between the two accounts and spins half a turn each time they swap.
class _SwapButton extends StatefulWidget {
  const _SwapButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_SwapButton> createState() => _SwapButtonState();
}

class _SwapButtonState extends State<_SwapButton> {
  double _turns = 0;

  @override
  Widget build(BuildContext context) => Squash(
    onTap: () {
      setState(() => _turns += 0.5);
      widget.onTap();
    },
    label: 'Swap the two accounts',
    sx: 0.84,
    sy: 0.8,
    child: Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: context.ui.bg,
        borderRadius: BorderRadius.circular(27),
      ),
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: UiPalette.primary,
          borderRadius: BorderRadius.circular(21),
        ),
        child: AnimatedRotation(
          turns: _turns,
          duration: context.calm
              ? Duration.zero
              : const Duration(milliseconds: 700),
          curve: SpringCurve.bounce,
          child: const Icon(
            Icons.swap_vert_rounded,
            size: 28,
            color: Colors.white,
          ),
        ),
      ),
    ),
  );
}
