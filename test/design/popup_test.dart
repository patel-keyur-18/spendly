import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/categories/category_edit_screen.dart';

import 'harness.dart';
import 'seed.dart';

/// The "More" popups get out of the way as soon as something is picked.
void main() {
  Future<AppDatabase> open(WidgetTester t, Widget home) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final db = (await t.runAsync(() => seededDatabase(DateTime.now())))!;
    await t.pumpWidget(appFor(db, home));
    await settle(t);
    return db;
  }

  Widget opener(void Function(BuildContext) open) => Scaffold(
    body: Builder(
      builder: (c) =>
          TextButton(onPressed: () => open(c), child: const Text('open')),
    ),
  );

  testWidgets('a popup is gone, and the page usable, in under 150 ms', (
    t,
  ) async {
    String? picked;
    final db = await open(
      t,
      opener((c) async {
        picked = await showUiPopup<String>(
          c,
          anchor: c,
          title: 'All of them',
          builder: (p) => TextButton(
            onPressed: () => Navigator.of(p).pop('this one'),
            child: const Text('this one'),
          ),
        );
      }),
    );
    await t.tap(find.text('open'));
    await settle(t);
    await t.tap(find.text('this one'));
    await t.pump();
    // One smooth way down: never brighter again, never a jump.
    var last = 1.0;
    for (var ms = 0; ms < 144; ms += 16) {
      await t.pump(const Duration(milliseconds: 16));
      final shown = find.text('this one').evaluate();
      if (shown.isEmpty) break;
      final now = t
          .widgetList<Opacity>(
            find.ancestor(
              of: find.text('this one'),
              matching: find.byType(Opacity),
            ),
          )
          .fold(1.0, (a, o) => a * o.opacity);
      expect(now, lessThanOrEqualTo(last));
      expect(last - now, lessThan(0.25));
      last = now;
    }
    expect(picked, 'this one');
    expect(find.text('this one'), findsNothing);
    expect(find.text('open').hitTestable(), findsOneWidget);
    await finish(t, db);
    debugDisableShadows = true;
  });

  testWidgets('picking a colour behind More closes it just as fast', (t) async {
    final db = await open(t, opener((c) => openCategoryEdit(c)));
    await t.tap(find.text('open'));
    await settle(t);
    await t.tap(find.bySemanticsLabel(RegExp('^More colours')).first);
    await settle(t);
    expect(find.bySemanticsLabel('Close'), findsWidgets);
    final popup = find.byType(CustomSingleChildLayout);
    expect(popup, findsOneWidget);
    await t.tapAt(
      t.getCenter(
        find.descendant(of: popup, matching: find.byType(Squash)).at(3),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 150));
    await t.pump();
    expect(popup, findsNothing);
    await settle(t);
    await finish(t, db);
    debugDisableShadows = true;
  });
}
