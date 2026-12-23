import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/budgets/budget_setup_screen.dart';
import 'package:spendly/features/expenses/all_transactions_screen.dart';
import 'package:spendly/features/expenses/expense_repository.dart';
import 'package:spendly/features/home/app_shell.dart';
import 'package:spendly/features/reports/custom_report_screen.dart';

import 'harness.dart';
import 'seed.dart';

/// The rules the motion keeps to, wherever it is used.
void main() {
  Future<void> frames(WidgetTester t, int ms) async {
    for (var i = 0; i < ms ~/ 16; i++) {
      await t.pump(const Duration(milliseconds: 16));
    }
  }

  /// How visible [f] is, through everything around it.
  double seen(WidgetTester t, Finder f) => t
      .widgetList<Opacity>(find.ancestor(of: f, matching: find.byType(Opacity)))
      .fold(1.0, (a, o) => a * o.opacity);

  Widget app(Widget child, {bool calm = false}) => MaterialApp(
    theme: uiTheme(Brightness.light),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: calm),
      child: c!,
    ),
    home: child,
  );

  testWidgets('a page lines its parts up, and steps aside for their own', (
    t,
  ) async {
    await t.pumpWidget(
      app(
        const UiPage(
          title: 'Page',
          children: [
            Text('one'),
            SizedBox(height: 8),
            Rise(index: 6, child: Text('own')),
            Text('two'),
          ],
        ),
      ),
    );
    await frames(t, 96);
    expect(seen(t, find.text('one')), greaterThan(seen(t, find.text('two'))));
    // Waits for its own place in line and nothing else.
    expect(seen(t, find.text('own')), 0);
    await t.pumpAndSettle();
    for (final s in ['one', 'own', 'two']) {
      expect(seen(t, find.text(s)), 1);
    }
  });

  testWidgets('scrolling back up doesn’t play the page again', (t) async {
    t.view.physicalSize = const Size(390, 700);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      app(
        UiPage(
          title: 'Page',
          children: [
            const Text('top'),
            FlowTiles(
              rows: const [(count: 1, height: 100)],
              tiles: [(id: 1, child: const Text('tile'))],
            ),
            for (var i = 0; i < 30; i++)
              SizedBox(height: 100, key: ValueKey(i)),
          ],
        ),
      ),
    );
    await t.pumpAndSettle();
    // The page counts real time, as a phone does.
    await t.runAsync(
      () => Future<void>.delayed(
        Chain.opening + const Duration(milliseconds: 100),
      ),
    );
    await t.drag(find.byType(ListView), const Offset(0, -2500));
    await t.pumpAndSettle();
    expect(find.text('top'), findsNothing);
    await t.drag(find.byType(ListView), const Offset(0, 3000));
    await t.pump();
    expect(seen(t, find.text('top')), 1);
    expect(seen(t, find.text('tile')), 1);
  });

  testWidgets('a tile that joins later still makes an entrance', (t) async {
    Widget tiles(List<int> ids) => app(
      Scaffold(
        body: FlowTiles(
          rows: const [(count: 2, height: 80)],
          tiles: [for (final i in ids) (id: i, child: Text('t$i'))],
        ),
      ),
    );
    await t.pumpWidget(tiles([1, 2]));
    await t.pumpAndSettle();
    await t.pumpWidget(tiles([2, 1, 3]));
    await t.pump(const Duration(milliseconds: 16));
    expect(seen(t, find.text('t3')), lessThan(0.2));
    expect(seen(t, find.text('t1')), 1);
    await t.pumpAndSettle();
    // And the others changed places.
    expect(
      t.getTopLeft(find.text('t2')).dx,
      lessThan(t.getTopLeft(find.text('t1')).dx),
    );
    expect(seen(t, find.text('t3')), 1);
  });

  testWidgets('a row dealt with closes up; one swiped away is just gone', (
    t,
  ) async {
    Widget rows(List<String> names, {required bool leaves}) => app(
      Scaffold(
        body: UiLiveRows(
          leaves: leaves,
          rows: [
            for (final n in names)
              SizedBox(key: ValueKey(n), height: 50, child: Text(n)),
          ],
        ),
      ),
    );
    await t.pumpWidget(rows(['a', 'b', 'c'], leaves: true));
    await t.pumpWidget(rows(['a', 'c'], leaves: true));
    await t.pump(const Duration(milliseconds: 16));
    expect(find.text('b'), findsOneWidget);
    final before = t.getTopLeft(find.text('c')).dy;
    await t.pumpAndSettle();
    expect(find.text('b'), findsNothing);
    expect(t.getTopLeft(find.text('c')).dy, lessThan(before));

    await t.pumpWidget(rows(['a', 'c'], leaves: false));
    await t.pumpWidget(rows(['a'], leaves: false));
    expect(find.text('c'), findsNothing);
    // Coming back while it is still closing leaves just the one.
    await t.pumpWidget(rows(['a', 'd'], leaves: true));
    await t.pumpAndSettle();
    await t.pumpWidget(rows(['a'], leaves: true));
    await t.pump(const Duration(milliseconds: 60));
    await t.pumpWidget(rows(['a', 'd'], leaves: true));
    await t.pumpAndSettle();
    expect(find.text('d'), findsOneWidget);
  });

  testWidgets('with Reduce Motion everything is simply there', (t) async {
    await t.pumpWidget(
      app(
        const UiPage(
          title: 'Page',
          footer: Text('foot'),
          children: [
            Text('one'),
            Rise(index: 9, child: Text('own')),
          ],
        ),
        calm: true,
      ),
    );
    await t.pump();
    for (final s in ['one', 'own', 'foot']) {
      expect(seen(t, find.text(s)), 1);
    }
    expect(t.getRect(find.text('foot')).bottom, lessThanOrEqualTo(600));
    expect(t.hasRunningAnimations, isFalse);
  });

  void flow(String name, Widget home, Future<void> Function(WidgetTester) go) =>
      testWidgets(name, (t) async {
        await t.runAsync(loadAppFonts);
        t.view.physicalSize = const Size(390, 1400);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        addTearDown(() => debugDisableShadows = true);
        final db = (await t.runAsync(() => seededDatabase(DateTime.now())))!;
        await t.pumpWidget(appFor(db, home));
        await settle(t);
        await go(t);
        expect(t.takeException(), isNull);
        await finish(t, db);
        debugDisableShadows = true;
      });

  /// Watches every frame while what was asked for loads.
  Future<void> neverBlinks(WidgetTester t, Finder stays) async {
    for (var i = 0; i < 12; i++) {
      expect(find.byType(UiLoading), findsNothing);
      expect(stays, findsWidgets);
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 6)));
      await t.pump(const Duration(milliseconds: 16));
    }
    await settle(t);
  }

  flow('another month of budgets never blinks', const BudgetSetupScreen(), (
    t,
  ) async {
    await t.tap(find.bySemanticsLabel(RegExp('^Choose month')));
    await settle(t);
    await t.tap(find.bySemanticsLabel('Previous month'));
    await t.pump();
    await neverBlinks(t, find.byType(UiRing));
    expect(
      find.textContaining(RegExp('^(Left|Over|Spent) in ')),
      findsOneWidget,
    );
    expect(find.text('Left in ${_month(0)}'), findsNothing);
  });

  flow('another range of a report never blinks', const CustomReportScreen(), (
    t,
  ) async {
    await t.tap(find.bySemanticsLabel('This year'));
    await t.pump();
    await neverBlinks(t, find.text('Total spent'));
    expect(find.text('₹2,20,810'), findsWidgets);
  });

  flow(
    'another month of transactions never blinks',
    AllTransactionsScreen(
      initialRange: monthBounds(DateTime.now()),
      title: 'All transactions',
      showRangeSwitcher: true,
    ),
    (t) async {
      await t.tap(find.bySemanticsLabel('Choose period'));
      await settle(t);
      await t.tap(find.bySemanticsLabel('Previous month'));
      await t.pump();
      await neverBlinks(t, find.text('Period'));
      expect(find.textContaining('in ${_month(-1)}'), findsOneWidget);
    },
  );

  flow('a tile opens its page, and Back returns to it', const AppShell(), (
    t,
  ) async {
    await t.tap(find.bySemanticsLabel(RegExp('^Left to spend')));
    await settle(t);
    expect(find.byType(BudgetSetupScreen), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Back').last);
    await settle(t);
    expect(find.byType(BudgetSetupScreen), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('^Left to spend')).hitTestable(),
      findsOneWidget,
    );
  });
}

String _month(int by) {
  final now = DateTime.now();
  final d = DateTime(now.year, now.month + by);
  const names = [
    'January', 'February', 'March', 'April', 'May', 'June', 'July', //
    'August', 'September', 'October', 'November', 'December',
  ];
  return d.year == now.year
      ? names[d.month - 1]
      : '${names[d.month - 1]} ${d.year}';
}
