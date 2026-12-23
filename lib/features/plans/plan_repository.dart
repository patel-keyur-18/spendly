import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/money/money.dart';
import 'plan_math.dart';

extension PlanRowX on AccountPlanRow {
  List<RateFrom> get rateList => parseRates(rates);

  /// The rate in force on [day], in basis points.
  int bpsOn(DateTime day) => rateOn(rateList, day);
}

/// An account's dated balance changes, oldest first, with its opening
/// balance: everything the sums in `plan_math.dart` need.
typedef AccountHistory = ({int opening, List<Movement> moves});

/// Loans, investments and what they add by themselves (schema v24).
///
/// [catchUp] is the only thing in the app that writes money without a tap,
/// and only for accounts the user set up to do so. It runs on launch and on
/// resume (there is no background work in this app), so it may have several
/// months to add at once; each is dated the day it belonged to.
class PlanRepository {
  PlanRepository(this._db);
  final AppDatabase _db;

  Stream<List<AccountPlanRow>> watchAll() =>
      _db.select(_db.accountPlans).watch();

  Future<AccountPlanRow?> forAccount(int accountId) =>
      (_db.select(_db.accountPlans)..where((p) => p.accountId.equals(accountId)))
          .getSingleOrNull();

  /// Creates or replaces the plan of [plan]'s account.
  Future<void> save(AccountPlansCompanion plan) => _db.transaction(() async {
    final changed = await (_db.update(
      _db.accountPlans,
    )..where((p) => p.accountId.equals(plan.accountId.value))).write(plan);
    if (changed == 0) await _db.into(_db.accountPlans).insert(plan);
  });

  /// Stops adding anything to the account. What was already added stays.
  Future<void> remove(int accountId) => (_db.delete(
    _db.accountPlans,
  )..where((p) => p.accountId.equals(accountId))).go();

  /// Everything that ever changed [accountId]'s balance.
  Future<AccountHistory> history(int accountId) async {
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    final expenses =
        await (_db.select(_db.expenses)..where(
              (e) =>
                  e.templateOnly.equals(false) &
                  (e.accountId.equals(accountId) |
                      e.toAccountId.equals(accountId)),
            ))
            .get();
    final entries =
        await (_db.select(_db.ledgerEntries)..where(
              (l) =>
                  l.templateOnly.equals(false) &
                  (l.accountId.equals(accountId) |
                      l.counterAccountId.equals(accountId)),
            ))
            .get();
    return (
      opening: account.openingBalanceMinor,
      moves: movementsOf(accountId, expenses, entries),
    );
  }

  /// Adds everything that has fallen due by [now]. Returns how many entries
  /// were made. Safe to call as often as liked: each plan's dates move on in
  /// the same transaction as the entry they caused.
  Future<int> catchUp(DateTime now) async {
    final plans =
        await (_db.select(_db.accountPlans).join([
              innerJoin(
                _db.accounts,
                _db.accounts.id.equalsExp(_db.accountPlans.accountId),
              ),
            ])..where(_db.accounts.isArchived.equals(false)))
            .get();
    var made = 0;
    for (final row in plans) {
      made += await _catchUpOne(
        row.readTable(_db.accountPlans).id,
        row.readTable(_db.accounts),
        dayOf(now),
      );
    }
    return made;
  }

  Future<int> _catchUpOne(int planId, AccountRow account, DateTime today) {
    return _db.transaction(() async {
      var made = 0;
      // Bounded so a wrong clock can't fill the account with entries; the
      // rest is picked up next time.
      for (var guard = 0; guard < 240; guard++) {
        final plan = await (_db.select(
          _db.accountPlans,
        )..where((p) => p.id.equals(planId))).getSingleOrNull();
        if (plan == null) return made;
        final interest = plan.kind == PlanKind.market
            ? null
            : plan.nextInterestDate;
        final payment = plan.autoPay && plan.paymentMinor != null
            ? plan.nextPaymentDate
            : null;
        final interestDue = interest != null && !interest.isAfter(today);
        final paymentDue = payment != null && !payment.isAfter(today);
        if (!interestDue && !paymentDue) return made;
        // On the same day interest goes first, so an EMI pays that month's.
        if (interestDue && (!paymentDue || !interest.isAfter(payment))) {
          if (await _addInterest(plan, interest)) made++;
        } else {
          if (await _pay(plan, account, payment!)) made++;
        }
      }
      return made;
    });
  }

