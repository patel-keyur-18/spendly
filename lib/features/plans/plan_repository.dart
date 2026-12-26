import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/money/money.dart';
import 'plan_math.dart';
import 'plan_past.dart';

extension PlanRowX on AccountPlanRow {
  List<RateFrom> get rateList => parseRates(rates);

  /// The rate in force on [day], in basis points.
  int bpsOn(DateTime day) => rateOn(rateList, day);

  /// What a loan charges on [day] with [owed] left just before it, and what
  /// the rest of that loan year is worked out on.
  ({int amount, int base}) loanInterest(int owed, DateTime day) {
    final newYear = periodsPosted % 12 == 0 || yearBaseMinor == 0;
    final base = newYear ? owed : yearBaseMinor;
    final onWhat = interestMode == InterestMode.fixedYear && owed > 0
        ? base
        : owed;
    return (amount: monthInterest(onWhat, bpsOn(day)), base: base);
  }

  /// The payment after the one due on [due]; null when that was the last.
  DateTime? paymentAfter(DateTime due) => nextPaymentAfter(
    due,
    day: paymentDay,
    every: kind == PlanKind.payout ? paymentEveryMonths : 1,
    until: kind == PlanKind.payout ? paymentUntil : null,
  );

  /// Whether interest recorded on [day] by hand is the one that is due next,
  /// so it isn't added a second time.
  bool isNextInterest(DateTime day) =>
      nextInterestDate != null && monthOf(day) == monthOf(nextInterestDate!);
}

/// An account's dated balance changes, oldest first, with its opening
/// balance: everything the sums in `plan_math.dart` need.
typedef AccountHistory = ({int opening, List<Movement> moves});

