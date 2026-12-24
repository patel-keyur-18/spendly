import 'package:drift/drift.dart' show Value;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_detail_screen.dart';
import 'package:spendly/features/accounts/account_page.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/accounts/accounts_screen.dart';
import 'package:spendly/features/plans/invest_setup_screen.dart';
import 'package:spendly/features/plans/loan_setup_screen.dart';
import 'package:spendly/features/plans/plan_past_screen.dart';
import 'package:spendly/features/plans/plan_repository.dart';
import 'package:spendly/features/backup/backup_restore_screen.dart';
import 'package:spendly/features/backup/restore_screen.dart';
import 'package:spendly/features/budgets/budget_setup_screen.dart';
import 'package:spendly/features/categories/archived_categories_screen.dart';
import 'package:spendly/features/categories/category_edit_screen.dart';
import 'package:spendly/features/expenses/all_transactions_screen.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/expenses/recurring_screen.dart';
import 'package:spendly/features/goals/goal_done.dart';
import 'package:spendly/features/goals/goal_edit_screen.dart';
import 'package:spendly/features/goals/goal_repository.dart';
import 'package:spendly/features/goals/goals_screen.dart';
import 'package:spendly/features/home/app_shell.dart';
import 'package:spendly/features/insights/insights_screen.dart';
import 'package:spendly/features/ledger/income_screen.dart';
import 'package:spendly/features/ledger/transfer_screen.dart';
import 'package:spendly/features/onboarding/welcome_screen.dart';
import 'package:spendly/features/profile/avatar_picker_screen.dart';
import 'package:spendly/features/profile/edit_profile_screen.dart';
import 'package:spendly/features/recap/monthly_recap_screen.dart';
import 'package:spendly/features/reports/custom_report_screen.dart';
import 'package:spendly/features/security/app_lock_provider.dart';
import 'package:spendly/features/security/lock_screen.dart';
import 'package:spendly/features/tags/event_edit_screen.dart';
import 'package:spendly/features/tags/events_screen.dart';
import 'package:spendly/features/tags/tag_repository.dart';
import 'harness.dart';
import 'seed.dart';

class NeverUnlocks extends AppLockService {
  @override
  Future<bool> authenticate() async => false;
  @override
  Future<bool> isSupported() async => true;
}

Widget opens(Future<Object?> Function(BuildContext) f) => _Opens(f);

class _Opens extends StatefulWidget {
  const _Opens(this.f);
  final Future<Object?> Function(BuildContext) f;
  @override
  State<_Opens> createState() => _OpensState();
}

class _OpensState extends State<_Opens> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.f(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold();
}

