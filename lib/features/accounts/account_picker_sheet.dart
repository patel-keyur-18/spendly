import 'package:flutter/material.dart';

import '../../core/db/database.dart';
import '../../core/money/money.dart';
import '../../core/ui/ui.dart';
import 'account_look.dart';

/// Sentinel distinguishing an explicit "No account" pick from a dismissed
/// sheet, when [showAccountPickerSheet] is called with `allowNone: true`.
const noAccountChoice = -1;

/// Sentinel for "New account", when called with `allowNew: true`. The caller
/// opens the account form itself.
const newAccountChoice = -2;

/// One picker sheet shared by every "pick an account" moment in the app.
/// Returns the picked account id, [noAccountChoice] for an explicit "No
/// account" pick, [newAccountChoice] for "New account", or null if dismissed
/// without choosing.
///
/// Frequent-first (schema v23): when at least one of [accounts] has
/// [AccountRow.isFrequent] set, the sheet opens showing only those (plus
/// [selected]'s own account, if any, so an existing non-frequent pick is
/// never hidden) with a trailing "See all accounts" row that expands it to
/// the full list in place. With no frequent accounts every account shows
/// straight away.
Future<int?> showAccountPickerSheet(
  BuildContext context, {
  required List<AccountRow> accounts,
  required int? selected,
  bool allowNone = true,
  bool allowNew = false,
  Set<int> exclude = const {},
  Map<int, Money> balances = const {},
  String title = 'Account',
}) {
  final available = accounts.where((a) => !exclude.contains(a.id)).toList();
  final frequent = available.where((a) => a.isFrequent).toList();
  var showAll = frequent.isEmpty;
  return showUiSheet<int>(
    context,
    title: title,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setSheetState) {
        final selectedAccount = selected == null
            ? null
            : available
                  .where((a) => a.id == selected)
                  .cast<AccountRow?>()
                  .firstOrNull;
        final options = showAll
            ? available
            : [
                ...frequent,
                if (selectedAccount != null && !selectedAccount.isFrequent)
                  selectedAccount,
              ];
        final showSeeAll = !showAll && options.length < available.length;
        void pick(int id) => Navigator.of(sheetContext).pop<int?>(id);
        return ListView(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          children: [
            if (allowNew)
              UiOption(
                icon: Icons.add_rounded,
                title: 'New account',
                onTap: () => pick(newAccountChoice),
              ),
            if (allowNone)
              UiOption(
                icon: Icons.block_rounded,
                color: const Color(0xFF64748B),
                title: 'No account',
                selected: selected == null,
                onTap: () => pick(noAccountChoice),
              ),
            for (final a in options)
              UiOption(
                leading: AccountBox(a, radius: 15),
                title: a.name,
                subtitle: balances[a.id]?.show(),
                selected: a.id == selected,
                onTap: () => pick(a.id),
              ),
            if (showSeeAll)
              UiOption(
                icon: Icons.expand_more_rounded,
                title: 'See all accounts',
                onTap: () => setSheetState(() => showAll = true),
              ),
          ],
        );
      },
    ),
  );
}
