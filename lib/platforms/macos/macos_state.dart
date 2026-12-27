import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/money/money.dart';
import '../../features/accounts/account_repository.dart';
import '../../features/expenses/expense_repository.dart';
import '../../features/home/dashboard_providers.dart';

/// What day it is, for noticing a new one. Its own provider for the tests.
final macosClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Whether the sidebar is folded down to its icons, remembered between
/// launches.
class SidebarFoldedNotifier extends AsyncNotifier<bool> {
  static const key = 'macos_sidebar_folded';

  @override
  Future<bool> build() async =>
      await ref.read(settingsRepositoryProvider).get(key) == 'true';

  Future<void> toggle() async {
    final folded = !(state.value ?? false);
    state = AsyncData(folded);
    await ref.read(settingsRepositoryProvider).set(key, folded.toString());
  }
}

final sidebarFoldedProvider =
    AsyncNotifierProvider<SidebarFoldedNotifier, bool>(
      SidebarFoldedNotifier.new,
    );

/// When this Mac last took a copy from the iPhone.
///
/// Its own settings key, not `SettingsRepository.lastBackupAtKey`: that one
/// says when a device last *made* a backup.
final lastSyncedProvider = FutureProvider<DateTime?>((ref) async {
  final raw = await ref.watch(settingsRepositoryProvider).get(macosLastSyncKey);
  return raw == null ? null : DateTime.tryParse(raw);
});

const macosLastSyncKey = 'macos_last_sync_at';

/// Nothing has ever been brought over: no sync, and nothing in the copy.
final neverSyncedProvider = Provider<bool?>((ref) {
  final synced = ref.watch(lastSyncedProvider);
  final accounts = ref.watch(allAccountsProvider);
  final months = ref.watch(_anyExpenseProvider);
  if (!synced.hasValue || !accounts.hasValue || !months.hasValue) return null;
  return synced.value == null && accounts.value!.isEmpty && !months.value!;
});

final _anyExpenseProvider = StreamProvider<bool>(
  (ref) => ref
      .watch(expenseRepositoryProvider)
      .watchInRange(DateTime(2000), DateTime(2200), limit: 1)
      .map((e) => e.isNotEmpty),
);

/// The event being looked at; null shows the list.
class OpenEventNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? id) => state = id;
}

final openEventProvider = NotifierProvider<OpenEventNotifier, int?>(
  OpenEventNotifier.new,
);

/// An expense to show on the Transactions page, picked somewhere else.
class ShowExpenseNotifier extends Notifier<ExpenseRow?> {
  @override
  ExpenseRow? build() => null;

  /// Also when it is the same one as last time, since the page may have moved
  /// on from it.
  void show(ExpenseRow? expense) {
    state = null;
    state = expense;
  }
}

final showExpenseProvider = NotifierProvider<ShowExpenseNotifier, ExpenseRow?>(
  ShowExpenseNotifier.new,
);

/// Six months of one category, ending with this one.
final categoryMonthsProvider = StreamProvider.family<List<TrendBar>, int>((
  ref,
  categoryId,
) {
  final now = DateTime.now();
  return ref
      .watch(expenseRepositoryProvider)
      .watchInRange(
        DateTime(now.year, now.month - 5),
        DateTime(now.year, now.month + 1),
        categoryIds: {categoryId},
      )
      .map((expenses) => trendBuckets(expenses, 6, now));
});

/// Spending for each day of [month] that counts towards the totals.
Map<int, Money> dailyTotals(
  Iterable<ExpenseRow> expenses,
  DateTime month, {
  Set<int> leaveOut = const {},
}) {
  final byDay = <int, int>{};
  for (final e in expenses) {
    if (e.date.year != month.year ||
        e.date.month != month.month ||
        leaveOut.contains(e.categoryId)) {
      continue;
    }
    byDay[e.date.day] = (byDay[e.date.day] ?? 0) + e.amountMinor;
  }
  return {for (final d in byDay.entries) d.key: Money.fromMinor(d.value)};
}

/// The category picked on the Insights page; null follows the biggest one.
class InsightCategoryNotifier extends Notifier<int?> {
  @override
  int? build() => null;

  void set(int? id) => state = id;
}

final insightCategoryProvider = NotifierProvider<InsightCategoryNotifier, int?>(
  InsightCategoryNotifier.new,
);
