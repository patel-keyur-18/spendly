import 'package:flutter/cupertino.dart' show CupertinoPageTransition;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/accounts/account_detail_screen.dart';
import 'package:spendly/features/accounts/account_page.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/accounts/accounts_screen.dart';
import 'package:spendly/features/backup/backup_restore_screen.dart';
import 'package:spendly/features/budgets/budget_setup_screen.dart';
import 'package:spendly/features/categories/category_edit_screen.dart';
import 'package:spendly/features/expenses/all_transactions_screen.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/expenses/recurring_screen.dart';
import 'package:spendly/features/goals/goal_done.dart';
import 'package:spendly/features/goals/goals_screen.dart';
import 'package:spendly/features/home/app_shell.dart';
import 'package:spendly/features/insights/insights_screen.dart';
import 'package:spendly/features/ledger/income_screen.dart';
import 'package:spendly/features/ledger/transfer_screen.dart';
import 'package:spendly/features/plans/plan_past_screen.dart';
import 'package:spendly/features/plans/plan_setup.dart';
import 'package:spendly/features/profile/avatar_picker_screen.dart';
import 'package:spendly/features/profile/edit_profile_screen.dart';
import 'package:spendly/features/recap/monthly_recap_screen.dart';
import 'package:spendly/features/reports/custom_report_screen.dart';
import 'package:spendly/features/tags/archived_events_screen.dart';
import 'package:spendly/features/tags/currency_picker_screen.dart';
import 'package:spendly/features/tags/event_edit_screen.dart';
import 'package:spendly/features/tags/events_screen.dart';

import 'harness.dart';
import 'seed.dart';