  Future<void> _write(AccountPlanRow plan, AccountPlansCompanion changes) =>
      (_db.update(
        _db.accountPlans,
      )..where((p) => p.id.equals(plan.id))).write(changes);

  Future<bool> _addInterest(AccountPlanRow plan, DateTime due) async {
    final h = await history(plan.accountId);
    final int amount;
    if (plan.kind == PlanKind.loan) {
      final before = DateTime(due.year, due.month, due.day - 1);
      final owed = math.max(0, -balanceOn(h.opening, h.moves, before));
      final newYear = plan.periodsPosted % 12 == 0 || plan.yearBaseMinor == 0;
      final base = newYear ? owed : plan.yearBaseMinor;
      final onWhat = plan.interestMode == InterestMode.fixedYear && owed > 0
          ? base
          : owed;
      amount = -monthInterest(onWhat, plan.bpsOn(due));
      await _write(
        plan,
        AccountPlansCompanion(
          nextInterestDate: Value(onDay(due, plan.interestDay, 1)),
          periodsPosted: Value(plan.periodsPosted + 1),
          yearBaseMinor: Value(base),
        ),
      );
    } else {
      amount = rupeesOfInterest(
        steadyInterest(
          opening: h.opening,
          moves: h.moves,
          rates: plan.rateList,
          from: plan.interestFrom ?? plan.startDate,
          until: due,
        ),
      );
      await _write(
        plan,
        AccountPlansCompanion(
          nextInterestDate: Value(
            onDay(due, plan.interestDay, plan.everyMonths),
          ),
          interestFrom: Value(DateTime(due.year, due.month + 1)),
          periodsPosted: Value(plan.periodsPosted + 1),
        ),
      );
    }
    if (amount == 0) return false;
    await _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            amountMinor: amount,
            date: due.add(const Duration(hours: 9)),
            kind: const Value(LedgerEntryKind.interest),
            accountId: Value(plan.accountId),
          ),
        );
    return true;
  }

  Future<bool> _pay(
    AccountPlanRow plan,
    AccountRow account,
    DateTime due,
  ) async {
    await _write(
      plan,
      AccountPlansCompanion(
        nextPaymentDate: Value(onDay(due, plan.paymentDay, 1)),
      ),
    );
    var amount = plan.paymentMinor!;
    if (plan.kind == PlanKind.loan) {
      final h = await history(plan.accountId);
      amount = math.min(
        amount,
        math.max(0, -balanceOn(h.opening, h.moves, due)),
      );
    }
    return _recordPayment(
      plan,
      account,
      amount,
      due.add(const Duration(hours: 9, minutes: 1)),
    );
  }

  /// One payment into the account: an expense that also pays it down, or a
  /// plain transfer. Nothing for zero, or for a transfer from nowhere.
  Future<bool> _recordPayment(
    AccountPlanRow plan,
    AccountRow account,
    int minor,
    DateTime date, {
    int? from,
  }) async {
    final source = from ?? plan.payFromAccountId;
    if (minor <= 0) return false;
    final category = plan.kind == PlanKind.loan && plan.countAsSpending
        ? await _spendingCategory(plan)
        : null;
    if (category != null) {
      await _db
          .into(_db.expenses)
          .insert(
            ExpensesCompanion.insert(
              amountMinor: minor,
              categoryId: category,
              date: date,
              note: Value('${account.name} EMI'),
              accountId: Value(source),
              toAccountId: Value(plan.accountId),
            ),
          );
      return true;
    }
    if (source == null || source == plan.accountId) return false;
    await _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            amountMinor: minor,
            date: date,
            kind: const Value(LedgerEntryKind.transfer),
            accountId: Value(source),
            counterAccountId: Value(plan.accountId),
          ),
        );
    return true;
  }

  /// The plan's own category while it still exists, else the one for loans.
  Future<int?> _spendingCategory(AccountPlanRow plan) async {
    final all = await (_db.select(
      _db.categories,
    )..orderBy([(c) => OrderingTerm(expression: c.sortOrder)])).get();
    return loanCategory(all, plan.spendingCategoryId)?.id;
  }

  /// Pays [amount] into the account now. With [countsAsNext] it stands for
  /// the next payment due, so that one isn't made again on its day.
  ///
  /// False when there was nothing to pay or no account to pay it from.
  Future<bool> payNow(
    int accountId,
    Money amount,
    DateTime now, {
    int? from,
    bool countsAsNext = false,
  }) => _db.transaction(() async {
    final plan = await forAccount(accountId);
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingleOrNull();
    if (plan == null || account == null) return false;
    var minor = amount.minor;
    if (plan.kind == PlanKind.loan) {
      final h = await history(accountId);
      minor = math.min(
        minor,
        math.max(0, -balanceOn(h.opening, h.moves, now)),
      );
    }
    final paid = await _recordPayment(plan, account, minor, now, from: from);
    if (paid && countsAsNext && plan.nextPaymentDate != null) {
      await _write(
        plan,
        AccountPlansCompanion(
          nextPaymentDate: Value(
            onDay(plan.nextPaymentDate!, plan.paymentDay, 1),
          ),
        ),
      );
    }
    return paid;
  });

  /// Records that the account is worth [value] now. The difference becomes
  /// one dated entry; a second update on the same day adjusts the first.
  Future<void> setValue(int accountId, Money value, DateTime now) =>
      _db.transaction(() async {
        final h = await history(accountId);
        final delta = value.minor - balanceOn(h.opening, h.moves, now);
        final today =
            await (_db.select(_db.ledgerEntries)
                  ..where(
                    (l) =>
                        l.accountId.equals(accountId) &
                        l.kind.equalsValue(LedgerEntryKind.valuation) &
                        l.date.isBiggerOrEqualValue(dayOf(now)),
                  )
                  ..limit(1))
                .getSingleOrNull();
        if (today != null) {
          await (_db.update(
            _db.ledgerEntries,
          )..where((l) => l.id.equals(today.id))).write(
            LedgerEntriesCompanion(
              amountMinor: Value(today.amountMinor + delta),
              date: Value(now),
            ),
          );
          return;
        }
        await _db
            .into(_db.ledgerEntries)
            .insert(
              LedgerEntriesCompanion.insert(
                amountMinor: delta,
                date: now,
                kind: const Value(LedgerEntryKind.valuation),
                accountId: Value(accountId),
              ),
            );
      });

  /// Everything touching the account, for its page. Newest first.
  Stream<List<ExpenseRow>> watchExpenses(int accountId) =>
      (_db.select(_db.expenses)
            ..where(
              (e) =>
                  e.templateOnly.equals(false) &
                  (e.accountId.equals(accountId) |
                      e.toAccountId.equals(accountId)),
            )
            ..orderBy([
              (e) => OrderingTerm(expression: e.date, mode: OrderingMode.desc),
            ]))
          .watch();
}