/// Every phone screen, opened on a full month of sample data. A layout that
/// overflows, or anything thrown while drawing, fails the test.
///
/// Each runs twice: at an ordinary size in light mode, and on a small phone
/// in dark mode with text at 150%, where things run out of room first.
///
/// To look at them, set SHOTS to a folder and a picture of each is saved
/// there: `SHOTS=/tmp/shots flutter test test/design/all_screens_test.dart`
/// (add ONLY=home,add for just some).
void main() {
  final now = DateTime.now();
  final only = Platform.environment['ONLY']?.split(',');
  final shots = Platform.environment['SHOTS'];

  void shot(
    String name,
    Future<Widget> Function(AppDatabase) screen, {
    double h = 844,
    Future<void> Function(WidgetTester)? act,
  }) {
    if (only != null && !only.contains(name)) return;
    for (final small in [false, true]) {
      final variant = small ? 'small-dark' : 'light';
      testWidgets('$name, $variant', (t) async {
        await t.runAsync(loadAppFonts);
        final height = !small
            ? h
            : h > 844
            ? h
            : 640.0;
        t.view.physicalSize = Size((small ? 340 : 390) * 2, height * 2);
        t.view.devicePixelRatio = 2;
        addTearDown(t.view.reset);
        addTearDown(() => debugDisableShadows = true);
        final db = (await t.runAsync(() => seededDatabase(now)))!;
        await t.pumpWidget(
          appFor(
            db,
            (await t.runAsync(() => screen(db)))!,
            dark: small,
            textScale: small ? 1.5 : 1,
            overrides: [
              appLockServiceProvider.overrideWithValue(NeverUnlocks()),
            ],
          ),
        );
        await settle(t);
        if (act != null) {
          await act(t);
          await settle(t);
        }
        if (shots != null) {
          await t.runAsync(() async {
            for (final e in find.byType(Image).evaluate()) {
              await precacheImage((e.widget as Image).image, e);
            }
          });
          await t.pump(const Duration(milliseconds: 100));
          await shoot(t, '$shots/$variant/$name.png');
        }
        expect(t.takeException(), isNull);
        await finish(t, db);
        debugDisableShadows = true;
      });
    }
  }

  /// Taps what may be below the fold on the small phone.
  Future<void> tap(WidgetTester t, Finder f) async {
    // Long lists only build what is near the screen.
    if (f.evaluate().isEmpty) {
      await t.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await t.ensureVisible(f);
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(f, warnIfMissed: false);
  }

  Future<Widget> s(Widget w) async => w;

  /// A page that needs one of the second round's accounts.
  Future<Widget> Function(AppDatabase) planned(
    String account,
    Widget Function(AccountRow, AccountPlanRow?) page,
  ) => (db) async {
    final ids = await seedPlans(db, now);
    final row = (await AccountRepository(db).byId(ids[account]!))!;
    return page(row, await PlanRepository(db).forAccount(row.id));
  };

  /// An LIC policy in its seventh year, or one that has paid out.
  Future<Widget> Function(AppDatabase) policy(
    Widget Function(AccountRow, AccountPlanRow) page, {
    bool done = false,
  }) => (db) async {
    final ids = await seedPlans(db, now);
    final id = await AccountRepository(db).create(
      name: 'LIC Jeevan Anand',
      type: AccountType.custom,
      openingBalance: Money.parse('0'),
      isInvestment: true,
      customTypeName: 'Investment',
      customTypeIcon: '📈',
      colorValue: 0xFF14B8A6,
    );
    final plans = PlanRepository(db);
    final start = DateTime(now.year - 6, 6, 5);
    await plans.save(
      AccountPlansCompanion.insert(
        accountId: id,
        kind: PlanKind.payout,
        startDate: start,
        paymentMinor: const Value(1200000),
        paymentEveryMonths: const Value(12),
        paymentUntil: Value(DateTime(start.year + 14, 6, 5)),
        nextPaymentDate: Value(start),
        payFromAccountId: Value(ids['salary']),
        autoPay: const Value(true),
        maturesOn: Value(DateTime(start.year + 15, 6, 5)),
        maturesMinor: const Value(25000000),
      ),
    );
    await plans.catchUp(now);
    if (done) {
      await plans.payOut(id, Money.parse('95000'), now, to: ids['salary']!);
    }
    final row = (await AccountRepository(db).byId(id))!;
    return page(row, (await plans.forAccount(id))!);
  };
  Future<void> Function(WidgetTester) tab(String l) =>
      (t) => tap(t, find.bySemanticsLabel(l).last);
  shot('goals-now', (db) async {
    final ids = await seedPlans(db, now);
    await seedGoals(db, now, nps: ids['nps']);
    return const GoalsScreen();
  });
  shot('goal-use', (db) async {
    final ids = await seedPlans(db, now);
    await seedGoals(db, now, nps: ids['nps']);
    return const GoalsScreen();
  }, act: (t) => tap(t, find.bySemanticsLabel(RegExp('^Use the money'))));
  shot('goal-new', (db) async {
    final ids = await seedPlans(db, now);
    final id = await seedGoals(db, now, nps: ids['nps']);
    return GoalEditScreen(existing: await GoalRepository(db).byId(id));
  });
  shot('goal-done', (db) async {
    final ids = await seedPlans(db, now);
    final id = await seedGoals(db, now, nps: ids['nps']);
    final goals = GoalRepository(db);
    await goals.achieve(id, GoalOutcome.moved, now, to: ids['nps']);
    return GoalDoneScreen(goal: (await goals.byId(id))!);
  });
  shot('goals-achieved', (db) async {
    final ids = await seedPlans(db, now);
    final id = await seedGoals(db, now, nps: ids['nps']);
    await GoalRepository(
      db,
    ).achieve(id, GoalOutcome.moved, now, to: ids['nps']);
    return const GoalsScreen();
  });
  shot('events', (db) async {
    await seedEvents(db, now);
    return const TagReportScreen();
  }, h: 1040);
  shot('event', (db) async {
    final id = await seedEvents(db, now);
    return TagDetailScreen(tag: (await TagRepository(db).byId(id))!);
  }, h: 1200);
  shot('event-new', (_) => s(const EventEditScreen()), h: 940);
  shot(
    'event-icons',
    (_) => s(const EventEditScreen()),
    act: (t) => tap(t, find.bySemanticsLabel('More icons')),
  );
  shot('wallet', planned('car', (_, _) => const AccountsScreen()), h: 1100);
  shot('wallet-many', (db) async {
    await seedPlans(db, now);
    final accounts = AccountRepository(db);
    for (final (i, n) in [
      'HDFC Regalia',
      'Amex',
      'ICICI Coral',
      'Axis Ace',
      'SBI Card',
    ].indexed) {
      await accounts.create(
        name: n,
        type: AccountType.card,
        openingBalance: Money.fromMinor(-150000 * (i + 1)),
        isLiability: true,
      );
    }
    for (final n in ['HDFC savings', 'Joint account']) {
      await accounts.create(name: n, type: AccountType.bank);
    }
    return const AccountsScreen();
  }, h: 1500);
  for (final k in ['car', 'ppf', 'nps']) {
    shot(
      'past-$k',
      planned(k, (a, _) => PlanPastScreen(account: a)),
      h: 1300,
      act: (t) => tap(t, find.bySemanticsLabel(RegExp('^${now.year}')).first),
    );
  }
  shot(
    'past-invite',
    planned('car', (a, _) => AccountPage(account: a)),
    h: 1300,
  );
  shot(
    'past-month',
    planned('car', (a, _) => PlanPastScreen(account: a)),
    act: (t) => tap(t, find.bySemanticsLabel(RegExp('^First EMI, [A-Z]'))),
  );
  shot(
    'coming-in',
    planned('salary', (a, _) => AccountPage(account: a)),
    act: (t) => tap(t, find.bySemanticsLabel(RegExp('still to come'))),
  );
  shot('loan', planned('car', (a, _) => AccountPage(account: a)), h: 1200);
  shot(
    'loan-setup',
    planned('car', (a, p) => LoanSetupScreen(account: a, plan: p)),
    h: 1040,
  );
  shot('policy', policy((a, _) => AccountPage(account: a)), h: 1200);
  shot(
    'policy-done',
    policy((a, _) => AccountPage(account: a), done: true),
    h: 1100,
  );
  shot(
    'policy-setup',
    policy((a, p) => InvestSetupScreen(account: a, plan: p)),
    h: 1500,
  );
  shot(
    'policy-new',
    planned('shares', (a, _) => InvestSetupScreen(account: a)),
    h: 1500,
    act: (t) => tap(t, find.text('Fixed amount back')),
  );
  shot(
    'policy-receive',
    policy((a, _) => AccountPage(account: a)),
    act: (t) => tap(t, find.bySemanticsLabel('It came back early')),
  );
  shot('policy-past', policy((a, _) => PlanPastScreen(account: a)), h: 1200);
  shot('policy-wallet', policy((_, _) => const AccountsScreen()), h: 1200);
  shot(
    'loan-today',
    planned('car', (a, _) => LoanSetupScreen(account: a)),
    h: 1200,
    act: (t) async {
      await tap(t, find.bySemanticsLabel('More days'));
      await settle(t);
      final day = find.text('${now.day.clamp(1, 28)}').last;
      await t.ensureVisible(day);
      await settle(t);
      await tap(t, day);
    },
  );
  shot(
    'loan-interest',
    planned('car', (a, _) => AccountPage(account: a)),
    h: 1200,
    act: (t) => tap(t, find.bySemanticsLabel('Add interest')),
  );
  shot(
    'account-colour',
    planned('salary', (a, _) => AccountPage(account: a)),
    h: 1000,
    act: (t) => tap(t, find.bySemanticsLabel('Edit account')),
  );
  shot('ppf', planned('ppf', (a, _) => AccountPage(account: a)), h: 1200);
  shot('nps', planned('nps', (a, _) => AccountPage(account: a)), h: 1200);
  shot(
    'ppf-setup',
    planned('ppf', (a, p) => InvestSetupScreen(account: a, plan: p)),
    h: 1040,
  );
  shot(
    'nps-setup',
    planned('nps', (a, p) => InvestSetupScreen(account: a, plan: p)),
  );
  shot(
    'loan-day',
    planned('car', (a, _) => LoanSetupScreen(account: a)),
    act: (t) => tap(t, find.bySemanticsLabel('More days')),
  );
  shot(
    'loan-pay',
    planned('car', (a, _) => AccountPage(account: a)),
    act: (t) => tap(t, find.bySemanticsLabel('Pay now')),
  );
  shot(
    'home',
    (_) => s(const AppShell()),
    act: (t) => tap(t, find.bySemanticsLabel('Show balance')),
  );
  shot('home-full', (_) => s(const AppShell()), h: 1500);
  shot(
    'add',
    (_) => s(const QuickAddScreen()),
    act: (t) async {
      for (final k in ['4', '5', '0']) {
        await tap(t, find.text(k));
        await t.pump();
      }
    },
  );
  shot(
    'addmore',
    (_) => s(const QuickAddScreen()),
    act: (t) => tap(t, find.text('More')),
  );
  shot(
    'transactions',
    (_) => s(
      AllTransactionsScreen(
        initialRange: monthBounds(now),
        title: 'All transactions',
        showRangeSwitcher: true,
      ),
    ),
  );
  shot(
    'period',
    (_) => s(
      AllTransactionsScreen(
        initialRange: monthBounds(now),
        title: 'All transactions',
        showRangeSwitcher: true,
      ),
    ),
    act: tab('Choose period'),
  );
  shot('reports', (_) => s(const AppShell()), act: tab('Reports'));
  shot(
    'figures',
    (_) => s(const AppShell()),
    act: (t) async {
      await tab('Reports')(t);
      await settle(t);
      await tap(t, find.text('a day'));
    },
  );
  shot(
    'reports-full',
    (_) => s(const AppShell()),
    act: tab('Reports'),
    h: 1900,
  );
  shot('custom', (_) => s(const CustomReportScreen()));
  shot('insights', (_) => s(const InsightsScreen()));
  shot(
    'recap',
    (_) => s(MonthlyRecapScreen(month: DateTime(now.year, now.month - 1))),
  );
  shot(
    'recap2',
    (_) => s(MonthlyRecapScreen(month: DateTime(now.year, now.month - 1))),
    act: (t) => tap(t, find.text('Next')),
  );
  shot(
    'recap3',
    (_) => s(MonthlyRecapScreen(month: DateTime(now.year, now.month - 1))),
    act: (t) async {
      await tap(t, find.text('Next'));
      await settle(t);
      await tap(t, find.text('Next'));
    },
  );
  shot('categories', (_) => s(const AppShell()), act: tab('Categories'));
  shot(
    'editcategory',
    (db) async => CategoryEditScreen(
      existing: await (db.select(
        db.categories,
      )..where((c) => c.name.equals('Fitness'))).getSingle(),
    ),
  );
  shot(
    'moreicons',
    (db) async => CategoryEditScreen(
      existing: await (db.select(
        db.categories,
      )..where((c) => c.name.equals('Fitness'))).getSingle(),
    ),
    act: tab('More icons'),
  );
  shot(
    'morecolours',
    (db) async => CategoryEditScreen(
      existing: await (db.select(
        db.categories,
      )..where((c) => c.name.equals('Fitness'))).getSingle(),
    ),
    act: tab('More colours'),
  );
  shot('newcategory', (_) => s(const CategoryEditScreen()));
  shot('archived', (_) => s(const ArchivedCategoriesScreen()));
  shot('budgets', (_) => s(const BudgetSetupScreen()));
  shot('budgets-full', (_) => s(const BudgetSetupScreen()), h: 1300);
  shot(
    'budgets-next',
    (_) =>
        s(BudgetSetupScreen(initialMonth: DateTime(now.year, now.month + 1))),
    h: 1300,
  );
  shot(
    'budget-sheet',
    (_) => s(const BudgetSetupScreen()),
    act: (t) => tap(t, find.text('Food')),
  );
  shot('accounts', (_) => s(const AccountsScreen()));
  shot(
    'accountedit',
    (_) => s(opens((c) => showAccountEditSheet(c))),
    act: (t) => tap(t, find.text('Custom')),
  );
  shot(
    'account',
    (db) async => AccountDetailScreen(
      account: await (db.select(
        db.accounts,
      )..where((c) => c.name.equals('Salary account'))).getSingle(),
    ),
  );
  shot('account-year', (db) async {
    return AccountDetailScreen(
      account: await (db.select(
        db.accounts,
      )..where((c) => c.name.equals('Salary account'))).getSingle(),
      byYear: true,
    );
  });
  for (final k in ['car', 'nps']) {
    shot(
      'year-$k',
      planned(k, (a, _) => AccountDetailScreen(account: a, byYear: true)),
    );
  }
  shot('income', (_) => s(const IncomeScreen()));
  shot(
    'incomeyear',
    (_) => s(const IncomeScreen()),
    act: (t) => tap(t, find.text('Full year')),
    h: 1300,
  );
  shot('incomeadd', (_) => s(opens((c) => showIncomeEditSheet(c))));
  shot(
    'transfer',
    (db) async {
      final a = await db.select(db.accounts).get();
      return opens(
        (c) => showTransferEditSheet(
          c,
          defaultFromAccountId: a
              .firstWhere((x) => x.name == 'Salary account')
              .id,
        ),
      );
    },
    act: (t) async {
      await tap(t, find.text('Pick an account'));
      await settle(t);
      await tap(t, find.text('See all accounts'));
      await settle(t);
      await tap(t, find.text('Meal wallet').last);
      await settle(t);
      for (final k in ['2', '0', '0', '0']) {
        await tap(t, find.text(k).last);
        await t.pump();
      }
    },
  );
  shot('recurring', (_) => s(const RecurringScreen()));
  shot('goals', (_) => s(const GoalsScreen()));
  shot(
    'goal',
    (db) async =>
        GoalDetailScreen(goal: (await db.select(db.savingsGoals).get()).first),
  );
  shot('goaledit', (_) => s(opens((c) => showGoalEditSheet(c))));
  shot('trips', (_) => s(const TagReportScreen()));
  shot(
    'trip',
    (db) async => TagDetailScreen(
      tag: await (db.select(
        db.tags,
      )..where((c) => c.name.equals('Bangkok'))).getSingle(),
    ),
  );
  shot(
    'trip-full',
    (db) async => TagDetailScreen(
      tag: await (db.select(
        db.tags,
      )..where((c) => c.name.equals('Bangkok'))).getSingle(),
    ),
    h: 1400,
  );
  shot(
    'tripedit',
    (_) => s(const TagReportScreen()),
    act: (t) async {
      await tap(t, find.text('Bangkok'));
      await settle(t);
      await tap(t, find.bySemanticsLabel('Edit event'));
    },
  );
  shot('profile', (_) => s(const AppShell()), act: tab('Profile'));
  shot(
    'profile-full',
    (_) => s(const AppShell()),
    act: tab('Profile'),
    h: 1100,
  );
  shot('editprofile', (_) => s(const EditProfileScreen()));
  shot('photo', (_) => s(const AvatarPickerScreen()));
  shot('backup', (_) => s(const BackupRestoreScreen()));
  shot('restore', (_) => s(const RestoreScreen()));
  shot('welcome', (_) => s(const WelcomeScreen()));
  shot('lock', (_) => s(const AppLockScreen()));
}
