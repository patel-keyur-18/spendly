import 'package:drift/drift.dart' show OrderingTerm;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/accounts/accounts_screen.dart';
import 'package:spendly/features/budgets/budget_setup_screen.dart';
import 'package:spendly/features/categories/category_edit_screen.dart';
import 'package:spendly/features/categories/category_manager_screen.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/expenses/recurring_screen.dart';
import 'package:spendly/features/goals/goals_screen.dart';
import 'package:spendly/features/ledger/income_screen.dart';
import 'package:spendly/features/ledger/transfer_screen.dart';

import 'harness.dart';
import 'seed.dart';

/// The screens' own buttons, driven as a person would, checked against what
/// ends up in the database.
void main() {
  final now = DateTime.now();

  void flow(
    String name,
    Widget Function(AppDatabase db, Map<String, int> ids) screen,
    Future<void> Function(WidgetTester t, AppDatabase db) body,
  ) => testWidgets(name, (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final (db, ids) = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      return (
        db,
        {
          for (final a in await db.select(db.accounts).get()) a.name: a.id,
          for (final c in await db.select(db.categories).get()) c.name: c.id,
        },
      );
    }))!;
    await t.pumpWidget(appFor(db, screen(db, ids)));
    await settle(t);
    await body(t, db);
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });

  Future<T> read<T>(WidgetTester t, Future<T> Function() f) async =>
      (await t.runAsync(f)) as T;

  Future<void> keys(WidgetTester t, String digits) async {
    for (final d in digits.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> tapText(WidgetTester t, String text) async {
    await t.tap(find.text(text).last);
    await settle(t);
  }

  Future<void> tapLabel(WidgetTester t, String label) async {
    await t.tap(find.bySemanticsLabel(label).last);
    await settle(t);
  }

  Widget opener(void Function(BuildContext) open) => Builder(
    builder: (context) => Scaffold(
      body: Center(
        child: TextButton(
          onPressed: () => open(context),
          child: const Text('open'),
        ),
      ),
    ),
  );

  Future<List<ExpenseRow>> expenses(AppDatabase db) => (db.select(
    db.expenses,
  )..where((e) => e.templateOnly.equals(false))).get();

  flow(
    'adding an expense saves the amount, category and default account',
    (_, _) => opener(openQuickAddScreen),
    (t, db) async {
      final before = (await read(t, () => expenses(db))).length;
      await tapText(t, 'open');
      await keys(t, '129');
      await t.tap(find.text('.'));
      await t.pump();
      await keys(t, '50');
      await tapText(t, 'Travel');
      await tapText(t, 'Save expense');
      final after = await read(t, () => expenses(db));
      expect(after.length, before + 1);
      final e = after.reduce((a, b) => a.id > b.id ? a : b);
      expect(e.amountMinor, 12950);
      final category = await read(
        t,
        () => (db.select(
          db.categories,
        )..where((c) => c.id.equals(e.categoryId))).getSingle(),
      );
      expect(category.name, 'Travel');
      final account = await read(
        t,
        () => (db.select(
          db.accounts,
        )..where((a) => a.id.equals(e.accountId!))).getSingle(),
      );
      expect(account.isDefault, isTrue);
    },
  );

  flow(
    'a transfer is only saved after the review',
    (_, ids) => opener(
      (c) =>
          showTransferEditSheet(c, defaultFromAccountId: ids['Salary account']),
    ),
    (t, db) async {
      Future<List<LedgerEntryRow>> transfers() => (db.select(
        db.ledgerEntries,
      )..where((l) => l.kind.equalsValue(LedgerEntryKind.transfer))).get();
      final before = (await read(t, transfers)).length;
      await tapText(t, 'open');
      await tapText(t, 'Pick an account');
      await tapText(t, 'Cash');
      await keys(t, '2000');
      await tapLabel(t, 'Swap the two accounts');
      await tapLabel(t, 'Transfer');
      expect(find.text('Review transfer'), findsOneWidget);
      expect((await read(t, transfers)).length, before);
      await tapLabel(t, 'Confirm transfer');
      final all = await read(t, transfers);
      expect(all.length, before + 1);
      final made = all.reduce((a, b) => a.id > b.id ? a : b);
      expect(made.amountMinor, 200000);
      final names = await read(
        t,
        () async => {
          for (final a in await db.select(db.accounts).get()) a.id: a.name,
        },
      );
      expect(names[made.accountId], 'Cash');
      expect(names[made.counterAccountId], 'Salary account');
    },
  );

  flow(
    'ticking a waiting payment logs it once, however fast it is tapped',
    (_, _) => const RecurringScreen(),
    (t, db) async {
      final before = (await read(t, () => expenses(db))).length;
      final tick = find.bySemanticsLabel(RegExp('^Log Broadband'));
      await t.tap(tick);
      await t.tap(tick, warnIfMissed: false);
      await settle(t);
      final after = await read(t, () => expenses(db));
      expect(after.length, before + 1);
      expect(after.where((e) => e.note == 'Broadband'), hasLength(1));
      expect(tick, findsNothing);
    },
  );

  flow(
    'skipping a waiting payment logs nothing and moves it on',
    (_, _) => const RecurringScreen(),
    (t, db) async {
      final before = (await read(t, () => expenses(db))).length;
      final skip = find.bySemanticsLabel(RegExp('^Skip Gym'));
      await t.tap(skip);
      await settle(t);
      expect((await read(t, () => expenses(db))).length, before);
      expect(skip, findsNothing);
    },
  );

  flow(
    'copying budgets over a month that has some asks first',
    (_, _) => const BudgetSetupScreen(),
    (t, db) async {
      await t.tap(find.bySemanticsLabel(RegExp('^Choose month')));
      await settle(t);
      await t.tap(find.textContaining('Copy from'));
      await settle(t);
      expect(find.text("Overwrite this month's budgets?"), findsOneWidget);
      final before = await read(t, () => db.select(db.budgets).get());
      await tapText(t, 'Cancel');
      expect(await read(t, () => db.select(db.budgets).get()), before);
    },
  );

  flow(
    'dragging a category tile saves the new order',
    (_, _) => const CategoryManagerScreen(),
    (t, db) async {
      Future<List<String>> order() async => [
        for (final c
            in await (db.select(db.categories)
                  ..where((c) => c.isArchived.equals(false))
                  ..orderBy([(c) => OrderingTerm(expression: c.sortOrder)]))
                .get())
          c.name,
      ];
      expect((await read(t, order)).take(3), ['Food', 'Bills', 'Groceries']);
      final g = await t.startGesture(t.getCenter(find.text('Food')));
      await t.pump(const Duration(milliseconds: 400));
      await g.moveBy(const Offset(190, 0));
      await t.pump(const Duration(milliseconds: 100));
      await g.moveBy(const Offset(-190, 160));
      await t.pump(const Duration(milliseconds: 100));
      await g.up();
      await settle(t);
      expect((await read(t, order)).take(3), ['Bills', 'Groceries', 'Food']);
    },
  );

  flow(
    'turning off "Show in quick add" archives the category',
    (db, ids) => opener((c) async {
      final row = await (db.select(
        db.categories,
      )..where((x) => x.id.equals(ids['Fitness']!))).getSingle();
      if (c.mounted) openCategoryEdit(c, existing: row);
    }),
    (t, db) async {
      await tapText(t, 'open');
      await t.tap(find.byType(UiSwitch));
      await settle(t);
      await tapText(t, 'Save category');
      final row = await read(
        t,
        () => (db.select(
          db.categories,
        )..where((c) => c.name.equals('Fitness'))).getSingle(),
      );
      expect(row.isArchived, isTrue);
    },
  );

  flow('adding to a savings goal', (_, _) => const GoalsScreen(), (
    t,
    db,
  ) async {
    await tapLabel(t, 'Add money to New laptop');
    await keys(t, '500');
    await tapText(t, 'Add money');
    final goal = await read(
      t,
      () => (db.select(
        db.savingsGoals,
      )..where((g) => g.name.equals('New laptop'))).getSingle(),
    );
    expect(goal.savedMinor, 4200000 + 50000);
  });

  flow(
    'income from an account goes into that account',
    (_, ids) =>
        opener((c) => showIncomeEditSheet(c, defaultAccountId: ids['Cash'])),
    (t, db) async {
      await tapText(t, 'open');
      await keys(t, '750');
      await tapLabel(t, 'Review income');
      await tapLabel(t, 'Confirm income');
      final all = await read(t, () => db.select(db.ledgerEntries).get());
      final made = all.reduce((a, b) => a.id > b.id ? a : b);
      expect(made.amountMinor, 75000);
      expect(made.kind, LedgerEntryKind.income);
      final cash = await read(
        t,
        () => (db.select(
          db.accounts,
        )..where((a) => a.name.equals('Cash'))).getSingle(),
      );
      expect(made.accountId, cash.id);
    },
  );

  flow(
    'the card stack goes forward and back, and opens the top account',
    (_, _) => const AccountsScreen(),
    (t, db) async {
      expect(find.text('1 of 4'), findsOneWidget);
      await tapLabel(t, 'Next account');
      expect(find.text('2 of 4'), findsOneWidget);
      await t.drag(find.text('Balance').first, const Offset(-200, 0));
      await settle(t);
      expect(find.text('3 of 4'), findsOneWidget);
      await tapLabel(t, 'Previous account');
      await tapLabel(t, 'Previous account');
      expect(find.text('1 of 4'), findsOneWidget);
    },
  );
}