/// [chosen] while it is still in use, otherwise the category that reads like
/// loans, otherwise the first there is.
CategoryRow? loanCategory(List<CategoryRow> all, int? chosen) {
  final active = [
    for (final c in all)
      if (!c.isArchived) c,
  ];
  final loans = RegExp(r'\b(emi|loans?)\b', caseSensitive: false);
  return active.where((c) => c.id == chosen).firstOrNull ??
      active.where((c) => loans.hasMatch(c.name)).firstOrNull ??
      active.firstOrNull;
}

/// [accountId]'s balance changes from its raw rows, oldest first.
List<Movement> movementsOf(
  int accountId,
  Iterable<ExpenseRow> expenses,
  Iterable<LedgerEntryRow> entries,
) {
  final moves = <Movement>[
    for (final e in expenses) ...[
      if (e.accountId == accountId) (date: e.date, delta: -e.amountMinor),
      if (e.toAccountId == accountId) (date: e.date, delta: e.amountMinor),
    ],
    for (final l in entries)
      if (l.kind == LedgerEntryKind.transfer) ...[
        if (l.accountId == accountId) (date: l.date, delta: -l.amountMinor),
        if (l.counterAccountId == accountId)
          (date: l.date, delta: l.amountMinor),
      ] else if (l.accountId == accountId)
        (date: l.date, delta: l.amountMinor),
  ];
  return moves..sort((a, b) => a.date.compareTo(b.date));
}

final planRepositoryProvider = Provider<PlanRepository>(
  (ref) => PlanRepository(ref.watch(databaseProvider)),
);

final allPlansProvider = StreamProvider<List<AccountPlanRow>>(
  (ref) => ref.watch(planRepositoryProvider).watchAll(),
);

/// Plans keyed by the account they belong to.
final plansByAccountProvider = Provider<Map<int, AccountPlanRow>>((ref) {
  final plans = ref.watch(allPlansProvider).value ?? const [];
  return {for (final p in plans) p.accountId: p};
});
