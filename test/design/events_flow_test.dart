import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/tags/event_edit_screen.dart';
import 'package:spendly/features/tags/events_screen.dart';
import 'package:spendly/features/tags/tag_repository.dart';

import 'harness.dart';
import 'seed.dart';

void main() {
  final now = DateTime.now();

  void flow(
    String name,
    Widget Function(TagRow hospital) screen,
    Future<void> Function(WidgetTester t, AppDatabase db, int hospital) body,
  ) => testWidgets(name, (t) async {
    await t.runAsync(loadAppFonts);
    t.view.physicalSize = const Size(780, 2600);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    addTearDown(() => debugDisableShadows = true);
    final (db, tag) = (await t.runAsync(() async {
      final db = await seededDatabase(now);
      final id = await seedEvents(db, now);
      return (db, (await TagRepository(db).byId(id))!);
    }))!;
    await t.pumpWidget(appFor(db, screen(tag)));
    await settle(t);
    await body(t, db, tag.id);
    expect(t.takeException(), isNull);
    await finish(t, db);
    debugDisableShadows = true;
  });

  Future<void> tap(WidgetTester t, Finder f) async {
    await t.tap(f);
    await settle(t);
  }

  Future<TagRow> named(WidgetTester t, AppDatabase db, String n) async =>
      (await t.runAsync(
        () async =>
            (await db.select(db.tags).get()).singleWhere((e) => e.name == n),
      ))!;

  flow('making a hospital event', (_) => const TagReportScreen(), (
    t,
    db,
    _,
  ) async {
    await tap(t, find.bySemanticsLabel('Add an event'));
    await tap(t, find.text('Hospital'));
    await t.enterText(find.byType(TextField).first, 'Dadi knee surgery');
    await tap(
      t,
      find.bySemanticsLabel('Medicine').hitTestable().evaluate().isEmpty
          ? find.bySemanticsLabel('More icons')
          : find.bySemanticsLabel('Medicine'),
    );
    await tap(t, find.bySemanticsLabel('Medicine'));
    await tap(t, find.text('Spending limit').hitTestable());
    for (final d in '75000'.split('')) {
      await t.tap(find.text(d).last);
      await t.pump(const Duration(milliseconds: 50));
    }
    await tap(t, find.bySemanticsLabel('Use this'));
    await tap(t, find.bySemanticsLabel('Create event'));

    final e = await named(t, db, 'Dadi knee surgery');
    expect((e.icon, e.colorValue, e.limitMinor), ('💊', 0xFF0F766E, 7500000));
    expect(e.tripStartDate, DateUtils.dateOnly(now));
    expect(e.tripEndDate, isNull);
    expect(e.autoTag, isFalse, reason: 'groceries are not the hospital bill');
    expect(e.fxCurrency, isNull);
    expect(find.text('₹75,000 left'), findsOneWidget);
  });

  flow(
    'when another event already collects these days, it says which and goes on '
    'without',
    (_) => const EventEditScreen(),
    (t, db, _) async {
      await t.runAsync(
        () => TagRepository(db).create(
          name: 'Long trip',
          colorValue: 1,
          tripStartDate: now.subtract(const Duration(days: 3)),
        ),
      );
      await t.enterText(find.byType(TextField).first, 'Pune');
      await tap(t, find.bySemanticsLabel('Create event'));
      expect(find.text('Long trip has these days'), findsOneWidget);
      await tap(t, find.bySemanticsLabel('Go back'));
      expect(find.byType(EventEditScreen), findsOneWidget);
      await tap(t, find.bySemanticsLabel('Create event'));
      await tap(t, find.bySemanticsLabel('Save without'));
      expect((await named(t, db, 'Pune')).autoTag, isFalse);
    },
  );

  flow(
    'money that comes back lowers what it cost, and counts as income once',
    (tag) => TagDetailScreen(tag: tag),
    (t, db, id) async {
      expect(find.text('₹64,300'), findsOneWidget);
      await tap(t, find.bySemanticsLabel('Add money that came back'));
      await tap(t, find.text('Refund'));
      for (final d in '4300'.split('')) {
        await t.tap(find.text(d).last);
        await t.pump(const Duration(milliseconds: 50));
      }
      final button = t.getCenter(find.bySemanticsLabel('Add it'));
      await t.tapAt(button);
      await t.pump(const Duration(milliseconds: 40));
      await t.tapAt(button); // a second, impatient tap
      await settle(t);
      expect(find.text('₹60,000'), findsOneWidget);
      final rows = (await t.runAsync(
        () async => (await db.select(db.ledgerEntries).get())
            .where((l) => l.tagId == id)
            .toList(),
      ))!;
      expect(rows, hasLength(2));
      expect(rows.last.accountId, isNotNull);
    },
  );

  flow(
    'finishing an event moves it to the grid',
    (_) => const TagReportScreen(),
    (t, db, id) async {
      await tap(t, find.text("Papa's surgery"));
      await tap(t, find.bySemanticsLabel('Edit event'));
      await tap(t, find.bySemanticsLabel('Finish it today'));
      await tap(t, find.bySemanticsLabel('Save event'));
      final e = (await t.runAsync(() => TagRepository(db).byId(id)))!;
      expect(e.tripEndDate, DateUtils.dateOnly(now));
      expect(e.limitMinor, 25000000, reason: 'nothing else changed');
      expect(e.icon, '🏥');
      // Its last day is still one of its days.
      await tap(t, find.bySemanticsLabel('Back'));
      expect(find.text('Finished'), findsOneWidget);
    },
  );

  flow(
    'deleting asks first and keeps the expenses',
    (tag) => TagDetailScreen(tag: tag),
    (t, db, id) async {
      Future<int> expenses() async => (await t.runAsync(
        () async => (await db.select(db.expenses).get()).length,
      ))!;
      final before = await expenses();
      await tap(t, find.bySemanticsLabel('Edit event'));
      await tap(t, find.bySemanticsLabel('Delete event'));
      await tap(t, find.widgetWithText(UiDialogButton, 'Delete'));
      expect(await t.runAsync(() => TagRepository(db).byId(id)), isNull);
      expect(await expenses(), before);
    },
  );
}
