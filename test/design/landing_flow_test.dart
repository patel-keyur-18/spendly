import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';
import 'package:spendly/features/home/app_shell.dart';

import 'harness.dart';
import 'seed.dart';

void main() {
  void flow(
    String name,
    Future<void> Function(WidgetTester t, AppDatabase db) body, {
    bool calm = false,
  }) => testWidgets(name, (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(390, 1500);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final db = (await t.runAsync(() => seededDatabase(DateTime.now())))!;
    await t.pumpWidget(appFor(db, const AppShell(), calm: calm));
    await settle(t);
    await body(t, db);
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });

  Finder label(Pattern p) => find.bySemanticsLabel(p);

  Future<void> save(WidgetTester t) async {
    await t.tap(label('Add expense').last);
    await settle(t);
    for (final d in '450'.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 60));
    }
    await t.tap(label('Save expense'));
    for (var i = 0; i < 6; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 25)));
      await t.pump();
    }
  }

  Future<void> run(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 16; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 25)));
      await t.pump();
    }
  }

  flow('Home waits for a saved expense to land, then counts it', (t, db) async {
    expect(label(RegExp('^Today, ₹420, 1 expense')), findsOneWidget);
    await save(t);
    // Off the form, still in the air.
    await run(t, 1000);
    expect(label(RegExp('^Today, ₹420, 1 expense')), findsOneWidget);
    await run(t, 1600);
    expect(find.byType(QuickAddScreen), findsNothing);
    expect(label(RegExp('^Today, ₹870, 2 expenses')), findsOneWidget);
    expect(find.text('₹19,260'), findsOneWidget);
    expect(find.text('₹450'), findsOneWidget);
    // It landed where it shows, so nothing needs to say so again.
    expect(find.byType(SnackBar), findsNothing);
  });

  flow('closing the form without saving lets Home go again', (t, db) async {
    await t.tap(label('Add expense').last);
    await settle(t);
    await t.tap(label('Close'));
    await settle(t);
    await t.runAsync(
      () => db
          .update(db.expenses)
          .write(const ExpensesCompanion(amountMinor: Value(100))),
    );
    await settle(t);
    expect(label(RegExp('^Today, ₹1, 1 expense')), findsOneWidget);
  });

  flow('from another tab it says so instead', (t, db) async {
    await t.tap(label('Categories').last);
    await settle(t);
    await save(t);
    await run(t, 1200);
    expect(find.textContaining('₹450 logged'), findsOneWidget);
    await t.tap(label('Home').last);
    await settle(t);
    expect(label(RegExp('^Today, ₹870, 2 expenses')), findsOneWidget);
  });

  flow('with animations off it is simply there', (t, db) async {
    await save(t);
    await run(t, 400);
    expect(label(RegExp('^Today, ₹870, 2 expenses')), findsOneWidget);
    expect(find.textContaining('₹450 logged'), findsOneWidget);
  }, calm: true);

  testWidgets('leaving before anything was tapped closes cleanly', (t) async {
    await t.runAsync(loadAppFonts);
    final db = (await t.runAsync(() => seededDatabase(DateTime.now())))!;
    addTearDown(() => debugDisableShadows = true);
    await t.pumpWidget(appFor(db, const AppShell()));
    await settle(t);
    await t.pumpWidget(const SizedBox());
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });
}