/// See [PlanRepository.readRecord]. [loose] are plain expenses that pay into no
/// account, where an EMI may have been logged before the loan was tracked.
typedef PastRecord = ({
  List<ExpenseRow> expenses,
  List<LedgerEntryRow> transfers,
  List<LedgerEntryRow> interest,
  List<LedgerEntryRow> values,
  List<Movement> moves,
  List<ExpenseRow> loose,
});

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

  Future<AccountPlanRow?> forAccount(int accountId) => (_db.select(
    _db.accountPlans,
  )..where((p) => p.accountId.equals(accountId))).getSingleOrNull();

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
    final plans = await (_db.select(_db.accountPlans).join([
      innerJoin(
        _db.accounts,
        _db.accounts.id.equalsExp(_db.accountPlans.accountId),
      ),
    ])..where(_db.accounts.isArchived.equals(false))).get();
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
        final interest = switch (plan.kind) {
          PlanKind.loan || PlanKind.steady => plan.nextInterestDate,
          PlanKind.market || PlanKind.payout => null,
        };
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
      final charge = plan.loanInterest(await _owedBefore(plan, h, due), due);
      amount = -charge.amount;
      await _write(
        plan,
        AccountPlansCompanion(
          nextInterestDate: Value(onDay(due, plan.interestDay, 1)),
          periodsPosted: Value(plan.periodsPosted + 1),
          yearBaseMinor: Value(charge.base),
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

  /// What was owed going into [day]. A correction made that day counts: it
  /// says what was really owed, as when a loan is set up on its interest day.
  Future<int> _owedBefore(
    AccountPlanRow plan,
    AccountHistory h,
    DateTime day,
  ) async {
    final corrected =
        await (_db.select(_db.ledgerEntries)..where(
              (l) =>
                  l.accountId.equals(plan.accountId) &
                  l.kind.equalsValue(LedgerEntryKind.valuation) &
                  l.date.isBetweenValues(
                    dayOf(day),
                    DateTime(day.year, day.month, day.day, 23, 59, 59),
                  ),
            ))
            .get();
    final before = DateTime(day.year, day.month, day.day - 1);
    return math.max(
      0,
      -balanceOn(h.opening, h.moves, before) -
          corrected.fold(0, (s, l) => s + l.amountMinor),
    );
  }

  /// Records interest the user typed in, on [day]. In the month the next one
  /// is due it stands for that one; otherwise it is one more entry.
  Future<void> addInterest(
    int accountId,
    Money amount,
    DateTime day,
  ) => _db.transaction(() async {
    final plan = await forAccount(accountId);
    if (plan == null || amount.minor <= 0) return;
    final loan = plan.kind == PlanKind.loan;
    final next = plan.nextInterestDate;
    if (next != null) {
      final stands = plan.isNextInterest(day);
      final first = DateTime(day.year, day.month);
      final others =
          await (_db.select(_db.ledgerEntries)..where(
                (l) =>
                    l.accountId.equals(accountId) &
                    l.kind.equalsValue(LedgerEntryKind.interest) &
                    l.date.isBiggerOrEqualValue(first) &
                    l.date.isSmallerThanValue(
                      DateTime(day.year, day.month + 1),
                    ),
              ))
              .get();
      // A month that was missed still counts towards the loan's year.
      if (stands || (loan && others.isEmpty)) {
        final base = loan
            ? plan
                  .loanInterest(
                    await _owedBefore(plan, await history(accountId), day),
                    day,
                  )
                  .base
            : null;
        await _write(
          plan,
          AccountPlansCompanion(
            nextInterestDate: stands
                ? Value(
                    onDay(next, plan.interestDay, loan ? 1 : plan.everyMonths),
                  )
                : const Value.absent(),
            interestFrom: stands && !loan
                ? Value(DateTime(next.year, next.month + 1))
                : const Value.absent(),
            periodsPosted: Value(plan.periodsPosted + 1),
            yearBaseMinor: base == null ? const Value.absent() : Value(base),
          ),
        );
      }
    }
    await _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            amountMinor: loan ? -amount.minor : amount.minor,
            date: DateTime(day.year, day.month, day.day, 9),
            kind: const Value(LedgerEntryKind.interest),
            accountId: Value(accountId),
          ),
        );
  });

  /// The money of a [PlanKind.payout] plan came back: [amount] goes to [to],
  /// and what it is above (or below) what was put in becomes one entry.
  /// Nothing more is paid in after that.
  Future<void> payOut(
    int accountId,
    Money amount,
    DateTime day, {
    required int to,
  }) => _db.transaction(() async {
    final plan = await forAccount(accountId);
    if (plan == null || amount.minor <= 0) return;
    final h = await history(accountId);
    final held = h.moves.fold(h.opening, (s, m) => s + m.delta);
    final at = DateTime(day.year, day.month, day.day, 9);
    if (amount.minor != held) {
      await _db
          .into(_db.ledgerEntries)
          .insert(
            LedgerEntriesCompanion.insert(
              amountMinor: amount.minor - held,
              date: at,
              kind: const Value(LedgerEntryKind.interest),
              sourceLabel: Value(
                amount.minor > held ? 'Gain at the end' : 'Loss at the end',
              ),
              accountId: Value(accountId),
            ),
          );
    }
    await _db
        .into(_db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            amountMinor: amount.minor,
            date: at.add(const Duration(minutes: 1)),
            kind: const Value(LedgerEntryKind.transfer),
            accountId: Value(accountId),
            counterAccountId: Value(to),
          ),
        );
    await _write(
      plan,
      AccountPlansCompanion(
        paidOutOn: Value(dayOf(day)),
        nextPaymentDate: const Value(null),
      ),
    );
  });

  Future<bool> _pay(
    AccountPlanRow plan,
    AccountRow account,
    DateTime due,
  ) async {
    await _write(
      plan,
      AccountPlansCompanion(nextPaymentDate: Value(plan.paymentAfter(due))),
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
      minor = math.min(minor, math.max(0, -balanceOn(h.opening, h.moves, now)));
    }
    final paid = await _recordPayment(plan, account, minor, now, from: from);
    if (paid && countsAsNext && plan.nextPaymentDate != null) {
      await _write(
        plan,
        AccountPlansCompanion(
          nextPaymentDate: Value(plan.paymentAfter(plan.nextPaymentDate!)),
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

  /// What is already in the account, split into what the user logged and what
  /// filling in earlier months made.
  Future<PastRecord> readRecord(int accountId) async {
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
    final madeExpenses = [
      for (final e in expenses)
        if (_madeHere(e, accountId)) e,
    ];
    final madeTransfers = [
      for (final l in entries)
        if (l.kind == LedgerEntryKind.transfer && l.accountId == null) l,
    ];
    final loose =
        await (_db.select(_db.expenses)..where(
              (e) =>
                  e.templateOnly.equals(false) &
                  e.toAccountId.isNull() &
                  (e.accountId.isNull() | e.accountId.equals(accountId).not()),
            ))
            .get();
    return (
      expenses: madeExpenses,
      transfers: madeTransfers,
      interest: [
        for (final l in entries)
          if (l.kind == LedgerEntryKind.interest) l,
      ],
      values: [
        for (final l in entries)
          if (l.kind == LedgerEntryKind.valuation) l,
      ],
      moves: movementsOf(
        accountId,
        expenses.where((e) => !madeExpenses.contains(e)),
        entries.where(
          (l) =>
              l.kind == LedgerEntryKind.income ||
              (l.kind == LedgerEntryKind.transfer && l.accountId != null),
        ),
      ),
      loose: loose,
    );
  }

  /// An EMI from before the app was used: from no account, at the minute only
  /// this repository writes.
  bool _madeHere(ExpenseRow e, int accountId) =>
      e.toAccountId == accountId &&
      e.accountId == null &&
      e.date == pastPaymentTime(e.date);

  /// Writes the months before today into the account: its opening balance,
  /// payments, interest and values, and the plan's own start.
  ///
  /// Those payments come from no account, because today's bank balance already
  /// has them in it. [linked] are EMIs the user had logged as plain expenses,
  /// which now pay the loan too instead of being added a second time.
  ///
  /// Can be run again with other figures: only what differs is written, and
  /// nothing the user logged is ever changed besides those links.
  Future<void> savePast(
    int accountId,
    Past past, {
    required DateTime first,
    required List<RateFrom> rates,
    int correction = 0,
    bool asSpending = false,
    List<int> linked = const [],
  }) => _db.transaction(() async {
    final plan = await forAccount(accountId);
    if (plan == null) return;
    final account = await (_db.select(
      _db.accounts,
    )..where((a) => a.id.equals(accountId))).getSingle();
    final had = await readRecord(accountId);

    if (linked.isNotEmpty) {
      await (_db.update(_db.expenses)..where((e) => e.id.isIn(linked))).write(
        ExpensesCompanion(toAccountId: Value(accountId)),
      );
    }

    final category = asSpending ? await _spendingCategory(plan) : null;
    await _settle(
      had: {for (final e in had.expenses) e.id: (e.date, e.amountMinor)},
      want: category == null ? const [] : past.payments,
      add: (m) => _db
          .into(_db.expenses)
          .insert(
            ExpensesCompanion.insert(
              amountMinor: m.delta,
              categoryId: category!,
              date: m.date,
              note: Value('${account.name} EMI'),
              toAccountId: Value(accountId),
            ),
          ),
      change: (id, m) =>
          (_db.update(_db.expenses)..where((e) => e.id.equals(id))).write(
            ExpensesCompanion(amountMinor: Value(m.delta), date: Value(m.date)),
          ),
      remove: (id) async {
        await (_db.delete(
          _db.expenseReceipts,
        )..where((r) => r.expenseId.equals(id))).go();
        return (_db.delete(_db.expenses)..where((e) => e.id.equals(id))).go();
      },
    );

    Future<void> entries(
      List<LedgerEntryRow> had,
      List<Movement> want,
      LedgerEntryKind kind,
    ) => _settle(
      had: {for (final l in had) l.id: (l.date, l.amountMinor)},
      want: want,
      add: (m) => _db
          .into(_db.ledgerEntries)
          .insert(
            LedgerEntriesCompanion.insert(
              amountMinor: m.delta,
              date: m.date,
              kind: Value(kind),
              accountId: Value(
                kind == LedgerEntryKind.transfer ? null : accountId,
              ),
              counterAccountId: Value(
                kind == LedgerEntryKind.transfer ? accountId : null,
              ),
            ),
          ),
      change: (id, m) =>
          (_db.update(_db.ledgerEntries)..where((l) => l.id.equals(id))).write(
            LedgerEntriesCompanion(
              amountMinor: Value(m.delta),
              date: Value(m.date),
            ),
          ),
      remove: (id) =>
          (_db.delete(_db.ledgerEntries)..where((l) => l.id.equals(id))).go(),
    );
    await entries(
      had.transfers,
      category == null ? past.payments : const [],
      LedgerEntryKind.transfer,
    );
    await entries(had.interest, past.interest, LedgerEntryKind.interest);
    await entries(had.values, [
      ...past.values,
      if (correction != 0) (date: past.correctOn, delta: correction),
    ], LedgerEntryKind.valuation);

    await (_db.update(_db.accounts)..where((a) => a.id.equals(accountId)))
        .write(AccountsCompanion(openingBalanceMinor: Value(past.opening)));
    await _write(
      plan,
      AccountPlansCompanion(
        startDate: Value(switch (plan.kind) {
          PlanKind.loan => onDay(first, plan.interestDay, -1),
          PlanKind.payout => onDay(first, plan.paymentDay),
          PlanKind.steady || PlanKind.market => monthOf(first),
        }),
        startBalanceMinor: Value(past.opening.abs()),
        rates: Value(
          plan.kind == PlanKind.loan || plan.kind == PlanKind.steady
              ? formatRates(rates)
              : '',
        ),
        periodsPosted: Value(past.periods),
        yearBaseMinor: Value(past.yearBase),
        // The history says it now.
        earnedBeforeMinor: const Value(0),
      ),
    );
  });

  /// Makes the rows [had] into [want], matching them by their moment, then by
  /// their month for one that moved, and writing only what differs.
  Future<void> _settle({
    required Map<int, (DateTime, int)> had,
    required List<Movement> want,
    required Future<Object?> Function(Movement) add,
    required Future<Object?> Function(int id, Movement) change,
    required Future<Object?> Function(int id) remove,
  }) async {
    final left = {...had};
    final moved = <Movement>[];
    for (final m in want) {
      final match = left.entries
          .where((e) => e.value.$1.isAtSameMomentAs(m.date))
          .firstOrNull;
      if (match == null) {
        moved.add(m);
      } else {
        left.remove(match.key);
        if (match.value.$2 != m.delta) await change(match.key, m);
      }
    }
    for (final m in moved) {
      final match = left.entries
          .where((e) => monthOf(e.value.$1) == monthOf(m.date))
          .firstOrNull;
      if (match == null) {
        await add(m);
      } else {
        left.remove(match.key);
        await change(match.key, m);
      }
    }
    for (final id in left.keys) {
      await remove(id);
    }
  }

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
