import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/backup/backup_format.dart';
import 'package:spendly/features/backup/backup_repository.dart';
import 'package:spendly/platforms/macos/macos_shell.dart';
import 'package:spendly/platforms/macos/macos_sidebar.dart';
import 'package:spendly/platforms/macos/macos_state.dart';
import 'package:spendly/platforms/macos/macos_sync.dart';
import 'package:spendly/platforms/macos/screens/macos_first_screen.dart';
import 'package:spendly/platforms/macos/screens/macos_lock_screen.dart';

import '../design/harness.dart';
import '../design/seed.dart';
import 'mac_harness.dart';

/// How the Mac app behaves, used as a whole with a mouse and a keyboard.
void main() {
  final now = DateTime.now();
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('spendly_mac'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<AppDatabase> data(WidgetTester t, {bool busy = true}) async =>
      (await t.runAsync(() => macDatabase(now, busy: busy)))!;
  Future<String?> setting(WidgetTester t, AppDatabase db, String key) async {
    String? value;
    await t.runAsync(() async => value = await SettingsRepository(db).get(key));
    return value;
  }

  Future<void> press(WidgetTester t, String label) async {
    final target = find.bySemanticsLabel(RegExp(label)).last;
    await t.ensureVisible(target);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(target);
    await settle(t);
    await settle(t);
  }

  testWidgets('the sidebar folds, and stays folded next time', (t) async {
    final db = await data(t);
    await openMac(t, db);
    double width() => t.getSize(find.byType(MacosSidebar)).width;
    expect(width(), 220);
    await press(t, '^Fold the sidebar');
    expect(width(), 68);
    expect(await setting(t, db, 'macos_sidebar_folded'), 'true');

    // Names show beside the icon under the pointer.
    final mouse = await t.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(t.getCenter(sidebarItem('Budgets')));
    await settle(t);
    final names = find.text('Budgets');
    expect(
      names.evaluate().any(
        (e) => t.getTopLeft(find.byWidget(e.widget)).dx > 68,
      ),
      isTrue,
    );
    await mouse.removePointer();

    // Opened again.
    await t.pumpWidget(const SizedBox());
    await openMac(t, db);
    expect(width(), 68);
    await press(t, '^Open the sidebar');
    expect(width(), 220);
    await closeMac(t, db);
  });

  testWidgets('a page stays as it was left', (t) async {
    final db = await data(t);
    await openMac(t, db);
    await goTo(t, 'Transactions');
    await press(t, '^Previous month');
    final before = DateTime(now.year, now.month - 1);
    const names = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final title = '${names[before.month - 1]} ${before.year}';
    expect(find.text(title), findsOneWidget);
    await goTo(t, 'Budgets');
    await goTo(t, 'Transactions');
    expect(find.text(title), findsOneWidget);
    await closeMac(t, db);
  });

  testWidgets('the budget tile on Home grows into Budgets', (t) async {
    final db = await data(t, busy: false);
    await openMac(t, db);
    await press(t, '^Left to spend');
    expect(find.text('On track, ₹8,000').hitTestable(), findsOneWidget);
    await closeMac(t, db);
  });

  testWidgets('a category on Home opens on Insights', (t) async {
    final db = await data(t, busy: false);
    await openMac(t, db);
    await press(t, '^Groceries, ₹4,815');
    expect(find.text('₹4,185 left of ₹9,000').hitTestable(), findsOneWidget);
    await closeMac(t, db);
  });

  testWidgets('a recent expense opens in full', (t) async {
    final db = await data(t, busy: false);
    await openMac(t, db);
    await t.tap(find.text('Takeaway').hitTestable());
    await settle(t);
    expect(find.text('Meal wallet').hitTestable(), findsWidgets);
    expect(find.text('Paid from').hitTestable(), findsOneWidget);

    // The same one again, after the page has moved on.
    await press(t, '^Previous month');
    expect(find.text('Takeaway'), findsNothing);
    await goTo(t, 'Home');
    await t.tap(find.text('Takeaway').hitTestable());
    await settle(t);
    expect(find.text('Takeaway').hitTestable(), findsWidgets);
    await closeMac(t, db);
  });

  group('transactions', () {
    testWidgets('search, filter and arrow keys', (t) async {
      final db = await data(t, busy: false);
      await openMac(t, db);
      await goTo(t, 'Transactions');
      // The first one is open to begin with.
      Finder shown(String fact) => find.descendant(
        of: find.byType(UiDivided),
        matching: find.text(fact),
      );
      expect(shown('Lunch, coffee'), findsOneWidget);

      await press(t, r'^Lunch, ₹290');
      expect(shown('Lunch'), findsOneWidget);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await settle(t);
      expect(shown('Lunch'), findsNothing);
      await t.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await settle(t);
      expect(shown('Lunch'), findsOneWidget);

      await press(t, r'^Bills$');
      expect(find.text('Lunch').hitTestable(), findsNothing);
      expect(shown('Electricity'), findsOneWidget);
      await press(t, r'^All$');

      await t.enterText(find.byType(TextField), 'groceries');
      await t.pump();
      expect(find.byType(UiLoading), findsNothing);
      await settle(t);
      expect(find.text('Weekly groceries'), findsWidgets);
      expect(find.text('Takeaway'), findsNothing);
      await t.enterText(find.byType(TextField), 'zebra');
      await settle(t);
      expect(find.text('Nothing matches this month.'), findsOneWidget);
      await press(t, '^Clear the search');
      expect(find.text('Lunch, coffee'), findsWidgets);
      await closeMac(t, db);
    });

    testWidgets('several categories at once, from More', (t) async {
      final db = await data(t);
      await openMac(t, db);
      await goTo(t, 'Transactions');
      await press(t, '^More categories');
      await press(t, r'^Health$');
      await press(t, r'^Travel$');
      await press(t, '^Show these');
      expect(find.text('Follow-up visit'), findsWidgets);
      expect(find.text('Lunch, coffee'), findsNothing);
      await press(t, '^More categories');
      await press(t, '^Show all');
      expect(find.text('Lunch, coffee'), findsWidgets);
      await closeMac(t, db);
    });
  });

  testWidgets('an event opens out of its tile, and three ways back', (t) async {
    final db = await data(t);
    await openMac(t, db);
    await goTo(t, 'Events');
    Finder cost() => find.text('It cost you').hitTestable();
    for (final back in <Future<void> Function()>[
      () => press(t, '^All events'),
      () async {
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await settle(t);
      },
      () => goTo(t, 'Events'),
    ]) {
      await press(t, "^Papa's surgery");
      expect(cost(), findsOneWidget);
      expect(find.text('₹64,300'), findsOneWidget);
      await back();
      expect(cost(), findsNothing);
      expect(find.text('Finished').hitTestable(), findsOneWidget);
    }
    await closeMac(t, db);
  });

  group('accounts', () {
    testWidgets('paying extra on a loan is only worked out', (t) async {
      final db = await data(t);
      await openMac(t, db);
      await goTo(t, 'Accounts');
      await press(t, '^Car loan');
      expect(find.text('0 months'), findsOneWidget);
      await t.drag(find.byType(UiSlider), const Offset(120, 0));
      await settle(t);
      expect(find.text('0 months'), findsNothing);
      expect(find.text('Only to look at. Nothing is saved.'), findsOneWidget);
      // And with the keyboard.
      String extra() => t.widget<UiSlider>(find.byType(UiSlider)).text;
      final before = extra();
      Focus.of(
        t.element(
          find.descendant(
            of: find.byType(UiSlider),
            matching: find.byType(GestureDetector),
          ),
        ),
      ).requestFocus();
      await t.pump();
      await t.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await settle(t);
      expect(extra(), isNot(before));
      final loan = (await t.runAsync(
        () => db.select(db.accountPlans).get(),
      ))!.firstWhere((p) => p.kind == PlanKind.loan);
      expect(loan.paymentMinor, 2022900);
      await closeMac(t, db);
    });

    testWidgets('earlier years are one click away', (t) async {
      final db = await data(t);
      await openMac(t, db);
      await goTo(t, 'Accounts');
      await press(t, '^LIC');
      await press(t, '^See all');
      expect(find.text('${now.year}'), findsOneWidget);
      await press(t, '^Year before');
      expect(find.text('${now.year - 1}'), findsOneWidget);
      await press(t, '^Show fewer');
      expect(find.text('See all'), findsOneWidget);
      await closeMac(t, db);
    });
  });

  testWidgets('everything can be reached with the keyboard alone', (t) async {
    final db = await data(t);
    await openMac(t, db);
    // The fold button, Home, then Transactions.
    var hops = 0;
    Future<bool> onTransactions() async =>
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<Squash>()
            ?.label ==
        'Transactions';
    while (!await onTransactions() && hops++ < 60) {
      await t.sendKeyEvent(LogicalKeyboardKey.tab);
      await t.pump();
    }
    expect(await onTransactions(), isTrue);
    await t.sendKeyEvent(LogicalKeyboardKey.enter);
    await settle(t);
    expect(find.byType(TextField).hitTestable(), findsOneWidget);
    await closeMac(t, db);
  });

  group('sync', () {
    /// A backup of [db] as the iPhone would share it.
    Future<String> backup(
      WidgetTester t,
      AppDatabase db, {
      String? password,
      String name = 'spendly-backup.spendly',
    }) async {
      final path = '${folder.path}/$name';
      await t.runAsync(() async {
        final payload = await BackupRepository(db).exportAll();
        await File(
          path,
        ).writeAsString(await encodeEnvelope(payload, password: password));
      });
      return path;
    }

    Future<AppDatabase> phone(WidgetTester t) async =>
        (await t.runAsync(() async {
          final db = await seededDatabase(now);
          final s = SettingsRepository(db);
          await s.set(SettingsRepository.profileNameKey, 'Asha');
          await s.set(SettingsRepository.themeModeKey, 'dark');
          return db;
        }))!;

    testWidgets('shows the file first, then replaces the copy and keeps '
        "this Mac's own settings", (t) async {
      final from = await phone(t);
      final path = await backup(t, from);
      final db = await data(t);
      await t.runAsync(() async {
        final s = SettingsRepository(db);
        await s.set(SettingsRepository.themeModeKey, 'light');
        await s.set(SettingsRepository.appLockEnabledKey, 'false');
      });
      await openMac(
        t,
        db,
        overrides: [pickBackupProvider.overrideWithValue(() async => path)],
      );
      await press(t, '^Fold the sidebar');
      await goTo(t, 'Sync from iPhone');
      await press(t, '^Choose file');
      expect(find.text('spendly-backup.spendly'), findsOneWidget);
      expect(find.text('Sync now'), findsOneWidget);
      // Nothing has changed yet.
      expect(
        (await t.runAsync(() => db.select(db.tags).get()))!.length,
        greaterThan(3),
      );
      if (Platform.environment['SHOTS'] case final shots?) {
        await shoot(t, '$shots/light/sync-ready.png', ratio: 1);
      }

      // "Not this one" leaves it alone.
      await press(t, '^Not this one');
      expect(find.text('Bring over your latest'), findsOneWidget);
      await press(t, '^Choose file');
      await press(t, '^Sync now');
      expect(find.text('You’re up to date'), findsOneWidget);
      if (Platform.environment['SHOTS'] case final shots?) {
        await shoot(t, '$shots/light/sync-done.png', ratio: 1);
      }
      expect((await t.runAsync(() => db.select(db.tags).get()))!.length, 3);

      expect(await setting(t, db, SettingsRepository.themeModeKey), 'light');
      expect(
        await setting(t, db, SettingsRepository.appLockEnabledKey),
        'false',
      );
      expect(await setting(t, db, 'macos_sidebar_folded'), 'true');
      expect(await setting(t, db, 'macos_last_sync_at'), isNotNull);

      await press(t, '^See your money');
      expect(find.text('Asha'), findsOneWidget);
      await closeMac(t, db);
      await t.runAsync(from.close);
    });

    testWidgets('App lock survives a sync', (t) async {
      final from = await phone(t);
      final path = await backup(t, from);
      final db = await data(t);
      await t.runAsync(
        () => SettingsRepository(
          db,
        ).set(SettingsRepository.appLockEnabledKey, 'true'),
      );
      await openMac(
        t,
        db,
        lock: FakeLock(opens: true),
        overrides: [pickBackupProvider.overrideWithValue(() async => path)],
      );
      await settle(t);
      await goTo(t, 'Sync from iPhone');
      await press(t, '^Choose file');
      await press(t, '^Sync now');
      expect(
        await setting(t, db, SettingsRepository.appLockEnabledKey),
        'true',
      );
      await closeMac(t, db);
      await t.runAsync(from.close);
    });

    testWidgets('asks for a password, and again when it is wrong', (t) async {
      final from = await phone(t);
      final path = await backup(t, from, password: 'open sesame');
      final db = await data(t);
      await openMac(
        t,
        db,
        overrides: [pickBackupProvider.overrideWithValue(() async => path)],
      );
      await goTo(t, 'Sync from iPhone');
      await press(t, '^Choose file');
      Future<void> tryIt(String password) async {
        await t.enterText(find.byType(TextField).last, password);
        await t.testTextInput.receiveAction(TextInputAction.done);
        // Working a password out takes a moment, off the test's own clock.
        for (var i = 0; i < 40; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 100)),
          );
          await t.pump(const Duration(milliseconds: 100));
          if (find.text('Opening').evaluate().isEmpty) break;
        }
        await settle(t);
      }

      expect(find.text('This backup has a password'), findsOneWidget);
      await tryIt('nope');
      expect(find.text('That isn’t it. Try again.'), findsOneWidget);
      if (Platform.environment['SHOTS'] case final shots?) {
        await shoot(t, '$shots/light/sync-password.png', ratio: 1);
      }
      await tryIt('open sesame');
      expect(find.text('This backup has a password'), findsNothing);
      expect(find.text('Sync now'), findsOneWidget);

      // Giving up on one goes back to the start.
      await press(t, '^Not this one');
      await press(t, '^Choose file');
      await press(t, '^Cancel');
      expect(find.text('Bring over your latest'), findsOneWidget);
      await closeMac(t, db);
      await t.runAsync(from.close);
    });

    testWidgets("says so when a file isn't a backup, or is too new", (t) async {
      final db = await data(t);
      final bad = File('${folder.path}/bad.spendly')
        ..writeAsStringSync('not a backup at all');
      final newer = File('${folder.path}/newer.json')
        ..writeAsStringSync(
          jsonEncode({
            'spendlyBackup': true,
            'version': currentBackupVersion + 1,
            'encrypted': false,
            'data': <String, Object?>{},
          }),
        );
      var next = bad.path;
      await openMac(
        t,
        db,
        overrides: [pickBackupProvider.overrideWithValue(() async => next)],
      );
      final before = (await t.runAsync(() => db.select(db.expenses).get()))!;
      await goTo(t, 'Sync from iPhone');
      await press(t, '^Choose file');
      expect(find.textContaining("isn't a Spendly backup"), findsOneWidget);
      next = newer.path;
      await press(t, '^Choose file');
      expect(find.textContaining('newer Spendly'), findsOneWidget);
      next = '${folder.path}/gone.spendly';
      await press(t, '^Choose file');
      expect(find.textContaining("couldn't be opened"), findsOneWidget);
      expect(
        (await t.runAsync(() => db.select(db.expenses).get()))!.length,
        before.length,
      );
      await closeMac(t, db);
    });

    testWidgets('the first launch leads straight to it', (t) async {
      final from = await phone(t);
      final path = await backup(t, from);
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      await openMac(
        t,
        db,
        overrides: [pickBackupProvider.overrideWithValue(() async => path)],
      );
      expect(find.byType(MacosFirstScreen), findsOneWidget);
      await press(t, '^Choose file');
      expect(find.byType(MacosFirstScreen), findsNothing);
      await press(t, '^Sync now');
      expect(find.text('You’re up to date'), findsOneWidget);
      await press(t, '^See your money');
      expect(find.text('₹19,710').hitTestable(), findsOneWidget);
      await closeMac(t, db);
      await t.runAsync(from.close);
    });
  });

  testWidgets('a window left open starts afresh on a new day', (t) async {
    final db = await data(t);
    var today = DateTime.now();
    await openMac(
      t,
      db,
      overrides: [macosClockProvider.overrideWithValue(() => today)],
    );
    await goTo(t, 'Budgets');
    void wake() {
      final b = TestWidgetsFlutterBinding.instance;
      b
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    // The same day: nothing moves.
    wake();
    await settle(t);
    expect(find.text('Budgets').hitTestable(), findsOneWidget);
    expect(find.textContaining('On track, ').hitTestable(), findsWidgets);
    today = today.add(const Duration(days: 1));
    wake();
    await settle(t);
    expect(find.text('Day by day').hitTestable(), findsOneWidget);
    await closeMac(t, db);
  });

  testWidgets('a locked app shows nothing until it is unlocked', (t) async {
    final db = await data(t);
    await t.runAsync(
      () => SettingsRepository(
        db,
      ).set(SettingsRepository.appLockEnabledKey, 'true'),
    );
    final lock = FakeLock();
    await openMac(t, db, lock: lock);
    expect(find.byType(MacosLockScreen), findsOneWidget);
    expect(find.byType(MacosShell), findsNothing);
    lock.opens = true;
    await press(t, '^Unlock');
    await settle(t);
    expect(find.byType(MacosShell), findsOneWidget);
    await closeMac(t, db);
  });

  testWidgets('looking around changes nothing', (t) async {
    final db = await data(t);
    Future<String?> everything() => t.runAsync(() async {
      final p = await BackupRepository(db).exportAll();
      return jsonEncode([
        for (final l in [
          p.categories,
          p.expenses,
          p.budgets,
          p.tags,
          p.accounts,
          p.ledgerEntries,
          p.savingsGoals,
          p.plans,
        ])
          [for (final dynamic row in l) row.toJson()],
      ]);
    });
    final before = await everything();
    await openMac(t, db);
    for (final p in [
      'Transactions',
      'Insights',
      'Budgets',
      'Goals',
      'Categories',
      'Events',
      'Accounts',
      'Settings',
    ]) {
      await goTo(t, p);
    }
    await goTo(t, 'Accounts');
    for (final a in ['Car loan', 'PPF', 'NPS', 'LIC', 'Cash, ']) {
      await press(t, '^$a');
    }
    expect(await everything(), before);
    await closeMac(t, db);
  });
}
