import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/backup/backup_format.dart';
import 'package:spendly/features/backup/backup_repository.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/ledger/account_balance_provider.dart';
import 'package:spendly/features/plans/plan_math.dart';
import 'package:spendly/features/plans/plan_past.dart';
import 'package:spendly/features/plans/plan_repository.dart';

void main() {
  final today = DateTime(2026, 12, 23);

  PastInput loan({
    InterestMode mode = InterestMode.floating,
    DateTime? first,
    int? opening,
    int target = -80000000,
    int payment = 2022900,
    List<Movement> moves = const [],
    Map<DateTime, PastEdit> edits = const {},
  }) => (
    kind: PlanKind.loan,
    mode: mode,
    rates: [(from: DateTime(2020), bps: 790)],
    first: first ?? DateTime(2025, 6),
    payment: payment,
    payDay: 5,
    interestDay: 5,
    everyMonths: 1,
    nextInterest: DateTime(2027, 1, 5),
    nextPayment: DateTime(2027, 1, 5),
    today: today,
    opening: opening,
    target: target,
    moves: moves,
    edits: edits,
    known: const [],
  );

  PastInput ppf({
    DateTime? first,
    int? opening,
    int target = 35000000,
    int payment = 1250000,
    List<Movement> moves = const [],
    Map<DateTime, PastEdit> edits = const {},
  }) => (
    kind: PlanKind.steady,
    mode: InterestMode.floating,
    rates: [(from: DateTime(2020), bps: 710)],
    first: first ?? DateTime(2024, 4),
    payment: payment,
    payDay: 5,
    interestDay: 31,
    everyMonths: 12,
    nextInterest: DateTime(2027, 3, 31),
    nextPayment: null,
    today: today,
    opening: opening,
    target: target,
    moves: moves,
    edits: edits,
    known: const [],
  );

  group('a loan', () {
    test('works out what was borrowed so that today stays exact', () {
      for (final mode in InterestMode.values) {
        for (final target in [-80000000, -91676543, -500000, -250000000]) {
          final p = fillPast(loan(mode: mode, target: target));
          expect(p.comesTo, target, reason: '$mode $target');
          expect(p.months, hasLength(19));
          expect(p.payments, hasLength(19));
          expect(p.interest, hasLength(19));
          expect(p.opening, lessThan(target));
        }
      }
    });

    test('each month is that month’s interest on what was left', () {
      final p = fillPast(loan(opening: -100000000));
      // 10,00,000 at 7.9%: 6,583 the first month, then on 9,86,354.
      expect(p.interest.first, (date: DateTime(2025, 6, 5, 9), delta: -658300));
      expect(p.payments.first.date, DateTime(2025, 6, 5, 9, 1));
      expect(p.months.first.left, -100000000 - 658300 + 2022900);
      expect(-p.interest[1].delta, monthInterest(98635400, 790));
    });

    test('fixed for the year: the same all year, then on what is left', () {
      final p = fillPast(
        loan(mode: InterestMode.fixedYear, opening: -100000000),
      );
      final months = [for (final m in p.months) m.interest];
      expect(months.take(12).toSet(), {658300});
      expect(months.skip(12).toSet(), hasLength(1));
      expect(months[12], lessThan(658300));
      expect(months[12], monthInterest(-p.months[11].left, 790));
      expect((p.periods, p.yearBase), (19, -p.months[11].left));
    });

    test('a month put right by hand changes the ones after it', () {
      final p = fillPast(
        loan(
          opening: -100000000,
          edits: {
            DateTime(2025, 8): (paid: 0, interest: null, worth: null),
            DateTime(2025, 9): (paid: 4000000, interest: 700000, worth: null),
          },
        ),
      );
      expect(p.payments, hasLength(18));
      expect(p.months[2].paid, 0);
      expect((p.months[3].paid, p.months[3].interest), (4000000, 700000));
      expect(p.months[4].interest, monthInterest(-p.months[3].left, 790));
    });

    test('a payment the user logged isn’t made twice', () {
      final p = fillPast(
        loan(moves: [(date: DateTime(2026, 2, 7), delta: 2022900)]),
      );
      final feb = p.months.singleWhere((m) => m.month == DateTime(2026, 2));
      expect((feb.logged, feb.paid), (2022900, 0));
      expect(p.payments, hasLength(18));
      expect(p.comesTo, -80000000);
    });

    test('never pays more than is owed', () {
      final p = fillPast(loan(opening: -5000000, target: 0));
      expect(p.months.last.left, 0);
      expect(p.payments.last.delta, lessThan(2022900));
      expect(p.comesTo, 0);
    });

    test('twenty years of months is quick', () {
      final watch = Stopwatch()..start();
      final p = fillPast(
        loan(first: DateTime(2007), target: -60000000, payment: 900000),
      );
      expect(p.months, hasLength(240));
      expect(p.comesTo, -60000000);
      expect(p.opening % 100, 0);
      expect(watch.elapsedMilliseconds, lessThan(1500));
    });
  });

  group('an investment', () {
    test('steady: yearly interest on every closed year', () {
      final p = fillPast(ppf(opening: 0));
      expect(
        [for (final i in p.interest) i.date],
        [DateTime(2025, 3, 31, 9), DateTime(2026, 3, 31, 9)],
      );
      // 12,500 on the 5th of twelve months: 78 months of it at 7.1%.
      expect(p.interest.first.delta, monthInterest(1250000 * 78, 710));
      expect(p.payments, hasLength(33));
    });

    test('steady: what was in it before is worked out from today', () {
      final p = fillPast(ppf(target: 60000000));
      expect(p.comesTo, 60000000);
      expect(p.opening, greaterThan(0));
      // More went in than is there: it can't have started below nothing.
      final less = fillPast(ppf(target: 1000000));
      expect(less.opening, 0);
      expect(less.comesTo, greaterThan(1000000));
    });

    test('market: known values explain the growth between them', () {
      final PastInput p = (
        kind: PlanKind.market,
        mode: InterestMode.floating,
        rates: const [],
        first: DateTime(2026, 1),
        payment: 1000000,
        payDay: 5,
        interestDay: 31,
        everyMonths: 1,
        nextInterest: null,
        nextPayment: null,
        today: today,
        opening: 0,
        target: 15000000,
        moves: const [],
        edits: {
          DateTime(2026, 6): (paid: null, interest: null, worth: 6600000),
        },
        known: [(date: DateTime(2026, 12, 1, 14), worth: 13500000)],
      );
      final past = fillPast(p);
      expect(past.payments, hasLength(12));
      expect(past.interest, isEmpty);
      expect(past.values, [
        (date: DateTime(2026, 6, 30, 20), delta: 600000),
        (date: DateTime(2026, 12, 1, 14), delta: 13500000 - 11600000),
      ]);
      expect(past.months[5].left, 6600000);
      expect(past.comesTo, 14500000);
    });
  });

  group('in the app', () {
    late AppDatabase db;
    late PlanRepository plans;
    late AccountRepository accounts;
    late int salary, car;
    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      plans = PlanRepository(db);
      accounts = AccountRepository(db);
      salary = await accounts.create(
        name: 'Salary',
        type: AccountType.bank,
        openingBalance: Money.parse('50000'),
      );
      car = await accounts.create(
        name: 'Car loan',
        type: AccountType.custom,
        openingBalance: Money.parse('800000') * -1,
        isLiability: true,
      );
      await plans.save(
        AccountPlansCompanion.insert(
          accountId: car,
          kind: PlanKind.loan,
          rates: const Value('2026-12-23:790'),
          interestDay: const Value(5),
          nextInterestDate: Value(DateTime(2027, 1, 5)),
          startDate: today,
          startBalanceMinor: const Value(80000000),
          paymentMinor: const Value(2022900),
          paymentDay: const Value(5),
          nextPaymentDate: Value(DateTime(2027, 1, 5)),
          payFromAccountId: Value(salary),
          autoPay: const Value(true),
        ),
      );
    });
    tearDown(() => db.close());

    Future<int> balance(int id) async {
      final c = ProviderContainer(
        overrides: [databaseProvider.overrideWithValue(db)],
      );
      final sub = c.listen(accountBalancesProvider, (_, _) {});
      await Future<void>.delayed(const Duration(milliseconds: 60));
      final minor = sub.read()[id]!.minor;
      c.dispose();
      return minor;
    }

    Future<void> save(Past p, {bool spending = true, int correction = 0}) =>
        plans.savePast(
          car,
          p,
          first: DateTime(2025, 6),
          rates: [(from: DateTime(2025, 5, 5), bps: 790)],
          asSpending: spending,
          correction: correction,
        );

    test('neither today’s loan nor the bank balance moves', () async {
      await save(fillPast(loan()));
      expect(await balance(car), -80000000);
      expect(await balance(salary), 5000000);
      final spent = await ExpenseRepository(
        db,
      ).totalsByCategory(DateTime(2025, 6), DateTime(2025, 7));
      expect(
        spent.values.single.minor,
        2022900,
        reason: 'in that month’s report',
      );
      final plan = (await plans.forAccount(car))!;
      expect(plan.startDate, DateTime(2025, 5, 5));
      expect(
        (plan.periodsPosted, plan.nextInterestDate),
        (19, DateTime(2027, 1, 5)),
      );
    });

    test('the months ahead carry on from there', () async {
      await save(fillPast(loan(mode: InterestMode.fixedYear)));
      await (db.update(db.accountPlans)).write(
        const AccountPlansCompanion(
          interestMode: Value(InterestMode.fixedYear),
        ),
      );
      final h = await plans.history(car);
      final december = h.moves.lastWhere((m) => m.delta < 0).delta;
      expect(await plans.catchUp(DateTime(2027, 1, 6)), 2);
      final january = (await plans.history(
        car,
      )).moves.lastWhere((m) => m.delta < 0).delta;
      expect(january, december, reason: 'same loan year, same interest');
      final bank = await plans.history(salary);
      expect(bank.opening + bank.moves.single.delta, 5000000 - 2022900);
    });

    test('filling in twice changes nothing; other figures only change '
        'what differs', () async {
      await save(fillPast(loan()));
      final one = await db.select(db.expenses).get();
      await save(fillPast(loan()));
      expect(await db.select(db.expenses).get(), one);
      expect(await db.select(db.ledgerEntries).get(), hasLength(19));

      await save(
        fillPast(
          loan(
            edits: {DateTime(2025, 8): (paid: 0, interest: null, worth: null)},
          ),
        ),
      );
      final two = await db.select(db.expenses).get();
      expect(two, hasLength(18));
      expect({
        for (final e in two) e.id,
      }, everyElement(isIn([for (final e in one) e.id])));
      expect(await balance(car), -80000000);
    });

    test('as money moved, not spending, and a correction kept apart', () async {
      final p = fillPast(loan(opening: -100000000));
      final off = -80000000 - p.comesTo;
      expect(off, isNot(0));
      await save(p, spending: false, correction: off);
      expect(await db.select(db.expenses).get(), isEmpty);
      expect(await balance(car), -80000000);
      final had = await plans.readRecord(car);
      expect(had.transfers, hasLength(19));
      expect(had.values.single.amountMinor, off);
      // Switching to spending swaps them over, once each.
      await save(p, correction: off);
      expect((await plans.readRecord(car)).transfers, isEmpty);
      expect(await db.select(db.expenses).get(), hasLength(19));
      expect(await balance(car), -80000000);
    });

    test(
      'what was changed by hand is recognised, the rest stays free',
      () async {
        final edits = {
          DateTime(2025, 8): (paid: 0, interest: null, worth: null),
          DateTime(2026, 1): (paid: null, interest: 555500, worth: null),
        };
        final p = fillPast(loan(edits: edits));
        await save(p);
        final had = await plans.readRecord(car);
        Map<DateTime, int> by(Iterable<(DateTime, int)> rows) => {
          for (final (d, v) in rows) monthOf(d): v.abs(),
        };
        expect(
          readPast(
            loan(opening: p.opening),
            paid: by([for (final e in had.expenses) (e.date, e.amountMinor)]),
            interest: by([
              for (final l in had.interest) (l.date, l.amountMinor),
            ]),
            knownFrom: DateTime(2025, 5, 5),
          ),
          edits,
        );
      },
    );

    test('an EMI already logged as an expense is tied to the loan', () async {
      final expenses = ExpenseRepository(db);
      final categories = await db.select(db.categories).get();
      final id = await expenses.add(
        amount: Money.fromMinor(2022900),
        categoryId: categories.first.id,
        date: DateTime(2026, 11, 6, 10),
        accountId: salary,
      );
      final bank = await balance(salary);
      final p = fillPast(
        loan(moves: [(date: DateTime(2026, 11, 6, 10), delta: 2022900)]),
      );
      await plans.savePast(
        car,
        p,
        first: DateTime(2025, 6),
        rates: [(from: DateTime(2025, 5, 5), bps: 790)],
        asSpending: true,
        linked: [id],
      );
      expect(await balance(car), -80000000);
      expect(await balance(salary), bank);
      expect(await db.select(db.expenses).get(), hasLength(19));
    });

    test('they say nothing about how long the app has been used', () async {
      final expenses = ExpenseRepository(db);
      await save(fillPast(loan()));
      expect(await expenses.earliestExpenseDate(), isNull);
      expect(await expenses.watchLifetimeStats().first, isEmpty);
    });

    test('a backup brings them back, merged or replaced', () async {
      await save(fillPast(loan()), spending: false);
      final file = await encodeEnvelope(await BackupRepository(db).exportAll());
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      final there = BackupRepository(other);
      for (var i = 0; i < 2; i++) {
        await there.mergeAll(await decodePayload(file));
        final rows = await other.select(other.ledgerEntries).get();
        expect(rows, hasLength(38), reason: 'merge ${i + 1}');
      }
      await there.replaceAll(await decodePayload(file));
      final id = (await other.select(other.accounts).get())
          .singleWhere((a) => a.name == 'Car loan')
          .id;
      final h = await PlanRepository(other).history(id);
      expect(h.opening + h.moves.fold(0, (s, m) => s + m.delta), -80000000);
    });
  });
}
