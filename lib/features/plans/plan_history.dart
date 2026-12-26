import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/ui/ui.dart';
import '../accounts/account_repository.dart';
import '../expenses/widgets/expense_tile.dart';
import '../home/dashboard_providers.dart' show categoriesByIdProvider;
import 'plan_entry.dart';
import 'plan_look.dart' show dayLabel;
import 'plan_providers.dart';

/// "What happened": the latest rows on a loan or investment, with the rest
/// behind "See all".
class PlanHistory extends ConsumerWidget {
  const PlanHistory({
    super.key,
    required this.accountId,
    required this.rows,
    required this.onAll,
    this.asDebt = false,
  });

  final int accountId;
  final AccountRows rows;
  final VoidCallback onAll;
  final bool asDebt;

  static const _shown = 5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsByIdProvider);
    final categories = ref.watch(categoriesByIdProvider);
    DateTime dateOf(Object o) =>
        o is ExpenseRow ? o.date : (o as LedgerEntryRow).date;
    final all = <Object>[...rows.expenses, ...rows.entries]
      ..sort((a, b) => dateOf(b).compareTo(dateOf(a)));
    if (all.isEmpty) return const SizedBox(height: 12);
    return Column(
      children: [
        UiSection('What happened', action: 'See all', onAction: onAll),
        UiCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: UiDivided(
            children: [
              for (final item in all.take(_shown))
                item is ExpenseRow
                    ? ExpenseTile(
                        key: ValueKey('e${item.id}'),
                        expense: item,
                        category: categories[item.categoryId],
                        style: ExpenseTileStyle.plain,
                        signed: true,
                        paidInto: item.toAccountId == accountId,
                        asDebt: asDebt,
                        under: dayLabel(item.date),
                      )
                    : LedgerTile(
                        key: ValueKey('l${(item as LedgerEntryRow).id}'),
                        entry: item,
                        thisAccountId: accountId,
                        accountById: accounts,
                        asDebt: asDebt,
                        subtitle: dayLabel(item.date),
                      ),
            ],
          ),
        ),
      ],
    );
  }
}
