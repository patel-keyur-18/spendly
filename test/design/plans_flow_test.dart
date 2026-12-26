import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/plans/plan_past_screen.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/accounts/account_detail_screen.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/accounts/account_look.dart';
import 'package:spendly/features/accounts/account_page.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/accounts/accounts_screen.dart';
import 'package:spendly/features/accounts/widgets/coming_in.dart';
import 'package:spendly/features/plans/invest_screen.dart';
import 'package:spendly/features/plans/loan_screen.dart';
import 'package:spendly/features/plans/payout_screen.dart';
import 'package:spendly/features/plans/plan_math.dart';
import 'package:spendly/features/plans/plan_repository.dart';

import 'harness.dart';
import 'seed.dart';

/// Loans, investments and money coming in, driven through their own buttons
/// and checked against what ends up in the database.
void main() {
  final now = DateTime.now();

  void flow(
    String name,
    Widget Function(Map<String, AccountRow> accounts) screen,
    Future<void> Function(WidgetTester t, AppDatabase db, Map<String, int> ids)
    body, {
    bool skip = false,
  }) => testWidgets(name, skip: skip, (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(780, 2600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final (db, ids, rows) = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      final ids = await seedPlans(db, now);
      final repo = AccountRepository(db);
      ids['owed'] = await repo.create(
        name: 'Flat loan',
        type: AccountType.custom,
        openingBalance: Money.parse('-300000'),
        isLiability: true,
        includeInNetWorth: false,
      );
      ids['policy'] = await repo.create(
        name: 'LIC Jeevan',
        type: AccountType.custom,
        isInvestment: true,
        includeInNetWorth: false,
        customTypeName: 'Investment',
      );
      return (
        db,
        ids,
        {for (final e in ids.entries) e.key: (await repo.byId(e.value))!},
      );
    }))!;
    await t.pumpWidget(appFor(db, screen(rows)));
    await settle(t);
    await body(t, db, ids);
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });

  Future<T> read<T>(WidgetTester t, Future<T> Function() f) async =>
      (await t.runAsync(f)) as T;
  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await settle(t);
  }

  Finder label(Pattern p) => find.bySemanticsLabel(p);

  Future<int> balance(AppDatabase db, int id) async {
    final h = await PlanRepository(db).history(id);
    return balanceOn(h.opening, h.moves, now);
  }

  group('what is still to come this month', () {
    LedgerEntryRow payday(
      DateTime next, {
      Recurrence every = Recurrence.monthly,
    }) => LedgerEntryRow(
      id: 1,
      amountMinor: 100,
      date: DateTime(2026, 1, next.day),
      accountId: 7,
      kind: LedgerEntryKind.income,
      createdAt: DateTime(2026),
      isRecurring: true,
      recurrence: every,
      nextDueDate: next,
      templateOnly: true,
    );
    final at = DateTime(2026, 12, 23);
    test('only this account, only up to the end of the month', () {
      final due = [
        payday(DateTime(2026, 12, 28)),
        payday(DateTime(2027, 1, 1)),
      ];
      expect(comingInto(7, due, at).map((c) => c.day), [
        DateTime(2026, 12, 28),
      ]);
      expect(comingInto(8, due, at), isEmpty);
    });
    test('a missed payday still counts, and a weekly one ticks in order', () {
      final c = comingInto(7, [
        payday(DateTime(2026, 12, 15), every: Recurrence.weekly),
      ], at);
      expect(c.map((c) => c.day.day), [15, 22, 29]);
      expect(c.map((c) => c.next), [true, false, false]);
    });
  });

  flow(
    'ticking a payday adds it once, moves the series on, and can be undone',
    (a) => AccountPage(account: a['salary']!),
    (t, db, ids) async {
      final before = await read(t, () => balance(db, ids['salary']!));
      await tap(t, label(RegExp('still to come')));
      expect(find.text('Rent from flat'), findsOneWidget);
      final tick = label('Rent from flat has come in');
      await t.tap(tick);
      await t.pump(const Duration(milliseconds: 60));
      await t.tap(tick, warnIfMissed: false); // a second, impatient tap
      await settle(t);
      expect(
        await read(t, () => balance(db, ids['salary']!)),
        before + 1800000,
      );
      expect(label('₹12,000 still to come this month'), findsOneWidget);
      expect(find.text('Rent from flat added'), findsOneWidget);

      await t.tap(find.text('Undo'));
      await settle(t);
      expect(await read(t, () => balance(db, ids['salary']!)), before);
      expect(label('₹30,000 still to come this month'), findsOneWidget);
    },
  );

  flow(
    'an account expecting nothing says nothing about it',
    (a) => AccountPage(account: a['shares']!),
    (t, db, ids) async => expect(find.textContaining('by '), findsNothing),
  );

  flow(
    'the wallet shows every balance, and a card pulls out to its own page',
    (_) => const AccountsScreen(),
    (t, db, ids) async {
      for (final name in ['Salary account', 'Cash', 'PPF', 'NPS', 'Car loan']) {
        expect(find.text(name), findsWidgets);
      }
      expect(find.text('₹9,16,765'), findsOneWidget);
      for (final group in [
        'Bank accounts',
        'Cash',
        'Cards',
        'Wallets',
        'Investments',
        'Loans',
      ]) {
        expect(find.text(group), findsWidgets);
      }
      // Buttons of a card still in the wallet can't be pressed by accident.
      expect(label('Open Car loan'), findsNothing);
      await tap(t, find.text('Car loan'));
      expect(find.text('54 EMIs left'), findsOneWidget);
      await tap(t, label('Open Car loan'));
      expect(find.byType(LoanScreen), findsOneWidget);
      await tap(t, label('Back'));
      expect(find.byType(LoanScreen), findsNothing);
      expect(find.text('54 EMIs left'), findsOneWidget);
    },
  );

  flow(
    'paying early counts as the next EMI; paying extra does not',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final plans = PlanRepository(db);
      final car = ids['car']!;
      final was = (await read(t, () => plans.forAccount(car)))!;
      await tap(t, label('Pay now'));
      await tap(t, label('Pay EMI'));
      expect(await read(t, () => balance(db, car)), -91676500 + 2022900);
      final after = (await read(t, () => plans.forAccount(car)))!;
      expect(after.nextPaymentDate, onDay(was.nextPaymentDate!, 5, 1));

      await tap(t, label('Pay extra').first);
      for (final d in '50000'.split('')) {
        await t.tap(find.text(d).last);
        await t.pump(const Duration(milliseconds: 60));
      }
      await tap(t, label('Pay extra').last);
      expect(
        await read(t, () => balance(db, car)),
        -91676500 + 2022900 + 5000000,
      );
      expect(
        (await read(t, () => plans.forAccount(car)))!.nextPaymentDate,
        after.nextPaymentDate,
      );
    },
  );

  flow(
    'more can never be paid than is owed',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      await tap(t, label('Pay extra'));
      for (var i = 0; i < 8; i++) {
        await t.tap(find.text('9').last);
        await t.pump(const Duration(milliseconds: 60));
      }
      await t.tap(label('Pay extra').last);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Only ₹9,16,765 is left to pay'), findsOneWidget);
      await settle(t);
      expect(await read(t, () => balance(db, ids['car']!)), -91676500);
    },
  );

  flow(
    'the slider shows what paying extra would save, and changes nothing',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      expect(find.text('0 months'), findsOneWidget);
      final slider = t.getRect(find.byType(UiSlider));
      await t.tapAt(slider.centerRight - const Offset(16, 0));
      await settle(t);
      expect(find.text('₹20,000'), findsOneWidget);
      expect(find.text('0 months'), findsNothing);
      // Reading another month along the graph.
      final chart = t.getRect(find.byType(RoadChart));
      await t.tapAt(chart.centerLeft + const Offset(16, 0));
      await settle(t);
      expect(find.text('₹10,00,000'), findsOneWidget);
      expect(await read(t, () => balance(db, ids['car']!)), -91676500);
    },
  );

  flow(
    'setting up a new loan works out the EMI and starts next month',
    (_) => const AccountsScreen(),
    (t, db, ids) async {
      final id = await read(
        t,
        () => AccountRepository(db).create(
          name: 'Home loan',
          type: AccountType.custom,
          openingBalance: Money.parse('1000000') * -1,
          isLiability: true,
          customTypeName: 'Loan',
        ),
      );
      await settle(t);
      await tap(t, find.text('Home loan'));
      await tap(t, label('Open Home loan'));
      await tap(t, label('Track interest and EMI'));
      for (var i = 0; i < 6; i++) {
        await t.tap(label('Interest a year, lower'));
        await t.pump(const Duration(milliseconds: 60));
      }
      await settle(t);
      expect(find.text('7.9%'), findsOneWidget);
      expect(find.text('₹20,229'), findsOneWidget);
      expect(find.text('₹2,13,705'), findsOneWidget);
      expect(find.text('₹2,55,816'), findsOneWidget);
      await tap(t, find.text('Fixed for the year'));
      final day = now.day == 10 ? 15 : 10;
      await tap(t, label('Day $day'));
      await tap(t, label('Save loan'));
      final plan = (await read(t, () => PlanRepository(db).forAccount(id)))!;
      expect(plan.interestMode, InterestMode.fixedYear);
      expect(plan.paymentMinor, 2022900);
      expect(plan.nextInterestDate, firstOnDay(now, day));
      expect(plan.nextPaymentDate, plan.nextInterestDate);
      expect(plan.autoPay, isTrue);
      expect(plan.payFromAccountId, ids['salary']);
      // The page turned into the loan's own, with nothing added yet.
      expect(find.byType(LoanScreen), findsOneWidget);
      expect(await read(t, () => balance(db, id)), -100000000);
    },
  );

  flow(
    'changing the rate keeps every past entry and the EMI dates',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final plans = PlanRepository(db);
      final was = (await read(t, () => plans.forAccount(ids['car']!)))!;
      await tap(t, label('Loan details'));
      await t.tap(label('Interest a year, higher'));
      await tap(t, label('Save loan'));
      final plan = (await read(t, () => plans.forAccount(ids['car']!)))!;
      expect(plan.bpsOn(now), 800);
      expect(plan.bpsOn(now.subtract(const Duration(days: 60))), 790);
      expect(plan.nextInterestDate, was.nextInterestDate);
      expect(plan.nextPaymentDate, was.nextPaymentDate);
      expect(plan.startBalanceMinor, was.startBalanceMinor);
      expect(plan.paymentMinor, was.paymentMinor);
      expect(await read(t, () => balance(db, ids['car']!)), -91676500);
    },
  );

  flow(
    'updating what an investment is worth moves its balance and its gain',
    (a) => AccountPage(account: a['nps']!),
    (t, db, ids) async {
      expect(find.byType(InvestScreen), findsOneWidget);
      expect(find.text('Up ₹36,500'), findsOneWidget);
      await tap(t, label("Update today's value"));
      for (var i = 0; i < 6; i++) {
        await t.tap(label('Delete'));
        await t.pump(const Duration(milliseconds: 60));
      }
      for (final d in '194200'.split('')) {
        await t.tap(find.text(d).last);
        await t.pump(const Duration(milliseconds: 60));
      }
      await tap(t, label('Update value'));
      expect(await read(t, () => balance(db, ids['nps']!)), 19420000);
      expect(find.text('Up ₹44,200'), findsOneWidget);
      expect(find.text('Value is up to date'), findsOneWidget);
      expect(find.text('₹1,50,000 put in'), findsOneWidget);
      expect(find.text('+₹7,700'), findsOneWidget);
    },
  );

  flow(
    'saying how much was put in splits the rest off as earned',
    (a) => AccountPage(account: a['shares']!),
    (t, db, ids) async {
      expect(find.text('₹80,000 put in'), findsOneWidget);
      await tap(t, label('How it grows'));
      await tap(t, label(RegExp('^You put in')));
      for (var i = 0; i < 5; i++) {
        await t.tap(label('Delete'));
        await t.pump(const Duration(milliseconds: 60));
      }
      for (final d in '60000'.split('')) {
        await t.tap(find.text(d).last);
        await t.pump(const Duration(milliseconds: 60));
      }
      await tap(t, label('Use this'));
      await tap(t, label('Save'));
      expect(find.text('₹60,000 put in'), findsOneWidget);
      expect(find.text('Up ₹35,200'), findsOneWidget);
      expect(await read(t, () => balance(db, ids['shares']!)), 9520000);
    },
  );

  flow(
    'stopping asks first, and leaves everything already added',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final plans = PlanRepository(db);
      await tap(t, label('Loan details'));
      await tap(t, label('Stop tracking interest'));
      await tap(t, label('Keep going'));
      expect(await read(t, () => plans.forAccount(ids['car']!)), isNotNull);
      await tap(t, label('Stop tracking interest'));
      await tap(t, label('Stop'));
      expect(await read(t, () => plans.forAccount(ids['car']!)), isNull);
      expect(await read(t, () => balance(db, ids['car']!)), -91676500);
      expect(find.text('Track interest and EMI'), findsOneWidget);
    },
  );

  flow(
    'earlier months of a loan leave today and the bank account alone',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final car = ids['car']!, salary = ids['salary']!;
      final plans = PlanRepository(db);
      final bank = await read(t, () => balance(db, salary));
      final moves = (await read(t, () => plans.history(car))).moves.length;
      await tap(t, label(RegExp('^Started before')));
      expect(find.byType(PlanPastScreen), findsOneWidget);
      await tap(t, label('First EMI, lower'));
      await tap(t, label('Add these months'));
      expect(find.byType(PlanPastScreen), findsNothing);
      expect(await read(t, () => balance(db, car)), -91676500);
      expect(await read(t, () => balance(db, salary)), bank);
      final after = (await read(t, () => plans.history(car))).moves;
      expect(after.length, greaterThan(moves));
      // It is in now, so the page stops offering it.
      expect(label(RegExp('^Started before')), findsNothing);

      // Opened again it offers the same months, nothing to redo.
      await tap(t, label('Loan details'));
      await tap(t, label(RegExp('^Earlier months')));
      await tap(t, label('Save changes'));
      expect((await read(t, () => plans.history(car))).moves, after);
    },
  );

  flow('one month put right by hand', (a) => AccountPage(account: a['car']!), (
    t,
    db,
    ids,
  ) async {
    await tap(t, label(RegExp('^Started before')));
    final year = DateTime(now.year - 1, now.month).year;
    await tap(t, label(RegExp('^$year')));
    final month = DateFormat('MMMM').format(DateTime(year, 12));
    await tap(t, label(RegExp('^$month')));
    await tap(t, label(RegExp('^EMI paid')));
    for (var i = 0; i < 6; i++) {
      await t.tap(label('Delete'));
      await t.pump(const Duration(milliseconds: 60));
    }
    await tap(t, label('Use this'));
    expect(find.textContaining('changed by you'), findsOneWidget);
    await tap(t, label('Add these months'));
    final had = await read(t, () => PlanRepository(db).readRecord(ids['car']!));
    expect(
      had.expenses.where((e) => monthOf(e.date) == DateTime(year, 12)),
      isEmpty,
    );
    expect(await read(t, () => balance(db, ids['car']!)), -91676500);
  });

  flow(
    'earlier months of a PPF and an NPS keep what they hold today',
    (a) => Builder(
      builder: (context) => Column(
        children: [
          for (final k in ['ppf', 'nps'])
            TextButton(
              onPressed: () => openPlanPast(context, a[k]!),
              child: Text('open $k'),
            ),
        ],
      ),
    ),
    (t, db, ids) async {
      for (final k in ['ppf', 'nps']) {
        final before = await read(t, () => balance(db, ids[k]!));
        await tap(t, find.text('open $k'));
        await tap(t, label(RegExp('^First month you put money in, lower')));
        await tap(t, label('Add these months'));
        expect(await read(t, () => balance(db, ids[k]!)), before, reason: k);
      }
    },
  );

  flow(
    'a new loan goes straight on to its earlier months',
    (a) => AccountPage(account: a['owed']!),
    (t, db, ids) async {
      await tap(t, label('Track interest and EMI'));
      await tap(t, find.byType(UiSwitch).first);
      await tap(t, label('Next, the earlier months'));
      expect(find.byType(PlanPastScreen), findsOneWidget);
      await tap(t, label('Add these months'));
      expect(find.byType(LoanScreen), findsOneWidget);
      expect(await read(t, () => balance(db, ids['owed']!)), -30000000);
    },
  );

  flow(
    'last year of a loan: every EMI and its interest, and no further back',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      await tap(t, label(RegExp('^Started before')));
      await tap(t, label('Add these months'));
      final last = now.year - 1;
      final had = await read(
        t,
        () => PlanRepository(db).readRecord(ids['car']!),
      );
      final emis = [
        for (final e in had.expenses)
          if (e.date.year == last) e.amountMinor,
      ];
      final interest = [
        for (final l in had.interest)
          if (l.date.year == last) -l.amountMinor,
      ];
      expect(emis, isNotEmpty);

      await tap(t, label('See all'));
      expect(find.text('${now.year}'), findsOneWidget);
      await tap(t, label('Year before'));
      expect(find.text('$last'), findsOneWidget);
      String sum(List<int> v) =>
          Money.fromMinor(v.fold(0, (a, b) => a + b)).show();
      expect(find.text('Paid'), findsOneWidget);
      expect(find.text(sum(emis)), findsWidgets);
      expect(find.text(sum(interest)), findsWidgets);
      expect(find.textContaining('December $last'), findsWidgets);
      // Nothing older, so it stays where it is.
      await tap(t, label('Year before'));
      expect(find.text('$last'), findsOneWidget);
      await tap(t, label('Year after'));
      await tap(t, label('Year after'));
      expect(find.text('${now.year}'), findsOneWidget);
    },
  );

  flow(
    'a bank account goes back as far as its oldest entry',
    (a) => AccountDetailScreen(account: a['salary']!),
    (t, db, ids) async {
      final old = DateTime(now.year - 2, now.month, 1, 10);
      await t.runAsync(() async {
        final cat = (await db.select(db.categories).get()).first;
        await ExpenseRepository(db).add(
          amount: Money.parse('777'),
          categoryId: cat.id,
          date: old,
          accountId: ids['salary']!,
        );
      });
      await settle(t);
      await tap(t, find.text('By year'));
      await tap(t, label('Year before'));
      expect(
        find.text('No activity on this account in ${now.year - 1}.'),
        findsOneWidget,
      );
      await tap(t, label('Year before'));
      expect(find.text('₹777'), findsOneWidget, reason: 'the total');
      expect(find.text('−₹777'), findsOneWidget, reason: 'the row');
      await tap(t, find.text('This month'));
      expect(find.text('₹777'), findsNothing);
      expect(label('Year before'), findsNothing);
    },
  );

  Future<void> type(WidgetTester t, String digits) async {
    for (var i = 0; i < 9; i++) {
      await t.tap(label('Delete'));
      await t.pump(const Duration(milliseconds: 60));
    }
    for (final d in digits.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 60));
    }
  }

  /// Picks today's day of the month, from the popup when it isn't in the row.
  Future<void> today(WidgetTester t) async {
    if (label('Day ${now.day}').evaluate().isEmpty) {
      await tap(t, label('More days'));
      await t.ensureVisible(find.text('${now.day}').last);
      await settle(t);
    }
    await tap(t, find.text('${now.day}').last);
  }

  // The 29th to the 31st are only in the list as "the last day".
  final startable = now.day <= 28;

  flow(
    'a loan whose day is today has its interest from the moment it is saved',
    (a) => AccountPage(account: a['owed']!),
    (t, db, ids) async {
      final loan = ids['owed']!, plans = PlanRepository(db);
      await tap(t, label('Track interest and EMI'));
      await today(t);
      expect(find.text('Starting'), findsOneWidget);
      await tap(t, label('Save loan'));
      final interest = monthInterest(30000000, 850);
      final rows = await read(t, () => plans.readRecord(loan));
      expect(rows.interest.single.amountMinor, -interest);
      final plan = (await read(t, () => plans.forAccount(loan)))!;
      expect(plan.nextInterestDate, onDay(now, now.day, 1));
      // The first EMI went with it.
      expect(
        await read(t, () => balance(db, loan)),
        -30000000 - interest + plan.paymentMinor!,
      );
    },
    skip: !startable,
  );

  flow(
    'or starts next month when that is chosen',
    (a) => AccountPage(account: a['owed']!),
    (t, db, ids) async {
      final loan = ids['owed']!, plans = PlanRepository(db);
      await tap(t, label('Track interest and EMI'));
      await today(t);
      await tap(t, label(DateFormat('d MMMM').format(onDay(now, now.day, 1))));
      await tap(t, label('Save loan'));
      expect(await read(t, () => balance(db, loan)), -30000000);

      // The month without any says so, and takes it by hand. The page plays
      // its opening once the form is off it.
      await settle(t);
      expect(find.textContaining('Nothing added for'), findsOneWidget);
      await tap(t, label('Add interest'));
      await type(t, '2125');
      await tap(t, label('Add interest').last);
      expect(await read(t, () => balance(db, loan)), -30000000 - 212500);
      final plan = (await read(t, () => plans.forAccount(loan)))!;
      expect(plan.nextInterestDate, onDay(now, now.day, 1));
    },
    skip: !startable,
  );

  flow(
    'a policy: what is paid, what comes back, then the money itself',
    (a) => AccountPage(account: a['policy']!),
    (t, db, ids) async {
      final policy = ids['policy']!, salary = ids['salary']!;
      final plans = PlanRepository(db);
      await tap(t, label('Choose how it grows'));
      // Its name was enough to know.
      expect(find.text('What you get back'), findsOneWidget);
      expect(find.textContaining('Interest'), findsNothing);
      await tap(t, label(RegExp('^Each payment')));
      await type(t, '12000');
      await tap(t, label('Use this'));
      await tap(t, label(RegExp('^You get back, ')));
      await type(t, '250000');
      await tap(t, label('Use this'));
      expect(find.text('₹70,000 more than the ₹1,80,000 you pay in'), findsOne);
      await tap(t, label('Paid already'));
      await tap(t, label('Save'));

      expect(find.byType(PayoutScreen), findsOneWidget);
      expect(await read(t, () => balance(db, policy)), 1200000);
      final bank = await read(t, () => balance(db, salary));
      expect(find.text('14 payments left'), findsOneWidget);
      await settle(t);

      await tap(t, label('Pay now'));
      await tap(t, label('Record payment'));
      expect(await read(t, () => balance(db, policy)), 2400000);
      expect(await read(t, () => balance(db, salary)), bank - 1200000);
      expect(find.text('13 payments left'), findsOneWidget);

      await tap(t, label('It came back early'));
      await type(t, '30000');
      await tap(t, label('Save'));
      expect(await read(t, () => balance(db, policy)), 0);
      expect(await read(t, () => balance(db, salary)), bank + 1800000);
      expect(find.text('₹6,000 more than you put in'), findsOneWidget);
      expect(label('Pay now'), findsNothing);
      expect(
        (await read(t, () => plans.forAccount(policy)))!.nextPaymentDate,
        isNull,
      );
    },
  );

  flow(
    'one EMI put on the day it was really paid',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final car = ids['car']!;
      await tap(t, label(RegExp('^Started before')));
      final year = DateTime(now.year - 1, now.month).year;
      await tap(t, label(RegExp('^$year')));
      final month = DateTime(year, 12);
      await tap(t, label(RegExp('^${DateFormat('MMMM').format(month)}')));
      await tap(t, label(RegExp('^EMI paid')));
      await tap(t, label(RegExp('^Date, ')));
      await tap(t, find.text('9').last);
      await tap(t, find.text('OK'));
      await tap(t, label('Use this'));
      expect(find.textContaining('paid on 9 December'), findsOneWidget);
      expect(find.textContaining('changed by you'), findsNothing);
      await tap(t, label('Add these months'));
      final had = await read(t, () => PlanRepository(db).readRecord(car));
      final emi = had.expenses.singleWhere((e) => monthOf(e.date) == month);
      expect(dayOf(emi.date), DateTime(year, 12, 9));
      expect(emi.amountMinor, 2022900);
      expect(await read(t, () => balance(db, car)), -91676500);
    },
  );

  flow(
    'interest in What happened can be moved to its real day',
    (a) => AccountPage(account: a['car']!),
    (t, db, ids) async {
      final plans = PlanRepository(db), car = ids['car']!;
      final was = (await read(t, () => plans.readRecord(car))).interest.last;
      await tap(t, find.text('Interest added').first);
      await tap(t, label(RegExp('^Change the amount or date')));
      await tap(t, label(RegExp('^Date, ')));
      await tap(t, find.text('3').last);
      await tap(t, find.text('OK'));
      await tap(t, label('Save'));
      final rows = (await read(t, () => plans.readRecord(car))).interest;
      final row = rows.singleWhere((l) => l.id == was.id);
      expect(row.date, DateTime(was.date.year, was.date.month, 3, 9));
      expect(row.amountMinor, was.amountMinor);
    },
  );

  flow(
    'any account takes a colour of its own, and keeps it',
    (_) => const AccountsScreen(),
    (t, db, ids) async {
      Future<AccountRow> row() => read(
        t,
        () async => (await AccountRepository(db).byId(ids['salary']!))!,
      );
      expect((await row()).colorValue, isNull);
      await tap(t, label('Open Salary account'));
      await tap(t, label('Edit account'));
      await tap(t, label('Pink'));
      await tap(t, label('Save account'));
      final picked = await row();
      expect(picked.colorValue, 0xFFEC4899);
      expect(accountColor(picked), const Color(0xFFEC4899));
      expect(picked.customTypeColorValue, isNull);
    },
  );
}
