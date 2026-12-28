import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/plans/plan_repository.dart';
import 'package:spendly/features/security/app_lock_provider.dart';
import 'package:spendly/platforms/macos/macos_app.dart';
import 'package:spendly/platforms/macos/macos_state.dart';

import '../design/harness.dart';
import '../design/seed.dart';

class FakeLock extends AppLockService {
  FakeLock({this.opens = false});
  bool opens;

  @override
  Future<bool> authenticate() async => opens;
  @override
  Future<bool> isSupported() async => true;
}

/// Everything the Mac drawings were made with: a full month, loans and
/// investments, an LIC policy, events and goals. As it stands after a sync.
///
/// Not [busy] leaves out all but the plain month, whose figures the first
/// pages were drawn with.
Future<AppDatabase> macDatabase(DateTime now, {bool busy = true}) async {
  final db = await seededDatabase(now);
  if (!busy) {
    await _synced(db, now);
    return db;
  }
  final ids = await seedPlans(db, now);
  await seedEvents(db, now);
  await seedGoals(db, now, nps: ids['nps']);
  await seedPolicy(db, now, ids['salary']!);
  await _synced(db, now);
  return db;
}

Future<void> _synced(AppDatabase db, DateTime now) =>
    SettingsRepository(db).set(
      macosLastSyncKey,
      DateTime(now.year, now.month, now.day, 21, 12).toIso8601String(),
    );

/// An LIC policy in its seventh year.
Future<int> seedPolicy(AppDatabase db, DateTime now, int from) async {
  final id = await AccountRepository(db).create(
    name: 'LIC Jeevan Anand',
    type: AccountType.custom,
    openingBalance: Money.zero,
    isInvestment: true,
    includeInNetWorth: false,
    customTypeName: 'Investment',
    customTypeIcon: '🛡️',
    colorValue: 0xFF0D7A70,
  );
  final plans = PlanRepository(db);
  final start = DateTime(now.year - 6, 6, 5);
  await plans.save(
    AccountPlansCompanion.insert(
      accountId: id,
      kind: PlanKind.payout,
      startDate: start,
      paymentMinor: const Value(1200000),
      paymentEveryMonths: const Value(12),
      paymentUntil: Value(DateTime(start.year + 14, 6, 5)),
      nextPaymentDate: Value(start),
      payFromAccountId: Value(from),
      autoPay: const Value(true),
      maturesOn: Value(DateTime(start.year + 15, 6, 5)),
      maturesMinor: const Value(25000000),
    ),
  );
  await plans.catchUp(now);
  return id;
}

/// The whole Mac app in a window [size] big, on [db].
Future<void> openMac(
  WidgetTester t,
  AppDatabase db, {
  Size size = const Size(1280, 820),
  bool dark = false,
  bool calm = false,
  double textScale = 1,
  AppLockService? lock,
  List<dynamic> overrides = const [],
}) async {
  await t.runAsync(loadAppFonts);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  addTearDown(() => debugDisableShadows = true);
  if (dark) {
    await t.runAsync(
      () => SettingsRepository(db).set(SettingsRepository.themeModeKey, 'dark'),
    );
  }
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        appLockServiceProvider.overrideWithValue(lock ?? FakeLock()),
        ...overrides.cast(),
      ],
      child: RepaintBoundary(
        key: shotKey,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            disableAnimations: calm,
            textScaler: TextScaler.linear(textScale),
          ),
          child: const MacosWindowApp(),
        ),
      ),
    ),
  );
  await settle(t);
}

/// Closes the app and its database at the end of a test.
Future<void> closeMac(WidgetTester t, AppDatabase db) async {
  await finish(t, db);
  debugDisableShadows = true;
}

/// The sidebar's way to a page.
Finder sidebarItem(String name) => find.bySemanticsLabel(name).first;

Future<void> goTo(WidgetTester t, String page) async {
  await t.tap(sidebarItem(page));
  await settle(t);
}

/// Lets the images decode, which only happens outside a test's own clock.
Future<void> loadImages(WidgetTester t) async {
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await t.pump(const Duration(milliseconds: 100));
}