/// Swiping in from the left edge goes back on an iPhone, from every page.
void main() {
  Future<void> on(
    WidgetTester t,
    Widget Function(Map<String, AccountRow> accounts, AppDatabase db) home,
    Future<void> Function() body,
  ) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final now = DateTime.now();
    final (db, rows) = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      final ids = await seedPlans(db, now);
      await seedEvents(db, now);
      await seedGoals(db, now, nps: ids['nps']);
      final repo = AccountRepository(db);
      return (
        db,
        {for (final e in ids.entries) e.key: (await repo.byId(e.value))!},
      );
    }))!;
    await t.pumpWidget(appFor(db, home(rows, db)));
    await settle(t);
    await body();
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
    // Must be put back before the test ends, not in a tear down.
    debugDefaultTargetPlatformOverride = null;
  }

  void iphone(
    String name,
    Widget Function(Map<String, AccountRow> accounts, AppDatabase db) home,
    Future<void> Function(WidgetTester t) body,
  ) => testWidgets(name, (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await on(t, home, () => body(t));
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  /// A slow, real drag from the edge, a finger's worth at a time.
  Future<void> swipe(WidgetTester t, {double to = 320, double from = 6}) async {
    final g = await t.startGesture(Offset(from, 500));
    for (var x = from; x < to; x += 20) {
      await g.moveBy(const Offset(20, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await settle(t);
  }

  Widget opener(Map<String, void Function(BuildContext)> open) => Scaffold(
    body: Builder(
      builder: (context) => Wrap(
        children: [
          for (final e in open.entries)
            TextButton(
              onPressed: () => e.value(context),
              child: Text('open ${e.key}'),
            ),
        ],
      ),
    ),
  );

  void Function(BuildContext) page(Widget w) =>
      (c) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => w));

  iphone(
    'every page goes back',
    (a, db) {
      return opener({
        'account': page(AccountPage(account: a['salary']!)),
        'years': page(AccountDetailScreen(account: a['car']!, byYear: true)),
        'loan': page(AccountPage(account: a['car']!)),
        'ppf': page(AccountPage(account: a['ppf']!)),
        'nps': page(AccountPage(account: a['nps']!)),
        'past': (c) => openPlanPast(c, a['car']!),
        'loan setup': (c) => openPlanSetup(c, a['car']!),
        'invest setup': (c) => openPlanSetup(c, a['ppf']!),
        'budgets': page(const BudgetSetupScreen()),
        'transactions': page(
          AllTransactionsScreen(
            initialRange: monthBounds(DateTime.now()),
            title: 'All transactions',
          ),
        ),
        'recurring': page(const RecurringScreen()),
        'goals': page(const GoalsScreen()),
        'goal': showGoalEditSheet,
        'insights': page(const InsightsScreen()),
        'income': page(const IncomeScreen()),
        'events': page(const TagReportScreen()),
        'custom report': page(const CustomReportScreen()),
        // Forms with nothing typed in them yet.
        'add expense': openQuickAddScreen,
        'add income': (c) => showIncomeEditSheet(c),
        'transfer': (c) => showTransferEditSheet(c),
        'category': (c) => openCategoryEdit(c),
        'category tile': (c) => openCategoryEdit(c, card: c),
        'recap': page(
          MonthlyRecapScreen(
            month: DateTime(DateTime.now().year, DateTime.now().month - 1),
          ),
        ),
        'currency': (c) => showCurrencyPickerScreen(c),
        'backup': page(const BackupRestoreScreen()),
        'profile': page(const EditProfileScreen()),
        'photo': page(const AvatarPickerScreen()),
        'event form': (c) => showTagEditSheet(c),
        'archived': page(const ArchivedEventsScreen()),
        'goal reached': (c) async {
          final goal = (await db.select(db.savingsGoals).get()).last;
          if (c.mounted) openGoalDone(c, goal);
        },
      });
    },
    (t) async {
      final names = [
        for (final w in t.widgetList<Text>(find.textContaining('open ')))
          w.data!,
      ];
      final stuck = <String>[];
      for (final name in names) {
        await t.tap(find.text(name));
        await settle(t);
        expect(find.text(name).hitTestable(), findsNothing, reason: name);
        await swipe(t);
        if (find.text(name).hitTestable().evaluate().isEmpty) {
          stuck.add(name);
          t.state<NavigatorState>(find.byType(Navigator).first).pop();
          await settle(t);
        }
      }
      expect(stuck, isEmpty);
    },
  );

  iphone(
    'a card that grew into its page goes back, or stays when let go early',
    (_, _) => const AccountsScreen(),
    (t) async {
      await t.tap(find.bySemanticsLabel('Open Salary account'));
      await settle(t);
      expect(find.byType(AccountPage), findsOneWidget);
      // Follows the finger, on the system's own slide.
      final g = await t.startGesture(const Offset(6, 500));
      for (var i = 0; i < 5; i++) {
        await g.moveBy(const Offset(20, 0));
        await t.pump(const Duration(milliseconds: 16));
      }
      final slid = t.getTopLeft(find.byType(AccountPage)).dx;
      expect(slid, inInclusiveRange(60, 100));
      expect(find.byType(CupertinoPageTransition), findsWidgets);
      await g.moveBy(const Offset(-40, 0));
      await t.pump(const Duration(milliseconds: 200));
      await g.up();
      await settle(t);
      expect(find.byType(AccountPage), findsOneWidget);
      expect(t.getTopLeft(find.byType(AccountPage)).dx, 0);
      // And can be tried again.
      await swipe(t);
      expect(find.byType(AccountPage), findsNothing);
    },
  );

  iphone('an event too', (_, _) => const TagReportScreen(), (t) async {
    await t.tap(find.text('Goa'));
    await settle(t);
    expect(find.byType(TagDetailScreen), findsOneWidget);
    await swipe(t);
    expect(find.byType(TagDetailScreen), findsNothing);
  });

  iphone(
    'adding from the bottom bar: swiped away, and Home goes on',
    (_, _) => const AppShell(),
    (t) async {
      await t.tap(find.bySemanticsLabel('Add expense').last);
      await settle(t);
      expect(find.byType(QuickAddScreen), findsOneWidget);
      await swipe(t);
      expect(find.byType(QuickAddScreen), findsNothing);
      expect(find.bySemanticsLabel(RegExp('^Today, ')), findsOneWidget);
    },
  );

  iphone(
    'a form with something in it asks, as the cross does',
    (_, _) => const AppShell(),
    (t) async {
      await t.tap(find.bySemanticsLabel('Add expense').last);
      await settle(t);
      await t.tap(find.text('5').last);
      await settle(t);
      await swipe(t);
      expect(find.byType(QuickAddScreen), findsOneWidget);
      expect(find.byType(UiDialogCard), findsOneWidget);
    },
  );

  iphone(
    'a swipe on the review step goes back to the form first',
    (_, _) => opener({'transfer': (c) => showTransferEditSheet(c)}),
    (t) async {
      await t.tap(find.text('open transfer'));
      await settle(t);
      for (final name in ['Cash', 'Meal wallet']) {
        final empty = find.text('Pick an account');
        if (empty.evaluate().isEmpty) break;
        await t.tap(empty.last);
        await settle(t);
        await t.tap(find.text(name).last);
        await settle(t);
      }
      await t.tap(find.text('5').last);
      await settle(t);
      await t.tap(find.bySemanticsLabel('Transfer').last);
      await settle(t);
      expect(find.text('Review transfer'), findsOneWidget);
      await swipe(t);
      expect(find.text('Review transfer'), findsNothing);
      expect(find.text('Transfer money'), findsOneWidget);
    },
  );
}
