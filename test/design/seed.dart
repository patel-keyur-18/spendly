import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/budgets/budget_repository.dart';
import 'package:spendly/features/categories/category_repository.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/goals/goal_repository.dart';
import 'package:spendly/features/ledger/ledger_repository.dart';
import 'package:spendly/features/plans/plan_repository.dart';
import 'package:spendly/features/tags/tag_repository.dart';

Money rs(num v) => Money.fromMinor((v * 100).round());

/// The sample month the redesign was drawn with, laid out relative to [now]
/// so it always reads as "this month so far".
Future<AppDatabase> seededDatabase(DateTime now) async {
  final db = AppDatabase.forTesting(NativeDatabase.memory());
  final cats = CategoryRepository(db);
  final expenses = ExpenseRepository(db);
  final accounts = AccountRepository(db);
  final ledger = LedgerRepository(db);
  final budgets = BudgetRepository(db);
  final tags = TagRepository(db);
  final goals = GoalRepository(db);
  final settings = SettingsRepository(db);

  await settings.set(SettingsRepository.profileNameKey, 'Riya');
  await settings.set(
    SettingsRepository.lastBackupAtKey,
    DateTime(now.year, now.month, now.day, 9, 12).toIso8601String(),
  );
  await settings.set(SettingsRepository.lastBackupSizeKey, '184320');
  await settings.set(SettingsRepository.autoBackupEnabledKey, 'true');

  final all = await cats.watchAll().first;
  final id = {for (final c in all) c.name: c.id};
  const colors = {
    'Food': 0xFF6366F1,
    'Bills': 0xFF14B8A6,
    'Groceries': 0xFF22C55E,
    'Shopping': 0xFFEC4899,
    'Travel': 0xFFF59E0B,
    'Entertainment': 0xFFA855F7,
    'Home': 0xFF4F46E5,
  };
  for (final e in colors.entries) {
    await cats.recolor(id[e.key]!, e.value);
  }
  final order = [
    for (final n in colors.keys) id[n]!,
    for (final c in all)
      if (!colors.containsKey(c.name)) c.id,
  ];
  await cats.reorder(order);
  for (final n in ['Insurance', 'Education']) {
    await cats.archive(id[n]!);
  }

  final salary = await accounts.create(
    name: 'Salary account',
    type: AccountType.bank,
    openingBalance: rs(20000),
  );
  final cash = await accounts.create(
    name: 'Cash',
    type: AccountType.cash,
    openingBalance: rs(4020),
  );
  final meal = await accounts.create(
    name: 'Meal wallet',
    type: AccountType.wallet,
    openingBalance: rs(4490),
  );
  final card = await accounts.create(
    name: 'Credit card',
    type: AccountType.card,
    openingBalance: rs(-20),
    isLiability: true,
  );
  await accounts.setDefault(salary);
  await accounts.setFrequent(cash, true);

  Future<void> spend(
    String cat,
    num amount,
    DateTime d, {
    String? note,
    int? account,
    int? tag,
    String? fx,
    num? fxAmount,
  }) => expenses.add(
    amount: rs(amount),
    categoryId: id[cat]!,
    date: DateTime(d.year, d.month, d.day, 13, 30),
    note: note,
    accountId: account,
    tagId: tag,
    fxCurrency: fx,
    fxAmount: fxAmount == null ? null : rs(fxAmount),
  );

  DateTime day(int back) => DateTime(now.year, now.month, now.day - back);
  final m = DateTime(now.year, now.month);
  // This month, newest first. Built for a 22nd; earlier in a month the older
  // ones simply fall into the month before, which is still valid data.
  final rows = <(int, String, num, String?, int?)>[
    (0, 'Food', 420, 'Lunch, coffee', cash),
    (1, 'Groceries', 640, 'Fruit, milk', cash),
    (1, 'Food', 290, 'Lunch', card),
    (2, 'Travel', 440, 'Cab', card),
    (2, 'Food', 385, 'Takeaway', meal),
    (3, 'Groceries', 1240, 'Weekly groceries', salary),
    (3, 'Entertainment', 400, 'Movie ticket', cash),
    (4, 'Food', 745, 'Dinner', card),
    (4, 'Travel', 400, 'Metro card', cash),
    (5, 'Food', 916, 'Team lunch', meal),
    (5, 'Travel', 400, 'Cab', card),
    (6, 'Food', 520, 'Snacks', cash),
    (7, 'Groceries', 2935, 'Monthly groceries', card),
    (8, 'Food', 830, 'Pizza night', meal),
    (8, 'Entertainment', 620, 'Concert', cash),
    (9, 'Food', 540, null, cash),
    (10, 'Food', 860, 'Breakfast', card),
    (11, 'Travel', 310, 'Auto', cash),
    (12, 'Shopping', 2890, 'Winter jacket', card),
    (12, 'Food', 815, 'Brunch', card),
    (12, 'Travel', 630, 'Fuel share', salary),
    (13, 'Food', 740, 'Birthday dinner', salary),
    (14, 'Shopping', 120, null, cash),
    (15, 'Food', 199, 'Tea', cash),
    (15, 'Shopping', 285, null, cash),
    (16, 'Shopping', 240, 'Socks', cash),
    (17, 'Bills', 1450, 'Electricity', salary),
    (17, 'Shopping', 200, null, cash),
    (19, 'Shopping', 210, null, cash),
    (20, 'Bills', 3500, 'House help', salary),
    (20, 'Shopping', 170, null, cash),
    (20, 'Bills', 170, 'Newspaper', cash),
    (21, 'Bills', 780, 'Water', salary),
  ];
  for (final (back, cat, amount, note, account) in rows) {
    await spend(cat, amount, day(back), note: note, account: account);
  }

  final goa = await tags.create(
    name: 'Goa',
    colorValue: 0xFF0F766E,
    tripStartDate: DateTime(m.year, m.month - 1, 14),
    tripEndDate: DateTime(m.year, m.month - 1, 18),
  );
  final diwali = await tags.create(
    name: 'Diwali at home',
    colorValue: 0xFFB45309,
    tripStartDate: DateTime(m.year, m.month - 1, 6),
    tripEndDate: DateTime(m.year, m.month - 1, 10),
  );
  final bangkok = await tags.create(
    name: 'Bangkok',
    colorValue: 0xFF6366F1,
    fxCurrency: 'THB',
    fxRateMicros: 2600000,
    tripStartDate: DateTime(m.year, m.month - 4, 8),
    tripEndDate: DateTime(m.year, m.month - 4, 13),
  );

  // Last month, by category.
  final last = <(String, num, int, int?)>[
    ('Food', 5410, 15, goa),
    ('Food', 4000, 3, null),
    ('Bills', 7850, 5, null),
    ('Groceries', 4820, 21, null),
    ('Groceries', 3300, 8, diwali),
    ('Shopping', 3300, 25, null),
    ('Shopping', 3000, 7, diwali),
    ('Travel', 5240, 14, goa),
    ('Entertainment', 3990, 16, goa),
    ('Entertainment', 960, 28, null),
  ];
  for (final (cat, amount, d, tag) in last) {
    await spend(cat, amount, DateTime(m.year, m.month - 1, d), tag: tag);
  }
  // Bangkok, inside the month four back.
  final trip = <(int, String, num, String, num?)>[
    (8, 'Travel', 12400, 'Flights', null),
    (9, 'Food', 1092, 'Street food', 420),
    (9, 'Shopping', 3250, 'Weekend market', 1250),
    (9, 'Food', 2808, 'Rooftop dinner', 1080),
    (10, 'Food', 5300, 'Seafood', 2038.46),
    (10, 'Entertainment', 600, 'Temple entry', 230.77),
    (11, 'Entertainment', 2860, 'River cruise', 1100),
    (11, 'Travel', 2500, 'Tuk tuk and train', 961.54),
    (11, 'Entertainment', 940, 'Massage', 361.54),
    (12, 'Shopping', 4700, 'Gifts', 1807.69),
    (13, 'Shopping', 450, 'Airport', 173.08),
    (13, 'Entertainment', 1350, 'Muay Thai', 519.23),
  ];
  for (final (d, cat, amount, note, fx) in trip) {
    await spend(
      cat,
      amount,
      DateTime(m.year, m.month - 4, d),
      note: note,
      tag: bangkok,
      fx: fx == null ? null : 'THB',
      fxAmount: fx,
    );
  }
  await spend('Bills', 10650, DateTime(m.year, m.month - 4, 20));
  for (final (back, total) in [(5, 31200), (3, 35400), (2, 38150)]) {
    var left = total;
    for (final (cat, share) in [
      ('Food', 0.2),
      ('Bills', 0.16),
      ('Groceries', 0.15),
      ('Travel', 0.11),
      ('Shopping', 0.09),
    ]) {
      final v = (total * share).round();
      left -= v;
      await spend(cat, v, DateTime(m.year, m.month - back, 12));
    }
    await spend('Home', left, DateTime(m.year, m.month - back, 3));
  }

  // Money in, and a transfer.
  for (var i = 5; i >= 0; i--) {
    await ledger.addIncome(
      amount: rs(62000),
      date: DateTime(m.year, m.month - i, 1),
      accountId: i == 0 ? salary : null,
      sourceLabel: 'Salary',
    );
    await ledger.addIncome(
      amount: rs([6000, 6000, 4000, 2000, 8500, 500][i]),
      date: DateTime(
        m.year,
        m.month - i,
        i == 0 && now.day < 12 ? now.day : 12,
      ),
      accountId: i == 0 ? salary : null,
      sourceLabel: 'Freelance',
    );
  }
  await ledger.addTransfer(
    amount: rs(3000),
    date: day(17),
    fromAccountId: salary,
    toAccountId: cash,
  );

  // Repeating payments: two waiting, two to come, and the salary.
  Future<void> repeat(String cat, num amount, String note, DateTime next) =>
      expenses.add(
        amount: rs(amount),
        categoryId: id[cat]!,
        date: DateTime(next.year, next.month - 1, next.day),
        note: note,
        isRecurring: true,
        recurrence: Recurrence.monthly,
        nextDueDate: next,
        templateOnly: true,
      );
  await repeat('Bills', 999, 'Broadband', day(0));
  await repeat('Fitness', 700, 'Gym', day(1));
  await repeat('Entertainment', 649, 'Streaming', day(-6));
  await repeat('Home', 3500, 'House help', day(-11));
  await ledger.addIncome(
    amount: rs(62000),
    date: DateTime(m.year, m.month, 1),
    accountId: salary,
    sourceLabel: 'Salary',
    isRecurring: true,
    recurrence: Recurrence.monthly,
    nextDueDate: DateTime(m.year, m.month + 1, 1),
    templateOnly: true,
  );

  await budgets.setOverall(now, rs(45000));
  await budgets.setOverall(DateTime(m.year, m.month - 1), rs(45000));
  for (final (cat, amount) in [
    ('Food', 11000),
    ('Bills', 8000),
    ('Groceries', 9000),
    ('Shopping', 3500),
    ('Travel', 5000),
    ('Entertainment', 3000),
  ]) {
    await budgets.setForCategory(now, id[cat]!, rs(amount));
  }

  for (final (name, target, saved) in [
    ('Emergency fund', 200000, 120000),
    ('New laptop', 80000, 42000),
    ('Wedding gift', 10000, 10000),
  ]) {
    final g = await goals.create(name: name, target: rs(target));
    await (db.update(db.savingsGoals)..where((t) => t.id.equals(g))).write(
      SavingsGoalsCompanion(
        savedMinor: Value(saved * 100),
        createdAt: Value(DateTime(2026, 1, g)),
      ),
    );
  }
  return db;
}

