import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:drift/drift.dart' show TableUpdateQuery, Value;
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../accounts/account_repository.dart';
import '../categories/category_repository.dart';
import '../widgets/widget_snapshot.dart' show widgetAppGroupId;

/// Back Tap / Shortcuts "Add Expense" — the Dart half (iOS only).
///
/// The native App Intents extension (`ios/SpendlyQuickEntry`) can't open the
/// app's SQLite file (it lives in the app sandbox, not the App Group), so the
/// two sides talk through the App Group `UserDefaults` — the same shared
/// store the home-screen widgets already use:
///
/// * Dart → Swift: the category and account lists the intent offers as
///   pickers ([QuickEntryKeys.categories], [QuickEntryKeys.accounts]).
/// * Swift → Dart: a tiny append-only queue of entries the user logged
///   without opening Spendly. Imported here the next time the app starts or
///   resumes, through the normal `expenses` table.
///
/// Every key has exactly ONE writer, so the two processes never race:
///
/// | key                       | written by |
/// |---------------------------|------------|
/// | `quickEntryCategories`    | Dart       |
/// | `quickEntryAccounts`      | Dart       |
/// | `quickEntryAcked`         | Dart       |
/// | `quickEntryNextSeq`       | Swift      |
/// | `quickEntryPending.<seq>` | Swift      |
///
/// Swift writes entry `<seq>` first and only then bumps `nextSeq`, so Dart
/// never sees a half-written entry. Dart processes `acked+1 ..< nextSeq` and
/// advances `acked` after each one; Swift prunes entries at or below `acked`
/// the next time it runs. An entry carries its own UUID, which becomes the
/// expense's `externalId`, so a crash between insert and ack can never
/// double-log it.
///
/// Key names MUST match `ios/SpendlyQuickEntry/AddExpenseIntent.swift`.
class QuickEntryKeys {
  QuickEntryKeys._();
  static const categories = 'quickEntryCategories';
  static const accounts = 'quickEntryAccounts';
  static const nextSeq = 'quickEntryNextSeq';
  static const acked = 'quickEntryAcked';
  static const pendingPrefix = 'quickEntryPending.';
}

/// Minimal key/value seam over the shared App Group store, so the import and
/// publish logic is testable without a platform channel.
abstract class QuickEntryStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

/// [QuickEntryStore] backed by `home_widget` (App Group `UserDefaults` on
/// iOS) — the same plumbing `WidgetBridge` uses.
class HomeWidgetQuickEntryStore implements QuickEntryStore {
  Future<void> init() => HomeWidget.setAppGroupId(widgetAppGroupId);

  @override
  Future<String?> read(String key) => HomeWidget.getWidgetData<String>(key);

  @override
  Future<void> write(String key, String value) async {
    await HomeWidget.saveWidgetData<String>(key, value);
  }
}

/// One expense logged from the intent, waiting to be imported.
class PendingQuickEntry {
  const PendingQuickEntry({
    required this.id,
    required this.amountMinor,
    required this.categoryId,
    required this.accountId,
    required this.note,
    required this.createdAt,
  });

  /// UUID minted by the intent — becomes the expense's `externalId`.
  final String id;
  final int amountMinor;
  final int categoryId;
  final int? accountId;
  final String? note;
  final DateTime createdAt;

  /// Null when [raw] isn't a usable entry (bad JSON, missing/invalid fields,
  /// non-positive amount) — the importer skips and acks it rather than
  /// letting one bad row block every entry behind it.
  static PendingQuickEntry? tryParse(String raw) {
    try {
      final json = jsonDecode(raw);
      if (json is! Map<String, dynamic>) return null;
      final id = json['id'];
      final amountMinor = json['amountMinor'];
      final categoryId = json['categoryId'];
      final accountId = json['accountId'];
      final note = json['note'];
      final createdAt = json['createdAt'];
      if (id is! String || id.isEmpty) return null;
      if (amountMinor is! int || amountMinor <= 0) return null;
      if (categoryId is! int) return null;
      if (accountId != null && accountId is! int) return null;
      if (note != null && note is! String) return null;
      final when = createdAt is String ? DateTime.tryParse(createdAt) : null;
      if (when == null) return null;
      final trimmed = (note as String?)?.trim();
      return PendingQuickEntry(
        id: id.toLowerCase(),
        amountMinor: amountMinor,
        categoryId: categoryId,
        accountId: accountId as int?,
        note: trimmed == null || trimmed.isEmpty ? null : trimmed,
        createdAt: when.toLocal(),
      );
    } catch (_) {
      return null;
    }
  }
}

/// What one [importQuickEntries] pass did — handy for tests and logging.
class QuickEntryImportResult {
  const QuickEntryImportResult({required this.imported, required this.skipped});
  final int imported;

  /// Entries that were acked without producing an expense: malformed, an
  /// unknown category, or already imported by an earlier interrupted pass.
  final int skipped;
}

/// Pure: the JSON the intent's pickers read. Active categories in the app's
/// own order.
///
/// Accounts follow Quick Add's own account picker: once at least one account
/// is pinned (the push-pin on the Accounts screen, [AccountRow.isFrequent])
/// only pinned accounts are offered; with none pinned, every active account
/// is, so the picker is never empty. The default account, when offered, comes
/// first (so the intent can surface it at the top of the list).
Map<String, String> buildQuickEntryOptions({
  required List<CategoryRow> categories,
  required List<AccountRow> accounts,
}) {
  final pinned = accounts.where((a) => a.isFrequent).toList();
  final offered = pinned.isEmpty ? accounts : pinned;
  final orderedAccounts = [
    ...offered.where((a) => a.isDefault),
    ...offered.where((a) => !a.isDefault),
  ];
  return {
    QuickEntryKeys.categories: jsonEncode([
      for (final c in categories) {'id': c.id, 'name': c.name, 'icon': c.icon},
    ]),
    QuickEntryKeys.accounts: jsonEncode([
      for (final a in orderedAccounts) {'id': a.id, 'name': a.name},
    ]),
  };
}

