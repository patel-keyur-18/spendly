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
import 'package:spendly/features/ledger/ledger_repository.dart';
import 'package:spendly/features/plans/plan_repository.dart';

void main() {
  late AppDatabase db;
  late PlanRepository plans;
  late AccountRepository accounts;
  late int salary, car;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    plans = PlanRepository(db);
    accounts = AccountRepository(db);
    salary = await accounts.create(
      name: 'Salary account',
      type: AccountType.bank,
      openingBalance: Money.parse('500000'),
    );
    car = await accounts.create(
      name: 'Car loan',
      type: AccountType.custom,
      openingBalance: Money.parse('1000000') * -1,
      isLiability: true,
    );
  });
  tearDown(() => db.close());

  AccountPlansCompanion loan({
    InterestMode mode = InterestMode.floating,
    bool autoPay = true,
    bool spending = true,
    String rates = '2026-06-10:790',
  }) => AccountPlansCompanion.insert(
    accountId: car,
    kind: PlanKind.loan,
    interestMode: Value(mode),
    rates: Value(rates),
    interestDay: const Value(5),
    nextInterestDate: Value(DateTime(2026, 7, 5)),
    startDate: DateTime(2026, 6, 10),
    startBalanceMinor: const Value(100000000),
    paymentMinor: const Value(2022900),
    paymentDay: const Value(5),
    nextPaymentDate: Value(DateTime(2026, 7, 5)),
    payFromAccountId: Value(salary),
    autoPay: Value(autoPay),
    countAsSpending: Value(spending),
  );

  /// The balance the app shows, through the same providers the screens use.
  Future<int> balance(int id) async {
    final c = ProviderContainer(
      overrides: [databaseProvider.overrideWithValue(db)],
    );
    final sub = c.listen(accountBalancesProvider, (_, _) {});
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final minor = sub.read()[id]!.minor;
    c.dispose();
    // The engine's own reading of the history must agree with it.
    final h = await plans.history(id);
    expect(h.opening + h.moves.fold(0, (s, m) => s + m.delta), minor);
    return minor;
  }

  Future<List<LedgerEntryRow>> interest() => (db.select(
    db.ledgerEntries,
  )..where((l) => l.kind.equalsValue(LedgerEntryKind.interest))).get();

  test('nothing happens before the day', () async {
    await plans.save(loan());
    expect(await plans.catchUp(DateTime(2026, 7, 4, 23)), 0);
    expect(await balance(car), -100000000);
  });

  test('months missed while the app was shut are each added on their own day, '
      'once', () async {
    await plans.save(loan());
    expect(await plans.catchUp(DateTime(2026, 12, 23)), 12);
    expect(await balance(car), -91676500, reason: 'as on the drawing');
    expect(await balance(salary), 50000000 - 6 * 2022900);
    final added = await interest();
    expect(added.map((l) => l.date.month), [7, 8, 9, 10, 11, 12]);
    expect(added.map((l) => l.date.day).toSet(), {5});
    expect(added.first.amountMinor, -658300);

    // Opening the app again changes nothing.
    expect(await plans.catchUp(DateTime(2026, 12, 23, 18)), 0);
    expect(await balance(car), -91676500);
  });

  test('two starts at the same moment do not add anything twice', () async {
    await plans.save(loan());
    final now = DateTime(2026, 9, 6);
    final made = await Future.wait([plans.catchUp(now), plans.catchUp(now)]);
    expect(made.reduce((a, b) => a + b), 6);
    expect(await interest(), hasLength(3));
  });

  test('an EMI is one expense under EMI / Loan; deleting it puts the loan '
      'back', () async {
    await plans.save(loan());
    await plans.catchUp(DateTime(2026, 7, 5));
    final emi = (await db.select(db.expenses).get()).single;
    expect((emi.accountId, emi.toAccountId), (salary, car));
    expect(emi.note, 'Car loan EMI');
    final category = await (db.select(
      db.categories,
    )..where((c) => c.id.equals(emi.categoryId))).getSingle();
    expect(category.name, 'EMI / Loan');
    expect(await balance(car), -98635400);

    final expenses = ExpenseRepository(db);
    await expenses.delete(emi.id);
    expect(await balance(car), -100658300);
    expect(await balance(salary), 50000000);
    await expenses.restore(emi);
    expect(await balance(car), -98635400);
    // Editing the amount on the ordinary form keeps both sides together.
    await expenses.update(emi.id, amount: Money.parse('25000'));
    expect(await balance(car), -100658300 + 2500000);
    expect(await balance(salary), 50000000 - 2500000);
  });

  test('switched off, an EMI is a transfer and not spending', () async {
    await plans.save(loan(spending: false));
    await plans.catchUp(DateTime(2026, 7, 5));
    expect(await db.select(db.expenses).get(), isEmpty);
    expect(await balance(car), -98635400);
    expect(await balance(salary), 50000000 - 2022900);
  });

  test('interest never counts as income', () async {
    await plans.save(loan());
    await plans.catchUp(DateTime(2026, 9, 5));
    final total = await LedgerRepository(
      db,
    ).watchTotalInRange(DateTime(2026), DateTime(2027)).first;
    expect(total, Money.zero);
  });

  test('fixed for the year: the same interest for twelve months', () async {
    await plans.save(loan(mode: InterestMode.fixedYear));
    await plans.catchUp(DateTime(2027, 7, 6));
    final added = await interest();
    expect(added, hasLength(13));
    expect(added.take(12).map((l) => l.amountMinor).toSet(), {-658300});
    expect(added.last.amountMinor, greaterThan(-658300));
  });

  test('a changed rate only touches months still to come', () async {
    await plans.save(loan(rates: '2026-06-10:790;2026-08-20:900'));
    await plans.catchUp(DateTime(2026, 9, 5));
    final added = await interest();
    expect(added[0].amountMinor, -658300);
    expect(added[1].amountMinor, -649300);
    // 9% on what was left after August's EMI.
    expect(added[2].amountMinor, -((97261800 * 900 / 120000 / 100).round() * 100));
  });

  test('with automatic EMIs off, interest still comes and nothing is paid',
      () async {
    await plans.save(loan(autoPay: false));
    expect(await plans.catchUp(DateTime(2026, 8, 6)), 2);
    expect(await db.select(db.expenses).get(), isEmpty);
    final plan = (await plans.forAccount(car))!;
    expect(plan.nextPaymentDate, DateTime(2026, 7, 5), reason: 'still waiting');

    expect(
      await plans.payNow(
        car,
        Money.parse('20229'),
        DateTime(2026, 8, 6),
        countsAsNext: true,
      ),
      isTrue,
    );
    expect((await plans.forAccount(car))!.nextPaymentDate, DateTime(2026, 8, 5));
  });

  test('paying early is not paid again on the day; paying extra is extra',
      () async {
    await plans.save(loan());
    await plans.payNow(
      car,
      Money.parse('20229'),
      DateTime(2026, 7, 1),
      countsAsNext: true,
    );
    await plans.payNow(car, Money.parse('50000'), DateTime(2026, 7, 2));
    await plans.catchUp(DateTime(2026, 7, 5));
    expect(await db.select(db.expenses).get(), hasLength(2));
    expect((await plans.forAccount(car))!.nextPaymentDate, DateTime(2026, 8, 5));
  });

  test('the last EMI takes only what is left, then everything goes quiet',
      () async {
    await accounts.update(car, openingBalance: Money.parse('30000') * -1);
    await plans.save(loan());
    await plans.catchUp(DateTime(2027, 6, 1));
    expect(await balance(car), 0);
    expect(await db.select(db.expenses).get(), hasLength(2));
    expect(await interest(), hasLength(2));
    // Nothing can be overpaid by hand either.
    expect(
      await plans.payNow(car, Money.parse('100'), DateTime(2027, 6, 2)),
      isFalse,
    );
  });

  test('an archived loan waits until it is brought back', () async {
    await plans.save(loan());
    await accounts.setArchived(car, true);
    expect(await plans.catchUp(DateTime(2026, 8, 6)), 0);
  });

  group('investments', () {
    late int ppf;
    setUp(() async {
      ppf = await accounts.create(
        name: 'PPF',
        type: AccountType.custom,
        openingBalance: Money.parse('238111'),
        isInvestment: true,
      );
      await plans.save(
        AccountPlansCompanion.insert(
          accountId: ppf,
          kind: PlanKind.steady,
          rates: const Value('2026-04-01:710'),
          everyMonths: const Value(12),
          nextInterestDate: Value(DateTime(2027, 3, 31)),
          interestFrom: Value(DateTime(2026, 4)),
          startDate: DateTime(2026, 4),
          paymentMinor: const Value(1250000),
          nextPaymentDate: Value(DateTime(2026, 4, 5)),
          payFromAccountId: Value(salary),
          autoPay: const Value(true),
        ),
      );
    });

    test('monthly deposits, then a year of interest on 31 March', () async {
      expect(await plans.catchUp(DateTime(2026, 12, 23)), 9);
      expect(await balance(ppf), 35061100);
      expect(await balance(salary), 50000000 - 9 * 1250000);
      expect(await db.select(db.expenses).get(), isEmpty, reason: 'not spent');

      expect(await plans.catchUp(DateTime(2027, 4, 1)), 4);
      expect((await interest()).single.amountMinor, 2267500);
      expect((await interest()).single.date.day, 31);
      final plan = (await plans.forAccount(ppf))!;
      expect(plan.nextInterestDate, DateTime(2028, 3, 31));
      expect(plan.interestFrom, DateTime(2027, 4));
    });

    test('a new value is one dated entry, up or down', () async {
      final now = DateTime(2026, 12, 23, 10);
      await plans.setValue(ppf, Money.parse('240000'), now);
      expect(await balance(ppf), 24000000);
      await plans.setValue(
        ppf,
        Money.parse('230000'),
        now.add(const Duration(hours: 1)),
      );
      expect(await balance(ppf), 23000000);
      final rows = await (db.select(
        db.ledgerEntries,
      )..where((l) => l.kind.equalsValue(LedgerEntryKind.valuation))).get();
      expect(rows, hasLength(1));
      expect(rows.single.amountMinor, 23000000 - 23811100);
    });
  });

  test('a backup carries loans, their EMIs and interest to another phone',
      () async {
    await plans.save(loan());
    await plans.catchUp(DateTime(2026, 12, 23));
    final file = await encodeEnvelope(await BackupRepository(db).exportAll());

    Future<void> check(AppDatabase other) async {
      final p = PlanRepository(other);
      final rows = await other.select(other.accounts).get();
      final car2 = rows.firstWhere((a) => a.name == 'Car loan').id;
      final h = await p.history(car2);
      expect(h.opening + h.moves.fold(0, (s, m) => s + m.delta), -91676500);
      final plan = (await p.forAccount(car2))!;
      expect(plan.payFromAccountId, isNot(car2));
      expect(plan.nextPaymentDate, DateTime(2027, 1, 5));
      expect(await p.catchUp(DateTime(2026, 12, 23)), 0);
    }

    final replaced = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(replaced.close);
    await BackupRepository(replaced).replaceAll(await decodePayload(file));
    await check(replaced);

    final merged = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(merged.close);
    // Ids on this phone are different, so everything has to be re-pointed.
    await AccountRepository(merged).create(name: 'X', type: AccountType.cash);
    await BackupRepository(merged).mergeAll(await decodePayload(file));
    await check(merged);
    await BackupRepository(merged).mergeAll(await decodePayload(file));
    await check(merged);
  });

  test('delete all data leaves nothing behind', () async {
    await plans.save(loan());
    await plans.catchUp(DateTime(2026, 8, 6));
    await db.resetToDefaults();
    expect(await db.select(db.accountPlans).get(), isEmpty);
    expect(await db.select(db.ledgerEntries).get(), isEmpty);
    expect(await db.select(db.savingsGoals).get(), isEmpty);
    expect(await db.select(db.accounts).get(), isEmpty);
  });
}