/// The accounts the second round was drawn with, on top of
/// [seededDatabase]: a car loan six EMIs in, a PPF, NPS and shares, and two
/// paydays still to come into the salary account.
Future<Map<String, int>> seedPlans(AppDatabase db, DateTime now) async {
  final accounts = AccountRepository(db);
  final plans = PlanRepository(db);
  final ledger = LedgerRepository(db);
  final today = DateTime(now.year, now.month, now.day);
  final salary = (await db.select(db.accounts).get())
      .firstWhere((a) => a.name == 'Salary account')
      .id;
  DateTime month(int back, [int day = 1]) =>
      DateTime(now.year, now.month - back, day);

  Future<int> make(
    String name,
    num opening,
    int color,
    String icon, {
    bool owed = false,
  }) => accounts.create(
    name: name,
    type: AccountType.custom,
    openingBalance: rs(owed ? -opening : opening),
    isLiability: owed,
    isInvestment: !owed,
    includeInNetWorth: false,
    customTypeName: owed ? 'Loan' : 'Investment',
    customTypeIcon: icon,
    customTypeColorValue: color,
  );

  // EMIs on the 5th: six of them by the 5th of this month.
  final car = await make('Car loan', 1000000, 0xFF9F1239, '🚗', owed: true);
  final firstEmi = today.day >= 5 ? month(5, 5) : month(6, 5);
  await plans.save(
    AccountPlansCompanion.insert(
      accountId: car,
      kind: PlanKind.loan,
      rates: Value('${isoDay(month(7))}:790'),
      interestDay: const Value(5),
      nextInterestDate: Value(firstEmi),
      startDate: DateTime(firstEmi.year, firstEmi.month - 1, 10),
      startBalanceMinor: const Value(100000000),
      paymentMinor: const Value(2022900),
      nextPaymentDate: Value(firstEmi),
      payFromAccountId: Value(salary),
      autoPay: const Value(true),
    ),
  );

  final ppf = await make('PPF', 238111, 0xFF7C3AED, '🐷');
  final april = DateTime(now.month >= 4 ? now.year : now.year - 1, 4);
  await plans.save(
    AccountPlansCompanion.insert(
      accountId: ppf,
      kind: PlanKind.steady,
      rates: Value('${isoDay(april)}:710'),
      everyMonths: const Value(12),
      nextInterestDate: Value(DateTime(april.year + 1, 3, 31)),
      interestFrom: Value(april),
      startDate: april,
      paymentMinor: const Value(1250000),
      nextPaymentDate: Value(DateTime(april.year, 4, 5)),
      payFromAccountId: Value(salary),
      autoPay: const Value(true),
      earnedBeforeMinor: const Value(3811100),
    ),
  );
  await plans.catchUp(now);
  // Those months were paid from money that isn't part of the sample.
  final h = await plans.history(salary);
  final out = h.moves
      .where((m) => m.delta == -2022900 || m.delta == -1250000)
      .fold(0, (s, m) => s - m.delta);
  await accounts.update(salary, openingBalance: Money.fromMinor(2000000 + out));

  Future<int> market(String name, int color, String icon, num opening) async {
    final id = await make(name, opening, color, icon);
    await plans.save(
      AccountPlansCompanion.insert(
        accountId: id,
        kind: PlanKind.market,
        startDate: month(9),
        remindToUpdate: const Value(true),
        payFromAccountId: Value(salary),
      ),
    );
    return id;
  }

  final nps = await market('NPS', 0xFF0369A1, '👴', 100000);
  for (var k = 5; k >= 1; k--) {
    await db
        .into(db.ledgerEntries)
        .insert(
          LedgerEntriesCompanion.insert(
            amountMinor: 1000000,
            date: month(k, 5),
            kind: const Value(LedgerEntryKind.transfer),
            accountId: Value(salary),
            counterAccountId: Value(nps),
          ),
        );
  }
  await accounts.update(
    salary,
    openingBalance: Money.fromMinor(2000000 + out + 5000000),
  );
  await plans.setValue(nps, rs(171000), month(2, 20));
  await plans.setValue(nps, rs(186500), month(0));
  final shares = await market('Shares', 0xFF15803D, '📈', 80000);
  await plans.setValue(shares, rs(95200), month(0));

  for (final (label, amount, back) in [
    ('Rent from flat', 18000, 2),
    ('Freelance retainer', 12000, 0),
  ]) {
    final end = DateTime(now.year, now.month + 1, 0);
    final day = DateTime(end.year, end.month, end.day - back);
    await ledger.addIncome(
      amount: rs(amount),
      date: DateTime(day.year, day.month - 1, back == 0 ? 31 : day.day),
      accountId: salary,
      sourceLabel: label,
      isRecurring: true,
      recurrence: Recurrence.monthly,
      nextDueDate: day,
      templateOnly: true,
    );
  }
  return {
    'salary': salary,
    'car': car,
    'ppf': ppf,
    'nps': nps,
    'shares': shares,
  };
}

