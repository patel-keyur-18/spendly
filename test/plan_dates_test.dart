import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/backup/backup_format.dart';
import 'package:spendly/features/backup/backup_repository.dart';
import 'package:spendly/features/plans/payout_form.dart';
import 'package:spendly/features/plans/plan_look.dart';
import 'package:spendly/features/plans/plan_math.dart';
import 'package:spendly/features/plans/plan_past.dart';
import 'package:spendly/features/plans/plan_repository.dart';

/// Interest on its own day and by hand, plans that pay a fixed amount back,
/// and dates put right on past months.
void main() {
  late AppDatabase db;
  late PlanRepository plans;
  late AccountRepository accounts;
  late int salary, car, lic, ppf;
  final today = DateTime(2026, 12, 24);

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    plans = PlanRepository(db);
    accounts = AccountRepository(db);
    salary = await accounts.create(
      name: 'Salary',
      type: AccountType.bank,
      openingBalance: Money.parse('500000'),
    );
    car = await accounts.create(
      name: 'Car loan',
      type: AccountType.custom,
      openingBalance: Money.parse('-1000000'),
      isLiability: true,
    );
    lic = await accounts.create(
      name: 'LIC',
      type: AccountType.custom,
      isInvestment: true,
    );
    ppf = await accounts.create(
      name: 'PPF',
      type: AccountType.custom,
      openingBalance: Money.parse('200000'),
      isInvestment: true,
    );
  });
  tearDown(() => db.close());

  Future<int> balance(int id) async {
    final h = await plans.history(id);
    return h.moves.fold<int>(h.opening, (s, m) => s + m.delta);
  }

  Future<List<LedgerEntryRow>> interest(int id) async => [
    for (final l in await db.select(db.ledgerEntries).get())
      if (l.kind == LedgerEntryKind.interest && l.accountId == id) l,
  ];

  Future<void> loan({
    required DateTime next,
    InterestMode mode = InterestMode.floating,
    bool autoPay = false,
    int day = 24,
  }) => plans.save(
    AccountPlansCompanion.insert(
      accountId: car,
      kind: PlanKind.loan,
      interestMode: Value(mode),
      rates: const Value('2026-12-24:790'),
      interestDay: Value(day),
      nextInterestDate: Value(next),
      startDate: today,
      startBalanceMinor: const Value(100000000),
      paymentMinor: const Value(2022900),
      paymentDay: Value(day),
      nextPaymentDate: Value(next),
      payFromAccountId: Value(salary),
      autoPay: Value(autoPay),
    ),
  );

  Future<void> policy({
    int every = 12,
    DateTime? next,
    DateTime? until,
    bool autoPay = true,
  }) => plans.save(
    AccountPlansCompanion.insert(
      accountId: lic,
      kind: PlanKind.payout,
      startDate: DateTime(2024, 6, 5),
      paymentMinor: const Value(1200000),
      paymentDay: const Value(5),
      paymentEveryMonths: Value(every),
      paymentUntil: Value(until ?? DateTime(2028, 6, 5)),
      nextPaymentDate: Value(next ?? DateTime(2027, 6, 5)),
      payFromAccountId: Value(salary),
      autoPay: Value(autoPay),
      maturesOn: Value(DateTime(2030, 6, 5)),
      maturesMinor: const Value(9000000),
    ),
  );

  group('a day of the month', () {
    test('counts today when today is the day', () {
      expect(firstOnDay(today, 24), today);
      expect(firstOnDay(DateTime(2026, 12, 24, 23), 24), today);
      expect(firstOnDay(today, 25), DateTime(2026, 12, 25));
      expect(firstOnDay(today, 5), DateTime(2027, 1, 5));
      expect(firstOnDay(DateTime(2026, 2, 28), 31), DateTime(2026, 2, 28));
    });
    test('payments come round until the last', () {
      List<DateTime> days(int every, DateTime until) => paymentDays(
        DateTime(2024, 1, 31),
        day: 31,
        every: every,
        until: until,
      );
      expect(days(12, DateTime(2026, 1, 31)), hasLength(3));
      expect(days(1, DateTime(2024, 4, 30)), [
        DateTime(2024, 1, 31),
        DateTime(2024, 2, 29),
        DateTime(2024, 3, 31),
        DateTime(2024, 4, 30),
      ]);
      expect(days(0, DateTime(2024, 1, 31)), [DateTime(2024, 1, 31)]);
    });
  });

  group('interest', () {
    test('set up on its own day, it is added that day and only once', () async {
      await loan(next: firstOnDay(today, 24));
      expect(await plans.catchUp(today), 1);
      expect(await plans.catchUp(today), 0);
      final added = (await interest(car)).single;
      expect(added.amountMinor, -monthInterest(100000000, 790));
      expect(added.date, DateTime(2026, 12, 24, 9));
      final plan = (await plans.forAccount(car))!;
      expect(plan.nextInterestDate, DateTime(2027, 1, 24));
    });

    test('is on the balance corrected that same day', () async {
      await plans.setValue(car, Money.parse('-800000'), today);
      await loan(next: today);
      await plans.catchUp(today);
      expect(
        (await interest(car)).single.amountMinor,
        -monthInterest(80000000, 790),
      );
    });

    test('by hand for the month that is due stands for it', () async {
      await loan(next: DateTime(2026, 12, 28), day: 28);
      await plans.addInterest(car, Money.parse('6500'), today);
      expect(await balance(car), -100000000 - 650000);
      expect(await plans.catchUp(DateTime(2026, 12, 30)), 0);
      expect(await plans.catchUp(DateTime(2027, 1, 28)), 1);
    });

    test('by hand for a missed month leaves the next one due', () async {
      await loan(next: DateTime(2027, 1, 24), mode: InterestMode.fixedYear);
      await plans.addInterest(car, Money.parse('6583'), today);
      final plan = (await plans.forAccount(car))!;
      expect(plan.nextInterestDate, DateTime(2027, 1, 24));
      // December began the loan's year, so January charges the same.
      expect((plan.periodsPosted, plan.yearBaseMinor), (1, 100000000));
      expect(await plans.catchUp(DateTime(2027, 1, 24)), 1);
      expect(
        (await interest(car)).last.amountMinor,
        -monthInterest(100000000, 790),
      );
      // One more in a month that has some is only one more.
      await plans.addInterest(car, Money.parse('10'), today);
      expect((await plans.forAccount(car))!.periodsPosted, 2);
    });

    test('by hand on an investment adds to it', () async {
      await plans.save(
        AccountPlansCompanion.insert(
          accountId: ppf,
          kind: PlanKind.steady,
          rates: const Value('2026-04-01:710'),
          everyMonths: const Value(12),
          nextInterestDate: Value(DateTime(2027, 3, 31)),
          interestFrom: Value(DateTime(2026, 4)),
          startDate: DateTime(2026, 4),
        ),
      );
      await plans.addInterest(ppf, Money.parse('500'), today);
      expect(await balance(ppf), 20050000);
      final plan = (await plans.forAccount(ppf))!;
      expect(plan.nextInterestDate, DateTime(2027, 3, 31));
      expect(plan.interestFrom, DateTime(2026, 4));

      // And stays when the earlier months are filled in around it.
      final had = await plans.readRecord(ppf);
      final input = PastInput(
        kind: PlanKind.steady,
        mode: InterestMode.floating,
        rates: plan.rateList,
        first: DateTime(2026, 5),
        payment: 1000000,
        payDay: 5,
        interestDay: 31,
        everyMonths: 12,
        nextInterest: plan.nextInterestDate,
        nextPayment: null,
        today: today,
        opening: null,
        target: 20050000,
        moves: had.moves,
        edits: const {},
        known: const [],
      );
      final edits = readPast(
        input,
        paid: const {},
        interest: {DateTime(2026, 12): 50000},
        interestOn: {DateTime(2026, 12): today},
        knownFrom: DateTime(2026, 4),
      );
      final past = fillPast(input.copyWith(edits: edits));
      expect(past.interest, [(date: DateTime(2026, 12, 24, 9), delta: 50000)]);
      expect(past.comesTo, 20050000);
    });
  });

  group('a fixed amount back', () {
    test('is paid once a year from the bank until the last one', () async {
      await policy();
      expect(paymentsLeft((await plans.forAccount(lic))!), 2);
      expect(await plans.catchUp(DateTime(2027, 6, 4)), 0);
      expect(await plans.catchUp(DateTime(2027, 6, 5)), 1);
      expect(await balance(lic), 1200000);
      expect(await balance(salary), 50000000 - 1200000);
      expect(await plans.catchUp(DateTime(2035)), 1);
      final plan = (await plans.forAccount(lic))!;
      expect(plan.nextPaymentDate, isNull);
      expect(await balance(lic), 2400000);
      expect(await interest(lic), isEmpty, reason: 'no interest to follow');
    });

    test('paying one yourself moves on a year', () async {
      await policy(autoPay: false);
      expect(await plans.catchUp(DateTime(2027, 7)), 0);
      expect(
        await plans.payNow(
          lic,
          Money.parse('12000'),
          DateTime(2027, 7),
          countsAsNext: true,
        ),
        isTrue,
      );
      final plan = (await plans.forAccount(lic))!;
      expect(plan.nextPaymentDate, DateTime(2028, 6, 5));
    });

    test('the money goes to the bank and what it earned shows', () async {
      await policy();
      await plans.catchUp(DateTime(2030));
      final bank = await balance(salary);
      await plans.payOut(
        lic,
        Money.parse('90000'),
        DateTime(2030, 6, 5),
        to: salary,
      );
      expect(await balance(lic), 0);
      expect(await balance(salary), bank + 9000000);
      expect((await interest(lic)).single.amountMinor, 9000000 - 2400000);
      final plan = (await plans.forAccount(lic))!;
      expect(isPaidOut(plan, 0), isTrue);
      expect(await plans.catchUp(DateTime(2031)), 0);
    });

    test('coming back early stops the payments, even at a loss', () async {
      await policy();
      await plans.catchUp(DateTime(2027, 6, 5));
      await plans.payOut(
        lic,
        Money.parse('10000'),
        DateTime(2027, 9),
        to: salary,
      );
      expect(await balance(lic), 0);
      expect((await interest(lic)).single.amountMinor, -200000);
      expect(await plans.catchUp(DateTime(2030)), 0);
    });

    test('earlier payments go in on their own days', () async {
      await policy();
      final past = fillPast(
        PastInput(
          kind: PlanKind.payout,
          mode: InterestMode.floating,
          rates: const [],
          first: DateTime(2024, 6),
          payment: 1200000,
          payDay: 5,
          payEvery: 12,
          payUntil: DateTime(2028, 6, 5),
          interestDay: 31,
          everyMonths: 1,
          nextInterest: null,
          nextPayment: DateTime(2027, 6, 5),
          today: today,
          opening: 0,
          target: 3600000,
          moves: const [],
          edits: const {},
          known: const [],
        ),
      );
      expect(past.payments.map((m) => m.date), [
        for (final y in [2024, 2025, 2026]) DateTime(y, 6, 5, 9, 1),
      ]);
      await plans.savePast(
        lic,
        past,
        first: DateTime(2024, 6),
        rates: const [],
      );
      expect(await balance(lic), 3600000);
      expect(await balance(salary), 50000000, reason: 'paid long ago');
      final plan = (await plans.forAccount(lic))!;
      expect(plan.startDate, DateTime(2024, 6, 5));
      expect((plan.rates, plan.paymentEveryMonths), ('', 12));
    });

    test('survives a backup, with the account’s own colour', () async {
      await policy();
      await accounts.update(lic, colorValue: const Value(0xFF14B8A6));
      final file = await encodeEnvelope(await BackupRepository(db).exportAll());
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      final there = BackupRepository(other);
      Future<void> check() async {
        final row = (await other.select(other.accounts).get()).singleWhere(
          (a) => a.name == 'LIC',
        );
        expect(row.colorValue, 0xFF14B8A6);
        final plan = (await PlanRepository(other).forAccount(row.id))!;
        expect(plan.kind, PlanKind.payout);
        expect(
          (plan.paymentEveryMonths, plan.paymentUntil, plan.maturesMinor),
          (12, DateTime(2028, 6, 5), 9000000),
        );
        expect(plan.maturesOn, DateTime(2030, 6, 5));
      }

      await there.mergeAll(await decodePayload(file));
      await check();
      await there.replaceAll(await decodePayload(file));
      await check();
    });

    test('the form works out dates and counts from what the policy says', () {
      final d = PayoutDraft(today, null)
        ..start = DateTime(2020, 6, 5)
        ..each = 1200000
        ..back = 25000000;
      expect((d.days.length, d.made.length), (15, 7));
      expect(d.until, DateTime(2034, 6, 5));
      expect(d.next, DateTime(2027, 6, 5));
      expect(d.matures, DateTime(2035, 6, 5));
      expect((d.total, d.missing), (18000000, null));
      d
        ..setEvery(3)
        ..stepTerm(-1);
      expect((d.term, d.days.length), (174, 58));

      // A deposit made today: still to come from the bank, or in already.
      final fd = PayoutDraft(today, null)
        ..setEvery(0)
        ..each = 10000000;
      expect(fd.days, [today]);
      expect((fd.dueToday, fd.next), (true, today));
      fd.paidToday = true;
      expect(fd.next, isNull);
      expect(fd.made, [today]);
      expect(fd.missing, contains('get back'));
      fd
        ..back = 1
        ..maturesTyped = DateTime(2026);
      expect(fd.missing, contains('before the last'));
    });
  });

  group('dates of past months', () {
    PastInput input({
      Map<DateTime, PastEdit> edits = const {},
      int day = 5,
      DateTime? next,
      int? opening,
    }) => PastInput(
      kind: PlanKind.loan,
      mode: InterestMode.floating,
      rates: [(from: DateTime(2020), bps: 790)],
      first: DateTime(2026, 6),
      payment: 2022900,
      payDay: day,
      interestDay: day,
      everyMonths: 1,
      nextInterest: next ?? DateTime(2027, 1, 5),
      nextPayment: next ?? DateTime(2027, 1, 5),
      today: today,
      opening: opening,
      target: -100000000,
      moves: const [],
      edits: edits,
      known: const [],
    );
    final moved = {
      DateTime(2026, 8): PastEdit(paidOn: DateTime(2026, 8, 3)),
      DateTime(2026, 9): PastEdit(
        paidOn: DateTime(2026, 9, 9),
        interest: 700000,
        interestOn: DateTime(2026, 9, 12),
      ),
    };

    Future<void> save(Past p) => plans.savePast(
      car,
      p,
      first: DateTime(2026, 6),
      rates: [(from: DateTime(2026, 5, 5), bps: 790)],
      asSpending: true,
    );

    Map<DateTime, PastEdit> reread(PastInput p, PastRecord had) => readPast(
      p,
      paid: {for (final e in had.expenses) monthOf(e.date): e.amountMinor},
      paidOn: {for (final e in had.expenses) monthOf(e.date): dayOf(e.date)},
      interest: {for (final l in had.interest) monthOf(l.date): -l.amountMinor},
      interestOn: {
        for (final l in had.interest) monthOf(l.date): dayOf(l.date),
      },
      knownFrom: DateTime(2026, 5, 5),
    );

    test('move the entry, never the amounts', () {
      final plain = fillPast(input());
      final p = fillPast(
        input(edits: {DateTime(2026, 8): moved[DateTime(2026, 8)]!}),
      );
      expect(p.opening, plain.opening);
      expect(p.comesTo, -100000000);
      expect(
        p.payments.map((m) => m.delta),
        plain.payments.map((m) => m.delta),
      );
      expect(
        p.interest.map((m) => m.delta),
        plain.interest.map((m) => m.delta),
      );
      expect(p.payments[2].date, DateTime(2026, 8, 3, 9, 1));
      expect(p.months[2].payOn, DateTime(2026, 8, 3));
    });

    test('are kept, recognised again, and change the same rows', () async {
      await loan(next: DateTime(2027, 1, 5), day: 5);
      await save(fillPast(input()));
      final before = await db.select(db.expenses).get();
      final p = fillPast(input(edits: moved));
      await save(p);
      final had = await plans.readRecord(car);
      expect(
        {for (final e in had.expenses) e.id},
        {for (final e in before) e.id},
      );
      expect(
        had.expenses.map((e) => dayOf(e.date)),
        contains(DateTime(2026, 9, 9)),
      );
      expect(
        had.interest.map((e) => dayOf(e.date)),
        contains(DateTime(2026, 9, 12)),
      );
      expect(await balance(car), -100000000);
      expect(reread(input(opening: p.opening), had), moved);
    });

    test('stay when the loan’s day changes afterwards', () async {
      await loan(next: DateTime(2027, 1, 5), day: 5);
      final p = fillPast(input());
      await save(p);
      final had = await plans.readRecord(car);
      // From the 5th to the 28th, which December hasn't reached yet.
      final now = input(
        day: 28,
        next: DateTime(2027, 1, 28),
        opening: p.opening,
      );
      final again = fillPast(now.copyWith(edits: reread(now, had)));
      expect(again.payments, p.payments);
      expect(again.interest, p.interest);
      expect(again.comesTo, p.comesTo);
    });
  });
}
