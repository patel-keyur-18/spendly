import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';

import '../design/harness.dart';
import 'mac_harness.dart';

/// Every page of the Mac app on a full month of sample data. A layout that
/// overflows, or anything thrown while drawing, fails the test.
///
/// Each runs at the size it was drawn at, in the smallest window it allows in
/// dark mode, and in a large one. To look at them, set SHOTS to a folder:
/// `SHOTS=/tmp/shots flutter test test/macos/mac_screens_test.dart` (add
/// ONLY=home,budgets for just some).
void main() {
  final now = DateTime.now();
  final only = Platform.environment['ONLY']?.split(',');
  final shots = Platform.environment['SHOTS'];

  const windows = [
    (name: 'light', size: Size(1280, 820), dark: false),
    (name: 'small-dark', size: Size(1040, 640), dark: true),
    (name: 'large', size: Size(1728, 1080), dark: false),
  ];

  void shot(
    String name,
    Future<void> Function(WidgetTester t) act, {
    Future<AppDatabase> Function()? db,
  }) {
    if (only != null && !only.contains(name)) return;
    for (final w in windows) {
      testWidgets('$name, ${w.name}', (t) async {
        final data = (await t.runAsync(db ?? () => macDatabase(now)))!;
        await openMac(t, data, size: w.size, dark: w.dark);
        await act(t);
        if (shots != null) {
          await loadImages(t);
          await shoot(t, '$shots/${w.name}/$name.png', ratio: 1);
        }
        expect(t.takeException(), isNull);
        await closeMac(t, data);
      });
    }
  }

  Future<void> Function(WidgetTester) page(String name, [String? then]) =>
      (t) async {
        await goTo(t, name);
        if (then == null) return;
        final all = find.bySemanticsLabel(RegExp('^$then'));
        // Nothing folds away in the large window.
        if (then.startsWith('More') && all.evaluate().isEmpty) return;
        final target = all.last;
        await t.ensureVisible(target);
        await t.pump(const Duration(milliseconds: 400));
        await t.tap(target);
        await settle(t);
        // A tile grows first, and only then does its page begin.
        await settle(t);
      };

  // The month the pages were drawn with, without the hospital and the EMIs.
  Future<AppDatabase> plain() => macDatabase(now, busy: false);
  shot('home', (_) async {}, db: plain);
  shot('home-busy', (_) async {});
  shot('folded', (t) async {
    await t.tap(find.bySemanticsLabel('Fold the sidebar'));
    await settle(t);
  }, db: plain);
  shot('transactions', page('Transactions'), db: plain);
  shot('filter', page('Transactions', 'More categories'));
  shot('insights', page('Insights'), db: plain);
  shot('insights-busy', page('Insights'));
  shot('budgets', page('Budgets'), db: plain);
  shot('goals', page('Goals'));
  shot('categories', page('Categories'), db: plain);
  shot('events', page('Events'));
  shot('event', page('Events', "Papa's surgery"));
  shot('event-abroad', page('Events', 'Bangkok'));
  shot('accounts', page('Accounts'));
  shot('account-cash', page('Accounts', 'Cash, '));
  shot('account-card', page('Accounts', 'Credit card, '));
  shot('loan', page('Accounts', 'Car loan'));
  shot('ppf', page('Accounts', 'PPF'));
  shot('nps', page('Accounts', 'NPS'));
  shot('policy', page('Accounts', 'LIC'));
  shot('sync', page('Sync from iPhone'));
  shot('settings', page('Settings'));

  // Nothing in it at all: each page says so instead of showing holes.
  Future<AppDatabase> empty() async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    await SettingsRepository(
      db,
    ).set('macos_last_sync_at', now.toIso8601String());
    return db;
  }

  shot('empty', (t) async {
    for (final p in [
      'Transactions',
      'Insights',
      'Budgets',
      'Goals',
      'Categories',
      'Events',
      'Accounts',
      'Home',
    ]) {
      await goTo(t, p);
      expect(t.takeException(), isNull, reason: p);
    }
  }, db: empty);

  shot(
    'first',
    (_) async {},
    db: () async => AppDatabase.forTesting(NativeDatabase.memory()),
  );
  shot(
    'lock',
    (_) async {},
    db: () async {
      final db = await macDatabase(now);
      await SettingsRepository(
        db,
      ).set(SettingsRepository.appLockEnabledKey, 'true');
      return db;
    },
  );
}