/// Events as the second round drew them: two going on, one of them with money
/// back from insurance. Returns the hospital's id.
Future<int> seedEvents(AppDatabase db, DateTime now) async {
  final tags = TagRepository(db);
  final all = await db.select(db.categories).get();
  int cat(String n) => all.firstWhere((c) => c.name == n).id;
  Future<int> event(
    String name,
    String icon,
    int color,
    int since, {
    num? limit,
  }) => tags.create(
    name: name,
    colorValue: color,
    icon: icon,
    limitMinor: limit == null ? null : rs(limit).minor,
    tripStartDate: DateTime(now.year, now.month, now.day - since),
    autoTag: false,
  );
  final hospital = await event(
    "Papa's surgery",
    '🏥',
    0xFF0F766E,
    21,
    limit: 250000,
  );
  final kitchen = await event(
    'Kitchen makeover',
    '🏗️',
    0xFFB45309,
    33,
    limit: 150000,
  );
  for (final (tag, c, amount, note, back) in [
    (hospital, 'Health', 138400, 'Hospital bill', 11),
    (hospital, 'Health', 1200, 'Follow-up visit', 2),
    (hospital, 'Health', 26200, 'Medicines', 9),
    (hospital, 'Travel', 9600, 'Cabs', 6),
    (hospital, 'Food', 8900, 'Meals', 7),
    (kitchen, 'Home', 96400, 'Cabinets', 30),
  ]) {
    await ExpenseRepository(db).add(
      amount: rs(amount),
      categoryId: cat(c),
      date: DateTime(now.year, now.month, now.day - back, 12),
      note: note,
      tagId: tag,
    );
  }
  await LedgerRepository(db).addIncome(
    amount: rs(120000),
    date: DateTime(now.year, now.month, now.day - 3),
    sourceLabel: 'Insurance paid back',
    tagId: hospital,
  );
  return hospital;
}

