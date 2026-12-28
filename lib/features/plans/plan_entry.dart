import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/row_extensions.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import '../ledger/income_screen.dart' show showIncomeEditSheet;
import '../ledger/ledger_repository.dart';
import '../ledger/transfer_screen.dart' show showTransferEditSheet;
import 'entry_sheet.dart';

/// How a ledger entry reads on one account's page.
typedef LedgerLook = ({
  IconData icon,
  String title,
  String kind,
  Color color,
  String amount,
  Color amountColor,
});

/// The words, icon and colours for [entry] seen from [thisAccountId]. [asDebt]
/// writes amounts as what they do to a debt: payments off, interest on.
LedgerLook ledgerLook(
  LedgerEntryRow entry, {
  required int thisAccountId,
  required Map<int, AccountRow> accountById,
  required UiPalette ui,
  bool asDebt = false,
}) {
  String name(int? id) => accountById[id]?.name ?? 'another account';
  final out =
      entry.kind == LedgerEntryKind.transfer &&
      entry.accountId == thisAccountId;
  final early =
      entry.kind == LedgerEntryKind.transfer && entry.accountId == null;
  // What it did to the balance.
  final delta = out ? -entry.amountMinor : entry.amountMinor;
  final owed = accountById[thisAccountId]?.isLiability ?? false;
  final good = delta >= 0;
  // On a loan's page everything is about what is owed, so a payment takes
  // off and interest adds.
  final amount = delta == 0
      ? 'No change'
      : '${good == asDebt ? '−' : '+'}${entry.amount.abs().show()}';
  final (icon, title, kind, color) = switch (entry.kind) {
    LedgerEntryKind.income => (
      Icons.savings_rounded,
      entry.sourceLabel?.isNotEmpty == true ? entry.sourceLabel! : 'Income',
      'Income',
      UiPalette.greenFill,
    ),
    LedgerEntryKind.transfer when out => (
      Icons.north_east_rounded,
      'To ${name(entry.counterAccountId)}',
      'Transfer',
      UiPalette.primary,
    ),
    LedgerEntryKind.transfer => (
      Icons.south_west_rounded,
      // From before the app was used, so from no account in it.
      early
          ? (asDebt ? 'EMI paid' : 'Put in')
          : 'From ${name(entry.accountId)}',
      early ? 'Before Spendly' : 'Transfer',
      asDebt ? UiPalette.greenFill : UiPalette.primary,
    ),
    LedgerEntryKind.interest => (
      Icons.percent_rounded,
      entry.sourceLabel?.isNotEmpty == true
          ? entry.sourceLabel!
          : owed
          ? 'Interest added'
          : 'Interest',
      'Interest',
      good ? UiPalette.greenFill : const Color(0xFFF43F5E),
    ),
    LedgerEntryKind.valuation => (
      Icons.update_rounded,
      owed ? 'Balance corrected' : 'Value updated',
      owed ? 'Correction' : 'New value',
      good ? UiPalette.greenFill : const Color(0xFFF43F5E),
    ),
  };
  final amountColor = delta == 0
      ? ui.dim
      : good
      ? ui.green
      : entry.kind == LedgerEntryKind.transfer && !asDebt
      ? ui.text
      : ui.red;
  return (
    icon: icon,
    title: title,
    kind: kind,
    color: color,
    amount: amount,
    amountColor: amountColor,
  );
}

/// One income, transfer, interest or value-update row on an account's page.
/// Tap to change it.
class LedgerTile extends ConsumerWidget {
  const LedgerTile({
    super.key,
    required this.entry,
    required this.thisAccountId,
    required this.accountById,
    this.subtitle,
    this.asDebt = false,
  });

  final LedgerEntryRow entry;
  final int thisAccountId;
  final Map<int, AccountRow> accountById;

  /// Replaces the kind underneath, for lists without day headings.
  final String? subtitle;

  /// Amounts as what they do to a debt: payments off, interest on.
  final bool asDebt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ui = context.ui;
    final early =
        entry.kind == LedgerEntryKind.transfer && entry.accountId == null;
    final (:icon, :title, :kind, :color, :amount, :amountColor) = ledgerLook(
      entry,
      thisAccountId: thisAccountId,
      accountById: accountById,
      asDebt: asDebt,
      ui: ui,
    );
    return Squash(
      sx: 0.97,
      sy: 0.93,
      onTap: () => switch (entry.kind) {
        LedgerEntryKind.income => showIncomeEditSheet(context, existing: entry),
        LedgerEntryKind.transfer when !early => showTransferEditSheet(
          context,
          existing: entry,
        ),
        _ => _change(context, ref, title, amount),
      },
      child: UiRow(
        leading: UiIconBox(icon, color, radius: 15),
        title: title,
        subtitle: subtitle ?? kind,
        amount: amount,
        amountColor: amountColor,
      ),
    );
  }

  /// The bank's own figure is often a few rupees off, so an entry the app
  /// made can be corrected or removed like any other.
  Future<void> _change(
    BuildContext context,
    WidgetRef ref,
    String title,
    String shown,
  ) async {
    final editable = entry.kind != LedgerEntryKind.valuation;
    final choice = await showUiSheet<String>(
      context,
      title: title,
      builder: (sheet) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (editable)
            UiOption(
              icon: Icons.edit_rounded,
              title: 'Change the amount or date',
              subtitle: 'If your bank says something else',
              onTap: () => Navigator.of(sheet).pop('edit'),
            ),
          UiOption(
            icon: Icons.delete_rounded,
            title: 'Remove it',
            subtitle: 'The balance goes back to what it was',
            danger: true,
            onTap: () => Navigator.of(sheet).pop('delete'),
          ),
        ],
      ),
    );
    if (choice == null || !context.mounted) return;
    final repo = ref.read(ledgerRepositoryProvider);
    if (choice == 'edit') {
      final now = DateTime.now();
      final answer = await showEntrySheet(
        context,
        title: title,
        amount: entry.amount.abs(),
        date: entry.date,
        first: DateTime(now.year - 40, now.month),
        last: now,
      );
      if (answer == null || answer.amount.minor <= 0) return;
      final (:amount, :date) = answer;
      await repo.update(
        entry.id,
        amount: entry.amountMinor < 0 ? Money.fromMinor(-amount.minor) : amount,
        // The same time of day: it tells the app's own entries apart.
        date: DateTime(
          date.year,
          date.month,
          date.day,
          entry.date.hour,
          entry.date.minute,
          entry.date.second,
        ),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    await repo.delete(entry.id);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$title removed'),
          duration: const Duration(seconds: 5),
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => repo.restore(entry),
          ),
        ),
      );
  }
}
