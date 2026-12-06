import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/categories/category_repository.dart';
import 'package:spendly/features/quick_entry/quick_entry_sync.dart';
import 'package:spendly/features/widgets/widget_snapshot.dart'
    show widgetAppGroupId;

/// In-memory stand-in for the App Group store, playing both sides: the test
/// acts as the Swift intent when it calls [enqueue].
class _FakeStore implements QuickEntryStore {
  final data = <String, String>{};

  @override
  Future<String?> read(String key) async => data[key];

  @override
  Future<void> write(String key, String value) async => data[key] = value;

  /// Mirrors `PendingQueue.enqueue` in AddExpenseIntent.swift: entry first,
  /// then bump nextSeq.
  void enqueue(Map<String, Object?> entry) {
    final seq = int.tryParse(data[QuickEntryKeys.nextSeq] ?? '') ?? 0;
    data['${QuickEntryKeys.pendingPrefix}$seq'] = jsonEncode(entry);
    data[QuickEntryKeys.nextSeq] = '${seq + 1}';
  }
}

Map<String, Object?> _entry({
  String id = '3f2b8c1e-0000-4000-8000-000000000001',
  Object? amountMinor = 25050,
  Object? categoryId = 1,
  Object? accountId,
  Object? note,
  String createdAt = '2026-12-06T10:30:00Z',
}) => {
  'id': id,
  'amountMinor': amountMinor,
  'categoryId': categoryId,
  'accountId': ?accountId,
  'note': ?note,
  'createdAt': createdAt,
};