/// Goals as the second round drew them: this year's NPS reached and waiting,
/// an emergency fund part way, and last year's NPS achieved.
Future<int> seedGoals(AppDatabase db, DateTime now, {int? nps}) async {
  await db.delete(db.savingsGoals).go();
  final goals = GoalRepository(db);
  final year = now.month >= 4 ? now.year : now.year - 1;
  Future<int> goal(
    String name,
    num target,
    num saved,
    DateTime start,
    DateTime end, {
    int? to,
  }) async {
    final id = await goals.create(
      name: name,
      target: rs(target),
      startDate: start,
      endDate: end,
      toAccountId: to,
    );
    await goals.adjustSaved(id, rs(saved));
    return id;
  }

  final fund = await goal(
    'Emergency fund',
    200000,
    120000,
    DateTime(year),
    DateTime(year + 1, 7, 0),
  );
  final last = await goal(
    'NPS for last year',
    50000,
    50000,
    DateTime(year - 1, 4),
    DateTime(year, 4, 0),
    to: nps,
  );
  await goals.achieve(last, GoalOutcome.moved, DateTime(year, 3, 12), to: nps);
  final id = await goal(
    'NPS for this year',
    50000,
    50000,
    DateTime(year, 4),
    DateTime(year + 1, 4, 0),
    to: nps,
  );
  assert(fund < id);
  return id;
}

String isoDay(DateTime d) => d.toIso8601String().split('T').first;
