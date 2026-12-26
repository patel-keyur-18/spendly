import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/goals/goal_done.dart';
import 'package:spendly/features/goals/goal_edit_screen.dart';
import 'package:spendly/features/goals/goals_screen.dart';

import 'harness.dart';
import 'seed.dart';

void main() {
  final now = DateTime.now();

  void flow(
    String name,
    Widget screen,
    Future<void> Function(WidgetTester t, AppDatabase db, int nps) body,
  ) => testWidgets(name, (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(780, 2600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final (db, id) = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      final ids = await seedPlans(db, now);
      return (db, await seedGoals(db, now, nps: ids['nps']));
    }))!;
    await t.pumpWidget(appFor(db, screen));
    await settle(t);
    await body(t, db, id);
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await settle(t);
  }

  Finder label(Pattern p) => find.bySemanticsLabel(p);
  Future<List<SavingsGoalRow>> goals(WidgetTester t, AppDatabase db) async =>
      (await t.runAsync(() => db.select(db.savingsGoals).get()))!;
  Future<int> transfers(WidgetTester t, AppDatabase db) async =>
      (await t.runAsync(
        () async => (await db.select(db.ledgerEntries).get())
            .where((l) => l.kind == LedgerEntryKind.transfer)
            .length,
      ))!;

  flow(
    'moving the money finishes the goal and carries it on',
    const GoalsScreen(),
    (t, db, id) async {
      final before = await transfers(t, db);
      await tap(t, label(RegExp('^Use the money')));
      await tap(t, label('Finish this goal'));
      expect(find.byType(GoalDoneScreen), findsOneWidget);
      expect(find.text('NPS for this year achieved'), findsOneWidget);
      expect(await transfers(t, db), before + 1);
      await tap(t, label('Carry on next year').last);
      expect(find.byType(GoalDoneScreen), findsNothing);
      expect(find.text('Coming up'), findsOneWidget);
      final next = (await goals(t, db)).last;
      expect(next.carriedFromId, id);
      // The tile no longer says it is waiting for anything.
      expect(find.text('Reached. Ready to use'), findsNothing);
      expect(label(RegExp('^Carry on')), findsNothing);
    },
  );

  flow('leaving it finished changes nothing more', const GoalsScreen(), (
    t,
    db,
    id,
  ) async {
    final count = (await goals(t, db)).length;
    await tap(t, label(RegExp('^Use the money')));
    await tap(t, find.text('Spent it'));
    await tap(t, label('Finish this goal'));
    await tap(t, find.text('Leave it finished'));
    await tap(t, label('Finish'));
    final all = await goals(t, db);
    expect(all.length, count);
    final goal = all.singleWhere((g) => g.id == id);
    expect((goal.outcome, goal.savedMinor), (GoalOutcome.spent, 5000000));
  });

  flow(
    'spent on something not logged yet opens it as an expense',
    const GoalsScreen(),
    (t, db, id) async {
      await tap(t, label(RegExp('^Use the money')));
      await tap(t, find.text('Spent it'));
      await tap(t, find.byType(UiSwitch));
      await tap(t, label('Finish this goal'));
      expect(find.byType(QuickAddScreen), findsOneWidget);
      expect(find.text('₹50,000'), findsOneWidget);
      expect(find.text('NPS for this year'), findsWidgets);
    },
  );

  flow(
    'a new goal: months stepped, amount a month worked out',
    const GoalsScreen(),
    (t, db, _) async {
      await tap(t, label('Add a goal'));
      await t.enterText(find.byType(TextField), 'Goa');
      await tap(t, label(RegExp('^Amount to save')));
      for (final d in '30000'.split('')) {
        await t.tap(find.text(d).last);
        await t.pump(const Duration(milliseconds: 50));
      }
      await tap(t, label('Use this'));
      await tap(t, label('To, a month later'));
      await tap(t, find.text('My dates'));
      await tap(t, label('Create goal'));
      expect(find.byType(GoalEditScreen), findsNothing);
      final goal = (await goals(t, db)).last;
      final year = now.month >= 4 ? now.year : now.year - 1;
      expect((goal.name, goal.targetMinor), ('Goa', 3000000));
      expect(goal.startDate, DateTime(year, 4));
      expect(goal.endDate, DateTime(year + 1, 4, 30));
    },
  );
}