void main() {
  late AppDatabase db;
  late CategoryRepository categories;
  late AccountRepository accounts;
  late _FakeStore store;
  late int foodId;
  late int bankId;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    categories = CategoryRepository(db);
    accounts = AccountRepository(db);
    store = _FakeStore();
    foodId = await categories.create(
      name: 'Food',
      icon: '🍔',
      colorValue: 0xFF112233,
    );
    bankId = await accounts.create(name: 'HDFC', type: AccountType.bank);
  });
  tearDown(() => db.close());

  Future<List<ExpenseRow>> allExpenses() => db.select(db.expenses).get();

  group('PendingQuickEntry.tryParse', () {
    test('parses a full entry; trims the note and lowercases the id', () {
      final e = PendingQuickEntry.tryParse(
        jsonEncode(
          _entry(
            id: 'ABCDEF12-0000-4000-8000-000000000001',
            accountId: 7,
            note: '  lunch  ',
          ),
        ),
      )!;
      expect(e.id, 'abcdef12-0000-4000-8000-000000000001');
      expect(e.amountMinor, 25050);
      expect(e.accountId, 7);
      expect(e.note, 'lunch');
    });

    test('blank note becomes null; missing account stays null', () {
      final e = PendingQuickEntry.tryParse(jsonEncode(_entry(note: '   ')))!;
      expect(e.note, isNull);
      expect(e.accountId, isNull);
    });

    test('rejects malformed or unusable entries', () {
      for (final bad in [
        'not json',
        '[]',
        jsonEncode(_entry(amountMinor: 0)),
        jsonEncode(_entry(amountMinor: -5)),
        jsonEncode(_entry(amountMinor: 12.5)),
        jsonEncode(_entry(categoryId: 'x')),
        jsonEncode(_entry(id: '')),
        jsonEncode(_entry(createdAt: 'yesterday-ish')),
        jsonEncode(_entry(accountId: 'bank')),
      ]) {
        expect(PendingQuickEntry.tryParse(bad), isNull, reason: bad);
      }
    });
  });

  group('importQuickEntries', () {
    test(
      'inserts the expense with amount, category, account and note',
      () async {
        store.enqueue(
          _entry(
            amountMinor: 25050,
            categoryId: foodId,
            accountId: bankId,
            note: 'Lunch',
          ),
        );

        final result = await importQuickEntries(store: store, db: db);

        expect(result.imported, 1);
        expect(result.skipped, 0);
        final rows = await allExpenses();
        expect(rows, hasLength(1));
        expect(rows.single.amountMinor, 25050);
        expect(rows.single.categoryId, foodId);
        expect(rows.single.accountId, bankId);
        expect(rows.single.note, 'Lunch');
        expect(rows.single.externalId, '3f2b8c1e-0000-4000-8000-000000000001');
        expect(rows.single.isRecurring, isFalse);
        expect(rows.single.templateOnly, isFalse);
        expect(store.data[QuickEntryKeys.acked], '0');
      },
    );

    test('a pass with nothing queued does nothing', () async {
      final result = await importQuickEntries(store: store, db: db);
      expect(result.imported, 0);
      expect(result.skipped, 0);
      expect(await allExpenses(), isEmpty);
      expect(store.data.containsKey(QuickEntryKeys.acked), isFalse);
    });

    test('imports several entries in order and acks the last', () async {
      for (var i = 0; i < 3; i++) {
        store.enqueue(
          _entry(
            id: '3f2b8c1e-0000-4000-8000-00000000000$i',
            amountMinor: 100 * (i + 1),
            categoryId: foodId,
          ),
        );
      }
      final result = await importQuickEntries(store: store, db: db);
      expect(result.imported, 3);
      expect(store.data[QuickEntryKeys.acked], '2');
      final amounts = (await allExpenses()).map((e) => e.amountMinor).toSet();
      expect(amounts, {100, 200, 300});
    });

    test('a second pass never re-imports acked entries', () async {
      store.enqueue(_entry(categoryId: foodId));
      await importQuickEntries(store: store, db: db);
      final again = await importQuickEntries(store: store, db: db);
      expect(again.imported, 0);
      expect(await allExpenses(), hasLength(1));
    });

    test(
      'entries queued after an earlier pass are picked up next time',
      () async {
        store.enqueue(_entry(categoryId: foodId));
        await importQuickEntries(store: store, db: db);
        store.enqueue(
          _entry(
            id: '3f2b8c1e-0000-4000-8000-000000000002',
            categoryId: foodId,
          ),
        );
        final result = await importQuickEntries(store: store, db: db);
        expect(result.imported, 1);
        expect(await allExpenses(), hasLength(2));
      },
    );

    test('crash between insert and ack cannot double-log', () async {
      store.enqueue(_entry(categoryId: foodId));
      await importQuickEntries(store: store, db: db);
      // Simulate the ack never having been written.
      store.data.remove(QuickEntryKeys.acked);

      final result = await importQuickEntries(store: store, db: db);

      expect(result.imported, 0);
      expect(result.skipped, 1);
      expect(await allExpenses(), hasLength(1));
      expect(store.data[QuickEntryKeys.acked], '0');
    });

    test(
      'a malformed entry is skipped without blocking the ones after it',
      () async {
        store.data['${QuickEntryKeys.pendingPrefix}0'] = 'garbage';
        store.data[QuickEntryKeys.nextSeq] = '1';
        store.enqueue(_entry(categoryId: foodId));

        final result = await importQuickEntries(store: store, db: db);

        expect(result.imported, 1);
        expect(result.skipped, 1);
        expect(store.data[QuickEntryKeys.acked], '1');
      },
    );

    test('a pruned (missing) entry is acked and skipped', () async {
      store.data[QuickEntryKeys.nextSeq] = '2';
      store.data['${QuickEntryKeys.pendingPrefix}1'] = jsonEncode(
        _entry(categoryId: foodId),
      );
      final result = await importQuickEntries(store: store, db: db);
      expect(result.imported, 1);
      expect(result.skipped, 1);
    });

    test('unknown category is skipped, not inserted', () async {
      store.enqueue(_entry(categoryId: 99999));
      final result = await importQuickEntries(store: store, db: db);
      expect(result.imported, 0);
      expect(result.skipped, 1);
      expect(await allExpenses(), isEmpty);
      expect(store.data[QuickEntryKeys.acked], '0');
    });

    test('unknown account keeps the expense with no account', () async {
      store.enqueue(_entry(categoryId: foodId, accountId: 99999));
      final result = await importQuickEntries(store: store, db: db);
      expect(result.imported, 1);
      expect((await allExpenses()).single.accountId, isNull);
    });

    test('no account chosen stores a null account', () async {
      store.enqueue(_entry(categoryId: foodId));
      await importQuickEntries(store: store, db: db);
      expect((await allExpenses()).single.accountId, isNull);
    });
  });

  // Same guard as widget_bridge_keys_test.dart: the key names and App Group
  // id are hand-declared on both the Dart and Swift sides, so a rename on one
  // side must fail a test rather than silently break the queue.
  group('Swift source stays in sync', () {
    late String swift;
    setUpAll(() {
      swift = File(
        'ios/SpendlyQuickEntry/AddExpenseIntent.swift',
      ).readAsStringSync();
    });

    test('every shared key is declared in the Swift intent', () {
      for (final key in [
        QuickEntryKeys.categories,
        QuickEntryKeys.accounts,
        QuickEntryKeys.nextSeq,
        QuickEntryKeys.acked,
        QuickEntryKeys.pendingPrefix,
      ]) {
        expect(swift, contains('"$key"'), reason: 'Swift is missing "$key"');
      }
    });

    test('Swift uses the same App Group id as the app', () {
      expect(swift, contains('"$widgetAppGroupId"'));
    });

    test('the pending-entry JSON fields match what Dart parses', () {
      for (final field in [
        'id',
        'amountMinor',
        'categoryId',
        'accountId',
        'note',
        'createdAt',
      ]) {
        expect(
          swift,
          contains('"$field"'),
          reason: 'Swift never writes "$field"',
        );
      }
    });
  });

  group('publishQuickEntryOptions', () {
    test(
      'publishes active categories and accounts, default account first',
      () async {
        // `bankId` was created first, so it is the default account.
        final cashId = await accounts.create(
          name: 'Cash',
          type: AccountType.cash,
        );
        final archivedId = await categories.create(
          name: 'Old',
          icon: '📦',
          colorValue: 0xFF000000,
        );
        await categories.archive(archivedId);

        await publishQuickEntryOptions(
          store: store,
          categories: await categories.watchActive().first,
          accounts: await accounts.watchActive().first,
        );

        final cats =
            jsonDecode(store.data[QuickEntryKeys.categories]!) as List<dynamic>;
        expect(cats.map((c) => c['id']), contains(foodId));
        expect(cats.map((c) => c['name']), isNot(contains('Old')));
        final food = cats.firstWhere((c) => c['id'] == foodId);
        expect(food, {'id': foodId, 'name': 'Food', 'icon': '🍔'});

        final accts =
            jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
        expect(accts.map((a) => a['id']), [bankId, cashId]);
        expect(accts.first, {'id': bankId, 'name': 'HDFC'});
      },
    );

    test(
      'only pinned accounts are offered once any account is pinned',
      () async {
        final cashId = await accounts.create(
          name: 'Cash',
          type: AccountType.cash,
        );
        final cardId = await accounts.create(
          name: 'Card',
          type: AccountType.card,
        );
        await accounts.setFrequent(cardId, true);

        await publishQuickEntryOptions(
          store: store,
          categories: await categories.watchActive().first,
          accounts: await accounts.watchActive().first,
        );

        final accts =
            jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
        expect(accts.map((a) => a['id']), [cardId]);
        expect(accts.map((a) => a['id']), isNot(contains(bankId)));
        expect(accts.map((a) => a['id']), isNot(contains(cashId)));
      },
    );

    test('pinned accounts keep the default account first', () async {
      final cardId = await accounts.create(
        name: 'Card',
        type: AccountType.card,
      );
      await accounts.setFrequent(cardId, true);
      await accounts.setFrequent(bankId, true); // bankId is the default

      await publishQuickEntryOptions(
        store: store,
        categories: await categories.watchActive().first,
        accounts: await accounts.watchActive().first,
      );

      final accts =
          jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
      expect(accts.map((a) => a['id']), [bankId, cardId]);
    });

    test(
      'unpinning every account falls back to offering all of them',
      () async {
        final cardId = await accounts.create(
          name: 'Card',
          type: AccountType.card,
        );
        await accounts.setFrequent(cardId, true);
        await accounts.setFrequent(cardId, false);

        await publishQuickEntryOptions(
          store: store,
          categories: await categories.watchActive().first,
          accounts: await accounts.watchActive().first,
        );

        final accts =
            jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
        expect(accts.map((a) => a['id']), unorderedEquals([bankId, cardId]));
      },
    );

    test('archiving a pinned account stops it being offered', () async {
      final cardId = await accounts.create(
        name: 'Card',
        type: AccountType.card,
      );
      await accounts.setFrequent(cardId, true);
      await accounts.setArchived(cardId, true); // also clears the pin

      await publishQuickEntryOptions(
        store: store,
        categories: await categories.watchActive().first,
        accounts: await accounts.watchActive().first,
      );

      final accts =
          jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
      expect(accts.map((a) => a['id']), [bankId]);
    });

    test('an archived account is not offered', () async {
      final cashId = await accounts.create(
        name: 'Cash',
        type: AccountType.cash,
      );
      await accounts.setArchived(cashId, true);
      await publishQuickEntryOptions(
        store: store,
        categories: await categories.watchActive().first,
        accounts: await accounts.watchActive().first,
      );
      final accts =
          jsonDecode(store.data[QuickEntryKeys.accounts]!) as List<dynamic>;
      expect(accts.map((a) => a['id']), [bankId]);
    });
  });
}