/// Pushes the current category/account lists to the shared store.
Future<void> publishQuickEntryOptions({
  required QuickEntryStore store,
  required List<CategoryRow> categories,
  required List<AccountRow> accounts,
}) async {
  final options = buildQuickEntryOptions(
    categories: categories,
    accounts: accounts,
  );
  for (final entry in options.entries) {
    await store.write(entry.key, entry.value);
  }
}

/// Imports every queued entry the intent logged since the last pass.
///
/// Idempotent: an entry whose UUID is already an expense's `externalId` is
/// acked without inserting again. An unknown account falls back to "no
/// account" (the expense is still worth keeping); an unknown category is
/// skipped (no sensible place to put it — categories are only hard-deleted
/// when nothing references them, so this needs a delete in the seconds
/// between picking and importing).
Future<QuickEntryImportResult> importQuickEntries({
  required QuickEntryStore store,
  required AppDatabase db,
}) async {
  final next =
      int.tryParse(await store.read(QuickEntryKeys.nextSeq) ?? '') ?? 0;
  final acked =
      int.tryParse(await store.read(QuickEntryKeys.acked) ?? '') ?? -1;

  var imported = 0;
  var skipped = 0;
  for (var seq = acked + 1; seq < next; seq++) {
    final raw = await store.read('${QuickEntryKeys.pendingPrefix}$seq');
    final entry = raw == null ? null : PendingQuickEntry.tryParse(raw);
    if (entry != null && await _insertIfNew(db, entry)) {
      imported++;
    } else {
      skipped++;
    }
    // Ack after every entry, so an interruption resumes where it stopped.
    await store.write(QuickEntryKeys.acked, '$seq');
  }
  return QuickEntryImportResult(imported: imported, skipped: skipped);
}

/// True when a new expense row was inserted.
Future<bool> _insertIfNew(AppDatabase db, PendingQuickEntry e) async {
  final already = await (db.select(
    db.expenses,
  )..where((t) => t.externalId.equals(e.id))).getSingleOrNull();
  if (already != null) return false;

  final category = await (db.select(
    db.categories,
  )..where((t) => t.id.equals(e.categoryId))).getSingleOrNull();
  if (category == null) {
    debugPrint(
      'Quick entry ${e.id}: category ${e.categoryId} is gone — skipped',
    );
    return false;
  }

  int? accountId = e.accountId;
  if (accountId != null) {
    final account = await (db.select(
      db.accounts,
    )..where((t) => t.id.equals(accountId!))).getSingleOrNull();
    if (account == null) accountId = null;
  }

  await db
      .into(db.expenses)
      .insert(
        ExpensesCompanion.insert(
          amountMinor: e.amountMinor,
          categoryId: e.categoryId,
          date: e.createdAt,
          note: Value(e.note),
          accountId: Value(accountId),
          externalId: Value(e.id),
        ),
      );
  return true;
}

/// Reads fresh category/account lists and publishes them. One-shot
/// `.first` reads, not cached providers — same reasoning as
/// `refreshWidgets` (a cached stream value lags a just-committed write).
Future<void> _publishFromDb(Ref ref, QuickEntryStore store) async {
  final categories = await ref
      .read(categoryRepositoryProvider)
      .watchActive()
      .first;
  final accounts = await ref
      .read(accountRepositoryProvider)
      .watchActive()
      .first;
  await publishQuickEntryOptions(
    store: store,
    categories: categories,
    accounts: accounts,
  );
}

/// Cold start / resume entry point: import whatever the intent queued, then
/// re-publish the picker lists. A no-op off iOS, and never throws — a
/// failure here must never affect the app (the entries simply stay queued
/// and are retried on the next resume).
///
/// Guarded against overlap (cold start fires a post-frame callback and a
/// resume in quick succession): two concurrent passes could both pass the
/// "already imported?" check before either inserts.
final quickEntrySyncActionProvider = Provider<Future<void> Function()>((ref) {
  var running = false;
  return () async {
    if (!Platform.isIOS || running) return;
    running = true;
    try {
      final store = HomeWidgetQuickEntryStore();
      await store.init();
      await importQuickEntries(store: store, db: ref.read(databaseProvider));
      await _publishFromDb(ref, store);
    } catch (e, st) {
      debugPrint('Quick entry sync failed: $e\n$st');
    } finally {
      running = false;
    }
  };
});

/// Keeps the intent's pickers current: re-publishes whenever a category or
/// account changes, so a category you just added is selectable straight
/// away. Debounced like `widgetRefreshHookProvider`.
final quickEntryOptionsHookProvider = Provider<void>((ref) {
  if (!Platform.isIOS) return;
  final db = ref.watch(databaseProvider);
  Timer? debounce;
  final sub = db
      .tableUpdates(TableUpdateQuery.onAllTables([db.categories, db.accounts]))
      .listen((_) {
        debounce?.cancel();
        debounce = Timer(const Duration(milliseconds: 250), () async {
          try {
            final store = HomeWidgetQuickEntryStore();
            await store.init();
            await _publishFromDb(ref, store);
          } catch (e, st) {
            debugPrint('Quick entry options publish failed: $e\n$st');
          }
        });
      });
  ref.onDispose(() {
    debounce?.cancel();
    sub.cancel();
  });
});
