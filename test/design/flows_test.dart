import 'package:drift/drift.dart' show OrderingTerm, Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/budgets/budget_setup_screen.dart';
import 'package:spendly/features/categories/category_edit_screen.dart';
import 'package:spendly/features/categories/category_manager_screen.dart';
import 'package:spendly/features/expenses/all_transactions_screen.dart';
import 'package:spendly/features/expenses/expense_repository.dart'
    show monthBounds;
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/expenses/recurring_screen.dart';
import 'package:spendly/features/goals/goals_screen.dart';
import 'package:spendly/features/home/home_screen.dart';
import 'package:spendly/features/ledger/income_screen.dart';
import 'package:spendly/features/ledger/transfer_screen.dart';
import 'package:spendly/features/reports/monthly_report_screen.dart';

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
    'Home has a shortcut to move money between accounts',
    (_, _) => const HomeScreen(),
    (t, db) async {
      final button = find.bySemanticsLabel('Transfer money');
      await t.scrollUntilVisible(button, 120);
      await settle(t);
      await t.tap(button);
      await settle(t);
      expect(find.text('Pick an account'), findsWidgets);
      expect(find.bySemanticsLabel('Swap the two accounts'), findsOneWidget);
    },
  );

  testWidgets('with a single account Home offers no transfer', (t) async {
    await t.runAsync(loadAppFonts);
    final db = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      final all = await db.select(db.accounts).get();
      for (final a in all.skip(1)) {
        await (db.update(db.accounts)..where((r) => r.id.equals(a.id))).write(
          const AccountsCompanion(isArchived: Value(true)),
        );
      }
      return db;
    }))!;
    await t.pumpWidget(appFor(db, const HomeScreen()));
    await settle(t);
    expect(find.text('1 account'), findsOneWidget);
    expect(find.text('Transfer money', skipOffstage: false), findsNothing);
    await finish(t, db);
    debugDisableShadows = true;
  });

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
      expect(find.textContaining("'s budgets?"), findsOneWidget);
      final before = await read(t, () => db.select(db.budgets).get());
      await tapText(t, 'Keep mine');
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

  // Leaving while the save button shows its tick used to close the screen
  // underneath as well.
  flow(
    'leaving a category during the saved tick closes only that screen',
    (db, ids) => opener((c) async {
      final row = await (db.select(
        db.categories,
      )..where((x) => x.id.equals(ids['Fitness']!))).getSingle();
      if (c.mounted) openCategoryEdit(c, existing: row);
    }),
    (t, db) async {
      await tapText(t, 'open');
      await t.tap(find.text('Save category'));
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 60)));
      await t.pump(const Duration(milliseconds: 100));
      await t.tap(find.bySemanticsLabel('Close').last);
      await settle(t);
      expect(find.text('open'), findsOneWidget);
    },
  );

  flow(
    'Back during the saved tick of Add expense closes only that screen',
    (_, _) => opener(openQuickAddScreen),
    (t, db) async {
      final before = (await read(t, () => expenses(db))).length;
      await tapText(t, 'open');
      await keys(t, '5');
      await t.tap(find.text('Save expense'));
      for (var i = 0; i < 6; i++) {
        await t.runAsync(
          () => Future.delayed(const Duration(milliseconds: 15)),
        );
        await t.pump(const Duration(milliseconds: 15));
      }
      await t.binding.handlePopRoute();
      await settle(t);
      expect(find.text('Discard this expense?'), findsNothing);
      expect(find.text('open'), findsOneWidget);
      expect((await read(t, () => expenses(db))).length, before + 1);
    },
  );

  for (final (size, keyboard) in [
    (const Size(390, 844), 336.0),
    (const Size(375, 667), 260.0),
  ]) {
    flow(
      'typing a note on a ${size.width.round()} by ${size.height.round()} '
      'phone keeps Save above the keyboard and offers past notes',
      (_, _) => const QuickAddScreen(),
      (t, db) async {
        t.view.physicalSize = size * 2;
        await settle(t);
        await t.tap(find.byType(TextField));
        t.view.viewInsets = FakeViewPadding(bottom: keyboard * 2);
        addTearDown(t.view.resetViewInsets);
        await settle(t);
        expect(t.takeException(), isNull);
        expect(
          t.getRect(find.text('Save expense')).bottom,
          lessThan(size.height - keyboard),
        );
        await t.enterText(find.byType(TextField), 'Lun');
        await settle(t);
        expect(find.text('Lunch'), findsOneWidget);
        expect(t.getSize(find.text('Lunch')).height, greaterThan(10));
      },
    );
  }

  flow(
    'a search ignores the category filter it hides',
    (_, ids) => AllTransactionsScreen(
      initialRange: monthBounds(now),
      title: 'All transactions',
      showRangeSwitcher: true,
      initialCategoryIds: {ids['Food']!},
    ),
    (t, db) async {
      await tapLabel(t, 'Search transactions');
      await t.enterText(find.byType(TextField), 'Winter');
      await settle(t);
      expect(find.text('Winter jacket'), findsOneWidget);
    },
  );

  testWidgets('the Reports tab moves on when a new month begins', (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(780, 1688);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final db = (await t.runAsync(() => seededDatabase(now)))!;
    final last = DateTime(now.year, now.month - 1);
    final month = ValueNotifier(last);
    await t.pumpWidget(
      appFor(
        db,
        ValueListenableBuilder(
          valueListenable: month,
          builder: (_, m, _) => MonthlyReportScreen(month: m, isTab: true),
        ),
      ),
    );
    await settle(t);
    String name(DateTime m) =>
        DateFormat(m.year == now.year ? 'MMMM' : 'MMMM yyyy').format(m);
    expect(find.text(name(last)), findsOneWidget);
    month.value = now;
    await settle(t);
    expect(find.text(name(now)), findsOneWidget);
    await finish(t, db);
    debugDisableShadows = true;
  });

  testWidgets('a sheet never shows the page under its lower edge', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: uiTheme(Brightness.light),
        home: opener(
          (c) => showUiSheet<void>(
            c,
            title: 'Sheet',
            builder: (_) => const SizedBox(height: 300),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    final height = t.view.physicalSize.height / t.view.devicePixelRatio;
    final filler = find.byKey(uiSheetFillerKey);
    for (var i = 0; i < 40; i++) {
      await t.pump(const Duration(milliseconds: 16));
      if (filler.evaluate().isEmpty) continue;
      expect(t.getRect(filler).bottom, greaterThanOrEqualTo(height));
    }
  });

  flow(
    'an expense can be moved back two years, and an older one still opens',
    (db, ids) => opener((c) async {
      final row =
          await (db.select(db.expenses)
                ..where((e) => e.templateOnly.equals(false))
                ..limit(1))
              .getSingle();
      if (c.mounted) await openQuickAddScreen(c, editing: row);
    }),
    (t, db) async {
      final row = await read(
        t,
        () =>
            (db.select(db.expenses)
                  ..where((e) => e.templateOnly.equals(false))
                  ..limit(1))
                .getSingle(),
      );
      Future<DateTime> stored() async => (await read(
        t,
        () => (db.select(
          db.expenses,
        )..where((e) => e.id.equals(row.id))).getSingle(),
      )).date;
      Future<void> type(DateTime day) async {
        await t.tap(find.bySemanticsLabel(RegExp('^Expense date')));
        await settle(t);
        await t.tap(find.byIcon(Icons.edit_outlined));
        await settle(t);
        await t.enterText(
          find.byType(TextField).last,
          '${day.month}/${day.day}/${day.year}',
        );
        await tapText(t, 'OK');
      }

      final today = DateUtils.dateOnly(DateTime.now());
      final back = DateTime(today.year - 2, today.month, today.day);
      await tapText(t, 'open');
      await type(back);
      expect(find.textContaining('${back.year}'), findsOneWidget);
      await tapLabel(t, 'Save changes');
      expect(DateUtils.dateOnly(await stored()), back);

      // Older than the limit, as an EMI from before the app was used can be.
      final old = DateTime(today.year - 6, 3, 5, 9, 1);
      await t.runAsync(
        () => (db.update(db.expenses)..where((e) => e.id.equals(row.id))).write(
          ExpensesCompanion(date: Value(old)),
        ),
      );
      await tapText(t, 'open');
      await t.tap(find.bySemanticsLabel(RegExp('^Expense date')));
      await settle(t);
      expect(t.takeException(), isNull);
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tapText(t, 'Cancel');
    },
  );
}
