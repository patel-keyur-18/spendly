import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/notify/notifications.dart';
import '../accounts/account_repository.dart';
import '../ledger/ledger_repository.dart';
import 'plan_math.dart';
import 'plan_repository.dart';

/// Every row that ever touched one account, newest first in each list.
typedef AccountRows = ({
  List<ExpenseRow> expenses,
  List<LedgerEntryRow> entries,
});

final _accountExpensesEver = StreamProvider.family<List<ExpenseRow>, int>(
  (ref, id) => ref.watch(planRepositoryProvider).watchExpenses(id),
);

final _accountEntriesEver = StreamProvider.family<List<LedgerEntryRow>, int>(
  (ref, id) => ref
      .watch(ledgerRepositoryProvider)
      .watchTouchingAccount(id, DateTime(2000), DateTime(2200)),
);

/// Null until both have loaded.
final accountRowsProvider = Provider.family<AccountRows?, int>((ref, id) {
  final expenses = ref.watch(_accountExpensesEver(id)).value;
  final entries = ref.watch(_accountEntriesEver(id)).value;
  return expenses == null || entries == null
      ? null
      : (expenses: expenses, entries: entries);
});

/// Whether the months before the app was used have been filled in.
bool hasEarlierMonths(int accountId, AccountRows rows) =>
    rows.expenses.any(
      (e) => e.toAccountId == accountId && e.accountId == null,
    ) ||
    rows.entries.any(
      (l) => l.kind == LedgerEntryKind.transfer && l.accountId == null,
    );

/// Interest and value updates among [entries], as movements.
List<Movement> growthOf(int accountId, Iterable<LedgerEntryRow> entries) => [
  for (final l in entries)
    if (l.accountId == accountId &&
        (l.kind == LedgerEntryKind.interest ||
            l.kind == LedgerEntryKind.valuation))
      (date: l.date, delta: l.amountMinor),
]..sort((a, b) => a.date.compareTo(b.date));

/// Adds whatever interest and EMIs have fallen due. Watched by `app.dart` and
/// refreshed on every resume, like the other due-checks.
final planCatchUpProvider = FutureProvider<int>(
  (ref) => ref.watch(planRepositoryProvider).catchUp(DateTime.now()),
);

/// Re-arms the reminders plans ask for: an EMI that isn't paid automatically,
/// and the monthly nudge to update what an investment is worth.
final planReminderCheckProvider = FutureProvider<void>((ref) async {
  final plans = ref.watch(allPlansProvider).value;
  final accounts = ref.watch(accountsByIdProvider);
  if (plans == null) return;
  final now = DateTime.now();
  await ref.read(notificationServiceProvider).schedulePlanReminders([
    for (final p in plans)
      if (accounts[p.accountId] case final a? when !a.isArchived) ...[
        if (p.kind == PlanKind.loan &&
            !p.autoPay &&
            p.paymentMinor != null &&
            p.nextPaymentDate != null)
          (
            id: p.id,
            title: '${a.name} EMI is due',
            body: 'Open the loan to record it once it is paid.',
            at: p.nextPaymentDate!,
          ),
        if (p.kind == PlanKind.market && p.remindToUpdate)
          (
            id: p.id,
            title: 'What is ${a.name} worth now?',
            body: 'Update its value to keep your balance right.',
            at: nextOnDay(now, 1),
          ),
        if (p.kind == PlanKind.payout && p.paidOutOn == null) ...[
          if (!p.autoPay && p.paymentMinor != null && p.nextPaymentDate != null)
            (
              id: p.id,
              title: '${a.name} payment is due',
              body: 'Open it to record the payment once it is made.',
              at: p.nextPaymentDate!,
            ),
          if (p.maturesOn != null)
            (
              // Apart from the payment's own reminder.
              id: 50000 + p.id,
              title: '${a.name} is due back today',
              body: 'Open it to add the money to your account.',
              at: p.maturesOn!,
            ),
        ],
      ],
  ]);
});
