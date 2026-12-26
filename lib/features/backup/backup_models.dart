import 'package:drift/drift.dart' show Value;

import '../../core/db/database.dart';
import '../../core/db/providers.dart' show SettingsRepository;

/// JSON-safe DTOs for the backup format (`docs/backup-schema.md`). Kept
/// separate from the Drift row classes so the on-disk JSON shape is pinned
/// independently of the DB schema — a future schema change shouldn't silently
/// change what old backups decode to.

class BackupCategory {
  const BackupCategory({
    required this.id,
    required this.name,
    required this.icon,
    required this.colorValue,
    required this.sortOrder,
    required this.isArchived,
    required this.isDefault,
    required this.isIgnoredForBudget,
    required this.externalId,
  });

  final int id;
  final String name;
  final String icon;
  final int colorValue;
  final int sortOrder;
  final bool isArchived;
  final bool isDefault;
  final bool isIgnoredForBudget;

  /// Stable cross-device/cross-backup identity, preferred over name matching
  /// on Merge — see `docs/backup-schema.md`. Null for rows written before
  /// schema v7 that a legacy backup file predates entirely.
  final String? externalId;

  factory BackupCategory.fromRow(CategoryRow row) => BackupCategory(
    id: row.id,
    name: row.name,
    icon: row.icon,
    colorValue: row.colorValue,
    sortOrder: row.sortOrder,
    isArchived: row.isArchived,
    isDefault: row.isDefault,
    isIgnoredForBudget: row.isIgnoredForBudget,
    externalId: row.externalId,
  );

  factory BackupCategory.fromJson(Map<String, dynamic> j) => BackupCategory(
    id: j['id'] as int,
    name: j['name'] as String,
    icon: j['icon'] as String,
    colorValue: j['colorValue'] as int,
    sortOrder: j['sortOrder'] as int,
    isArchived: j['isArchived'] as bool,
    isDefault: j['isDefault'] as bool,
    // Additive — pre-Sprint-12 backups lack this key entirely.
    isIgnoredForBudget: j['isIgnoredForBudget'] as bool? ?? false,
    // Additive — pre-v7 backups lack this key entirely.
    externalId: j['externalId'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'icon': icon,
    'colorValue': colorValue,
    'sortOrder': sortOrder,
    'isArchived': isArchived,
    'isDefault': isDefault,
    'isIgnoredForBudget': isIgnoredForBudget,
    'externalId': externalId,
  };

  /// Merge: new row, id auto-assigned; caller picks the append-order slot.
  /// Carries the backup's externalId through if it had one, so a record
  /// merged from another device keeps its identity for the next merge too;
  /// otherwise the column's clientDefault assigns a fresh one.
  CategoriesCompanion toInsertCompanion({required int sortOrder}) =>
      CategoriesCompanion.insert(
        name: name,
        icon: icon,
        colorValue: colorValue,
        sortOrder: Value(sortOrder),
        isArchived: Value(isArchived),
        isDefault: Value(isDefault),
        isIgnoredForBudget: Value(isIgnoredForBudget),
        externalId: externalId == null
            ? const Value.absent()
            : Value(externalId),
      );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  CategoriesCompanion toReplaceCompanion() => CategoriesCompanion(
    id: Value(id),
    name: Value(name),
    icon: Value(icon),
    colorValue: Value(colorValue),
    sortOrder: Value(sortOrder),
    isArchived: Value(isArchived),
    isDefault: Value(isDefault),
    isIgnoredForBudget: Value(isIgnoredForBudget),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );
}

class BackupAccount {
  const BackupAccount({
    required this.id,
    required this.name,
    required this.type,
    required this.openingBalanceMinor,
    required this.isArchived,
    required this.externalId,
    this.isDefault = false,
    this.openingBalanceMonth,
    this.includeInNetWorth = true,
    this.isLiability = false,
    this.customTypeName,
    this.customTypeIcon,
    this.customTypeColorValue,
    this.colorValue,
    this.isFrequent = false,
    this.isInvestment = false,
  });

  final int id;
  final String name;
  final AccountType type;
  final int openingBalanceMinor;
  final bool isArchived;
  final String? externalId;

  /// Additive field (schema v18) — no backup version bump, same pattern as
  /// `openingBalanceMonth`. Restored verbatim by both Merge and Replace:
  /// like `openingBalanceMonth`, there's no "at most one" invariant to
  /// protect, so a plain carry-over is safe either way. A pre-v18 file
  /// simply lacks the key, which reads as `true` (counted, matching what a
  /// pre-v18 account already was by not having the concept at all).
  final bool includeInNetWorth;

  /// Additive field (schema v19) — no backup version bump, same pattern as
  /// `includeInNetWorth`. Restored verbatim by both Merge and Replace, same
  /// reasoning. A pre-v19 file simply lacks the key, which reads as `false`
  /// (an asset, matching what every pre-v19 account already was).
  final bool isLiability;

  /// Additive fields (schema v20), only ever non-null together on a
  /// `AccountType.custom` account — same additive, no-version-bump pattern
  /// as `isLiability`. Restored verbatim by both Merge and Replace: a
  /// per-account custom type has no "at most one" invariant to protect
  /// either. A pre-v20 file simply lacks the keys, all three reading as
  /// null, matching every pre-v20 account (none of which were custom).
  final String? customTypeName;
  final String? customTypeIcon;
  final int? customTypeColorValue;

  /// The account's own colour (schema v25). Additive; absent = null, the
  /// colour of its type.
  final int? colorValue;

  /// Additive field (schema v23) — no backup version bump, same pattern as
  /// `includeInNetWorth`/`isLiability`. Restored verbatim by both Merge and
  /// Replace: like those two, there's no "at most one" invariant to protect
  /// (unlike `isDefault`), so a plain carry-over is safe either way. A
  /// pre-v23 file simply lacks the key, which reads as `false` (matching
  /// what every pre-v23 account already was by not having the concept).
  final bool isFrequent;

  /// Backup v11 (schema v24). An older file lacks the key; the same guess the
  /// upgrade makes for existing accounts fills it in.
  final bool isInvestment;

  /// Additive field (schema v14) — no backup version bump, same pattern as
  /// [isDefault]. Restored verbatim by both Merge and Replace: unlike
  /// `isDefault` there's no "at most one" invariant to protect, so a plain
  /// carry-over is safe either way.
  final String? openingBalanceMonth;

  /// Additive field (schema v13) — no backup version bump needed, same
  /// pattern as `isIgnoredForBudget`. A pre-v13 file simply lacks the key,
  /// which reads as `false` (no opinion on which account should be default).
  ///
  /// Restored verbatim only by Replace, where the whole table is wiped first
  /// so "at most one default" can't be violated by what the backup already
  /// satisfied when it was written. Merge does NOT trust this field blindly
  /// — see `BackupRepository._mergeAccounts` for why a naive carry-over could
  /// produce two default accounts at once.
  final bool isDefault;

  factory BackupAccount.fromRow(AccountRow row) => BackupAccount(
    id: row.id,
    name: row.name,
    type: row.type,
    openingBalanceMinor: row.openingBalanceMinor,
    isArchived: row.isArchived,
    externalId: row.externalId,
    isDefault: row.isDefault,
    openingBalanceMonth: row.openingBalanceMonth,
    includeInNetWorth: row.includeInNetWorth,
    isLiability: row.isLiability,
    customTypeName: row.customTypeName,
    customTypeIcon: row.customTypeIcon,
    customTypeColorValue: row.customTypeColorValue,
    colorValue: row.colorValue,
    isFrequent: row.isFrequent,
    isInvestment: row.isInvestment,
  );

  factory BackupAccount.fromJson(Map<String, dynamic> j) => BackupAccount(
    id: j['id'] as int,
    name: j['name'] as String,
    type: AccountType.values.byName(j['type'] as String),
    openingBalanceMinor: j['openingBalanceMinor'] as int,
    isArchived: j['isArchived'] as bool,
    externalId: j['externalId'] as String?,
    // Pre-v13 files have no "isDefault" key; absent = false.
    isDefault: j['isDefault'] as bool? ?? false,
    // Pre-v14 files have no "openingBalanceMonth" key; absent = null, which
    // already reads as "not set this month" everywhere it's consumed.
    openingBalanceMonth: j['openingBalanceMonth'] as String?,
    // Pre-v18 files have no "includeInNetWorth" key; absent = true.
    includeInNetWorth: j['includeInNetWorth'] as bool? ?? true,
    // Pre-v19 files have no "isLiability" key; absent = false.
    isLiability: j['isLiability'] as bool? ?? false,
    // Pre-v20 files have no custom-type keys at all; absent = null.
    customTypeName: j['customTypeName'] as String?,
    customTypeIcon: j['customTypeIcon'] as String?,
    customTypeColorValue: j['customTypeColorValue'] as int?,
    colorValue: j['colorValue'] as int?,
    // Pre-v23 files have no "isFrequent" key; absent = false.
    isFrequent: j['isFrequent'] as bool? ?? false,
    isInvestment:
        j['isInvestment'] as bool? ??
        looksLikeInvestment(
          j['name'] as String,
          j['customTypeName'] as String?,
          j['isLiability'] as bool? ?? false,
        ),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type.name,
    'openingBalanceMinor': openingBalanceMinor,
    'isArchived': isArchived,
    'externalId': externalId,
    'isDefault': isDefault,
    'openingBalanceMonth': openingBalanceMonth,
    'includeInNetWorth': includeInNetWorth,
    'isLiability': isLiability,
    'customTypeName': customTypeName,
    'customTypeIcon': customTypeIcon,
    'customTypeColorValue': customTypeColorValue,
    'colorValue': colorValue,
    'isFrequent': isFrequent,
    'isInvestment': isInvestment,
  };

  /// Merge: new row, id auto-assigned. [asDefault] is computed by the caller
  /// (see `_mergeAccounts`), never `this.isDefault` directly — merge must
  /// guarantee at most one default across the whole merged result, which a
  /// blind per-row carry-over of the backup's own flag cannot.
  AccountsCompanion toInsertCompanion({bool asDefault = false}) =>
      AccountsCompanion.insert(
        name: name,
        type: type,
        openingBalanceMinor: Value(openingBalanceMinor),
        openingBalanceMonth: openingBalanceMonth == null
            ? const Value.absent()
            : Value(openingBalanceMonth),
        isArchived: Value(isArchived),
        isDefault: Value(asDefault),
        includeInNetWorth: Value(includeInNetWorth),
        isLiability: Value(isLiability),
        customTypeName: Value(customTypeName),
        customTypeIcon: Value(customTypeIcon),
        customTypeColorValue: Value(customTypeColorValue),
        colorValue: Value(colorValue),
        isFrequent: Value(isFrequent),
        isInvestment: Value(isInvestment),
        externalId: externalId == null
            ? const Value.absent()
            : Value(externalId),
      );

  /// Replace: tables are wiped first, so the original id — and, safely,
  /// [isDefault] — are reused verbatim. The backup already satisfied "at
  /// most one default" when it was written (this app never produces two),
  /// so restoring every row's flag as-is can't recreate that violation.
  AccountsCompanion toReplaceCompanion() => AccountsCompanion(
    id: Value(id),
    name: Value(name),
    type: Value(type),
    openingBalanceMinor: Value(openingBalanceMinor),
    openingBalanceMonth: Value(openingBalanceMonth),
    isArchived: Value(isArchived),
    isDefault: Value(isDefault),
    includeInNetWorth: Value(includeInNetWorth),
    isLiability: Value(isLiability),
    customTypeName: Value(customTypeName),
    customTypeIcon: Value(customTypeIcon),
    customTypeColorValue: Value(customTypeColorValue),
    colorValue: Value(colorValue),
    isFrequent: Value(isFrequent),
    isInvestment: Value(isInvestment),
    externalId: externalId == null ? const Value.absent() : Value(externalId),
  );
}

class BackupTag {
  const BackupTag({
    required this.id,
    required this.name,
    required this.colorValue,
    required this.isArchived,
    required this.externalId,
    required this.fxCurrency,
    required this.fxRateMicros,
    required this.tripStartDate,
    required this.tripEndDate,
    this.icon,
    this.limitMinor,
    this.autoTag = true,
  });

  final int id;
  final String name;
  final int colorValue;
  final bool isArchived;
  final String? externalId;

  /// Trip-abroad currency + rate (backup v4). Null on an ordinary tag, and on
  /// every tag in a pre-v4 file.
  final String? fxCurrency;
  final int? fxRateMicros;

  /// Trip date range for auto-tagging (backup v5). Independent of
  /// [fxCurrency] — null on a tag with no date range, and on every tag in a
  /// pre-v5 file.
  final DateTime? tripStartDate;
  final DateTime? tripEndDate;

  /// Backup v11 (schema v24): the event's own icon, spending limit, and
  /// whether its dates collect expenses. Absent in older files, where having
  /// dates always did.
  final String? icon;
  final int? limitMinor;
  final bool autoTag;

  factory BackupTag.fromRow(TagRow row) => BackupTag(
    id: row.id,
    name: row.name,
    colorValue: row.colorValue,
    isArchived: row.isArchived,
    externalId: row.externalId,
    fxCurrency: row.fxCurrency,
    fxRateMicros: row.fxRateMicros,
    tripStartDate: row.tripStartDate,
    tripEndDate: row.tripEndDate,
    icon: row.icon,
    limitMinor: row.limitMinor,
    autoTag: row.autoTag,
  );

  factory BackupTag.fromJson(Map<String, dynamic> j) => BackupTag(
    id: j['id'] as int,
    name: j['name'] as String,
    colorValue: j['colorValue'] as int,
    isArchived: j['isArchived'] as bool,
    externalId: j['externalId'] as String?,
    // Pre-v4 files have no fx keys; absent = an ordinary, non-travel tag.
    fxCurrency: j['fxCurrency'] as String?,
    fxRateMicros: j['fxRateMicros'] as int?,
    // Pre-v5 files have no trip-date keys; absent = no auto-tagging.
    tripStartDate: j['tripStartDate'] == null
        ? null
        : DateTime.parse(j['tripStartDate'] as String),
    tripEndDate: j['tripEndDate'] == null
        ? null
        : DateTime.parse(j['tripEndDate'] as String),
    icon: j['icon'] as String?,
    limitMinor: j['limitMinor'] as int?,
    autoTag: j['autoTag'] as bool? ?? true,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'colorValue': colorValue,
    'isArchived': isArchived,
    'externalId': externalId,
    'fxCurrency': fxCurrency,
    'fxRateMicros': fxRateMicros,
    'tripStartDate': tripStartDate?.toIso8601String(),
    'tripEndDate': tripEndDate?.toIso8601String(),
    'icon': icon,
    'limitMinor': limitMinor,
    'autoTag': autoTag,
  };

  /// Merge: new row, id auto-assigned.
  TagsCompanion toInsertCompanion() => TagsCompanion.insert(
    name: name,
    colorValue: colorValue,
    isArchived: Value(isArchived),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
    fxCurrency: Value(fxCurrency),
    fxRateMicros: Value(fxRateMicros),
    tripStartDate: Value(tripStartDate),
    tripEndDate: Value(tripEndDate),
    icon: Value(icon),
    limitMinor: Value(limitMinor),
    autoTag: Value(autoTag),
  );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  TagsCompanion toReplaceCompanion() => TagsCompanion(
    id: Value(id),
    name: Value(name),
    colorValue: Value(colorValue),
    isArchived: Value(isArchived),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
    fxCurrency: Value(fxCurrency),
    fxRateMicros: Value(fxRateMicros),
    tripStartDate: Value(tripStartDate),
    tripEndDate: Value(tripEndDate),
    icon: Value(icon),
    limitMinor: Value(limitMinor),
    autoTag: Value(autoTag),
  );
}

class BackupExpense {
  const BackupExpense({
    required this.id,
    required this.amountMinor,
    required this.categoryId,
    required this.date,
    required this.note,
    required this.paymentMethod,
    required this.isRecurring,
    required this.recurrence,
    required this.tagId,
    required this.accountId,
    required this.createdAt,
    required this.updatedAt,
    required this.externalId,
    required this.fxCurrency,
    required this.fxAmountMinor,
    required this.nextDueDate,
    required this.recurrenceEndDate,
    this.templateOnly = false,
    this.toAccountId,
  });

  final int id;
  final int amountMinor;
  final int categoryId;
  final DateTime date;
  final String? note;
  final String? paymentMethod;
  final bool isRecurring;
  final Recurrence? recurrence;

  /// Backup-file id of the trip/tag this expense carried, or null. Resolved
  /// to a local tag id via the tag-id map on merge/replace — see
  /// [BackupRepository].
  final int? tagId;

  /// Backup-file id of the account this was paid from (schema v12), or null.
  /// Same resolve-on-merge/verbatim-on-replace treatment as [tagId].
  final int? accountId;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? externalId;

  /// Foreign receipt (backup v4): what was actually paid abroad. Display
  /// only — [amountMinor] is home currency and stays the source of truth for
  /// every total, so a pre-v4 file restores as an ordinary expense.
  final String? fxCurrency;
  final int? fxAmountMinor;

  /// Recurring schedule (backup v6). A pre-v6 file restores as an expense
  /// that is flagged recurring but has nothing scheduled — the same state the
  /// v10 migration leaves such rows in, rather than a guessed due date.
  final DateTime? nextDueDate;
  final DateTime? recurrenceEndDate;

  /// True only for a dedicated recurring-template row, never a real
  /// transaction (schema v22). A pre-v22 file has no such key; absent =
  /// false, exactly what every row already was before this column existed.
  final bool templateOnly;

  /// The account this expense also pays into (backup v11, schema v24): an
  /// EMI. A backup-file account id, like [accountId].
  final int? toAccountId;

  factory BackupExpense.fromRow(ExpenseRow row) => BackupExpense(
    id: row.id,
    amountMinor: row.amountMinor,
    categoryId: row.categoryId,
    date: row.date,
    note: row.note,
    paymentMethod: row.paymentMethod,
    isRecurring: row.isRecurring,
    recurrence: row.recurrence,
    tagId: row.tagId,
    accountId: row.accountId,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    externalId: row.externalId,
    fxCurrency: row.fxCurrency,
    fxAmountMinor: row.fxAmountMinor,
    nextDueDate: row.nextDueDate,
    recurrenceEndDate: row.recurrenceEndDate,
    templateOnly: row.templateOnly,
    toAccountId: row.toAccountId,
  );

  factory BackupExpense.fromJson(Map<String, dynamic> j) => BackupExpense(
    id: j['id'] as int,
    amountMinor: j['amountMinor'] as int,
    categoryId: j['categoryId'] as int,
    date: DateTime.parse(j['date'] as String),
    note: j['note'] as String?,
    paymentMethod: j['paymentMethod'] as String?,
    isRecurring: j['isRecurring'] as bool,
    recurrence: j['recurrence'] == null
        ? null
        : Recurrence.values.byName(j['recurrence'] as String),
    // Pre-trip-feature backups have no "tagId" key; absent = untagged.
    tagId: j['tagId'] as int?,
    // Pre-v8 backups have no "accountId" key; absent = no account.
    accountId: j['accountId'] as int?,
    createdAt: DateTime.parse(j['createdAt'] as String),
    updatedAt: DateTime.parse(j['updatedAt'] as String),
    externalId: j['externalId'] as String?,
    // Pre-v4 files have no fx keys; absent = a home-currency expense.
    fxCurrency: j['fxCurrency'] as String?,
    fxAmountMinor: j['fxAmountMinor'] as int?,
    // Pre-v6 files have no schedule keys; absent = nothing scheduled.
    nextDueDate: j['nextDueDate'] == null
        ? null
        : DateTime.parse(j['nextDueDate'] as String),
    recurrenceEndDate: j['recurrenceEndDate'] == null
        ? null
        : DateTime.parse(j['recurrenceEndDate'] as String),
    // Pre-v22 files have no "templateOnly" key; absent = false.
    templateOnly: j['templateOnly'] as bool? ?? false,
    toAccountId: j['toAccountId'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMinor': amountMinor,
    'categoryId': categoryId,
    'date': date.toIso8601String(),
    'note': note,
    'paymentMethod': paymentMethod,
    'isRecurring': isRecurring,
    'recurrence': recurrence?.name,
    'tagId': tagId,
    'accountId': accountId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'externalId': externalId,
    'fxCurrency': fxCurrency,
    'fxAmountMinor': fxAmountMinor,
    'nextDueDate': nextDueDate?.toIso8601String(),
    'recurrenceEndDate': recurrenceEndDate?.toIso8601String(),
    'templateOnly': templateOnly,
    'toAccountId': toAccountId,
  };

  /// Merge: new row, id auto-assigned; [mappedCategoryId] is the local
  /// category id the backup's categoryId was resolved to; [mappedTagId] and
  /// [mappedAccountId] are the local tag/account ids the backup's tagId and
  /// accountId were resolved to (null if untagged / no account).
  ExpensesCompanion toInsertCompanion({
    required int mappedCategoryId,
    required int? mappedTagId,
    int? mappedAccountId,
    int? mappedToAccountId,
  }) => ExpensesCompanion.insert(
    amountMinor: amountMinor,
    categoryId: mappedCategoryId,
    date: date,
    note: Value(note),
    paymentMethod: Value(paymentMethod),
    isRecurring: Value(isRecurring),
    recurrence: Value(recurrence),
    tagId: Value(mappedTagId),
    accountId: Value(mappedAccountId),
    toAccountId: Value(mappedToAccountId),
    createdAt: Value(createdAt),
    updatedAt: Value(updatedAt),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
    fxCurrency: Value(fxCurrency),
    fxAmountMinor: Value(fxAmountMinor),
    nextDueDate: Value(nextDueDate),
    recurrenceEndDate: Value(recurrenceEndDate),
    templateOnly: Value(templateOnly),
  );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  ExpensesCompanion toReplaceCompanion() => ExpensesCompanion(
    id: Value(id),
    amountMinor: Value(amountMinor),
    categoryId: Value(categoryId),
    date: Value(date),
    note: Value(note),
    paymentMethod: Value(paymentMethod),
    isRecurring: Value(isRecurring),
    recurrence: Value(recurrence),
    tagId: Value(tagId),
    accountId: Value(accountId),
    toAccountId: Value(toAccountId),
    createdAt: Value(createdAt),
    updatedAt: Value(updatedAt),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
    fxCurrency: Value(fxCurrency),
    fxAmountMinor: Value(fxAmountMinor),
    nextDueDate: Value(nextDueDate),
    recurrenceEndDate: Value(recurrenceEndDate),
    templateOnly: Value(templateOnly),
  );

  /// Content fingerprint used to dedupe on Merge — deliberately not the id,
  /// which isn't stable across devices/reinstalls. [mappedCategoryId] is the
  /// *local* category id (post name-match), so fingerprints compare like for
  /// like even when the backup's own category ids don't match this device's.
  ///
  /// Includes [templateOnly]: a recurring series' template row is cloned
  /// from the real transaction that started it (same amount/date/category/
  /// note/paymentMethod, schema v22), so without this the two would collide
  /// on Merge — the incoming template silently dropped as a "duplicate" of
  /// the real row already present (or vice versa), losing one of them.
  String fingerprint({required int mappedCategoryId}) =>
      '$amountMinor|${date.toIso8601String()}|$mappedCategoryId|$note|$paymentMethod|$templateOnly';
}

class BackupBudget {
  const BackupBudget({
    required this.id,
    required this.categoryId,
    required this.amountMinor,
    required this.period,
    required this.monthKey,
    required this.externalId,
  });

  final int id;
  final int? categoryId;
  final int amountMinor;
  final BudgetPeriod period;
  final String monthKey;
  final String? externalId;

  factory BackupBudget.fromRow(BudgetRow row) => BackupBudget(
    id: row.id,
    categoryId: row.categoryId,
    amountMinor: row.amountMinor,
    period: row.period,
    monthKey: row.monthKey,
    externalId: row.externalId,
  );

  factory BackupBudget.fromJson(Map<String, dynamic> j) => BackupBudget(
    id: j['id'] as int,
    categoryId: j['categoryId'] as int?,
    amountMinor: j['amountMinor'] as int,
    period: BudgetPeriod.values.byName(j['period'] as String),
    // Older backups predate per-month budgets; treat them as the current month.
    monthKey: j['monthKey'] as String? ?? monthKeyFor(DateTime.now()),
    externalId: j['externalId'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'categoryId': categoryId,
    'amountMinor': amountMinor,
    'period': period.name,
    'monthKey': monthKey,
    'externalId': externalId,
  };

  /// Merge: new row, id auto-assigned; [mappedCategoryId] is null for the
  /// overall budget or the local category id the backup's slot resolved to.
  BudgetsCompanion toInsertCompanion({required int? mappedCategoryId}) =>
      BudgetsCompanion.insert(
        categoryId: Value(mappedCategoryId),
        amountMinor: amountMinor,
        period: Value(period),
        monthKey: monthKey,
        externalId: externalId == null
            ? const Value.absent()
            : Value(externalId),
      );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  BudgetsCompanion toReplaceCompanion() => BudgetsCompanion(
    id: Value(id),
    categoryId: Value(categoryId),
    amountMinor: Value(amountMinor),
    period: Value(period),
    monthKey: Value(monthKey),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );
}

/// A receipt photo (backup v7). [expenseId] is the BACKUP FILE's expense id
/// (matching [BackupExpense.id] within the same payload), never a local one —
/// same convention as [BackupExpense.tagId] — because Replace and Merge
/// resolve it to a local expense id differently: Replace reuses backup ids
/// verbatim so no remapping is needed, Merge maps it through the id assigned
/// to whichever expense it matched or inserted. See [BackupRepository].
class BackupReceipt {
  const BackupReceipt({required this.expenseId, required this.photoBase64});

  final int expenseId;
  final String photoBase64;

  factory BackupReceipt.fromJson(Map<String, dynamic> j) => BackupReceipt(
    expenseId: j['expenseId'] as int,
    photoBase64: j['photoBase64'] as String,
  );

  Map<String, dynamic> toJson() => {
    'expenseId': expenseId,
    'photoBase64': photoBase64,
  };
}

/// An income entry (backup v9). [accountId] is the BACKUP FILE's account id
/// (matching [BackupAccount.id] within the same payload), same convention
/// as [BackupExpense.accountId] — resolved to a local account id on Merge,
/// reused verbatim on Replace.
class BackupLedgerEntry {
  const BackupLedgerEntry({
    required this.id,
    required this.amountMinor,
    required this.date,
    required this.accountId,
    required this.sourceLabel,
    required this.note,
    required this.externalId,
    this.kind = LedgerEntryKind.income,
    this.counterAccountId,
    this.isRecurring = false,
    this.recurrence,
    this.nextDueDate,
    this.recurrenceEndDate,
    this.templateOnly = false,
    this.tagId,
  });

  final int id;
  final int amountMinor;
  final DateTime date;
  final int? accountId;
  final String? sourceLabel;
  final String? note;
  final String? externalId;

  /// Additive field (schema v16) — no backup version bump, same pattern as
  /// `openingBalanceMonth` on accounts: a pre-v16 file simply lacks the key,
  /// which reads as [LedgerEntryKind.income] — the only kind that existed
  /// before transfers did.
  final LedgerEntryKind kind;

  /// Destination account for a transfer (backup-file id, resolved the same
  /// way [accountId] is). Null for income.
  final int? counterAccountId;

  /// Recurring income (schema v21) — additive, no version bump, same
  /// pattern as `kind`. Only ever meaningful on an income row. A pre-v21
  /// file simply lacks these keys, all reading as false/null, matching
  /// every pre-v21 entry (none of which could recur).
  final bool isRecurring;
  final Recurrence? recurrence;
  final DateTime? nextDueDate;
  final DateTime? recurrenceEndDate;

  /// Income's twin of [BackupExpense.templateOnly] (schema v22) — additive,
  /// no version bump; a pre-v22 file lacks the key, absent = false.
  final bool templateOnly;

  /// The event this income came back for (backup v11, schema v24), as a
  /// backup-file tag id.
  final int? tagId;

  factory BackupLedgerEntry.fromRow(LedgerEntryRow row) => BackupLedgerEntry(
    id: row.id,
    amountMinor: row.amountMinor,
    date: row.date,
    accountId: row.accountId,
    sourceLabel: row.sourceLabel,
    note: row.note,
    externalId: row.externalId,
    kind: row.kind,
    counterAccountId: row.counterAccountId,
    isRecurring: row.isRecurring,
    recurrence: row.recurrence,
    nextDueDate: row.nextDueDate,
    recurrenceEndDate: row.recurrenceEndDate,
    templateOnly: row.templateOnly,
    tagId: row.tagId,
  );

  factory BackupLedgerEntry.fromJson(Map<String, dynamic> j) =>
      BackupLedgerEntry(
        id: j['id'] as int,
        amountMinor: j['amountMinor'] as int,
        date: DateTime.parse(j['date'] as String),
        accountId: j['accountId'] as int?,
        sourceLabel: j['sourceLabel'] as String?,
        note: j['note'] as String?,
        externalId: j['externalId'] as String?,
        // Pre-v16 files have no "kind" key; absent = income.
        kind: j['kind'] == null
            ? LedgerEntryKind.income
            : LedgerEntryKind.values.byName(j['kind'] as String),
        counterAccountId: j['counterAccountId'] as int?,
        // Pre-v21 files have no recurrence keys at all; absent = false/null.
        isRecurring: j['isRecurring'] as bool? ?? false,
        recurrence: j['recurrence'] == null
            ? null
            : Recurrence.values.byName(j['recurrence'] as String),
        nextDueDate: j['nextDueDate'] == null
            ? null
            : DateTime.parse(j['nextDueDate'] as String),
        recurrenceEndDate: j['recurrenceEndDate'] == null
            ? null
            : DateTime.parse(j['recurrenceEndDate'] as String),
        // Pre-v22 files have no "templateOnly" key; absent = false.
        templateOnly: j['templateOnly'] as bool? ?? false,
        tagId: j['tagId'] as int?,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'amountMinor': amountMinor,
    'date': date.toIso8601String(),
    'accountId': accountId,
    'sourceLabel': sourceLabel,
    'note': note,
    'externalId': externalId,
    'kind': kind.name,
    'counterAccountId': counterAccountId,
    'isRecurring': isRecurring,
    'recurrence': recurrence?.name,
    'nextDueDate': nextDueDate?.toIso8601String(),
    'recurrenceEndDate': recurrenceEndDate?.toIso8601String(),
    'templateOnly': templateOnly,
    'tagId': tagId,
  };

  /// Merge: new row, id auto-assigned. [mappedAccountId]/[mappedCounterAccountId]
  /// are the local account ids the backup's accountId/counterAccountId were
  /// resolved to (null if unassigned / not a transfer).
  LedgerEntriesCompanion toInsertCompanion({
    required int? mappedAccountId,
    int? mappedCounterAccountId,
    int? mappedTagId,
  }) => LedgerEntriesCompanion.insert(
    amountMinor: amountMinor,
    date: date,
    kind: Value(kind),
    accountId: Value(mappedAccountId),
    counterAccountId: Value(mappedCounterAccountId),
    tagId: Value(mappedTagId),
    sourceLabel: Value(sourceLabel),
    note: Value(note),
    isRecurring: Value(isRecurring),
    recurrence: Value(recurrence),
    nextDueDate: Value(nextDueDate),
    recurrenceEndDate: Value(recurrenceEndDate),
    templateOnly: Value(templateOnly),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  LedgerEntriesCompanion toReplaceCompanion() => LedgerEntriesCompanion(
    id: Value(id),
    amountMinor: Value(amountMinor),
    date: Value(date),
    kind: Value(kind),
    accountId: Value(accountId),
    counterAccountId: Value(counterAccountId),
    tagId: Value(tagId),
    sourceLabel: Value(sourceLabel),
    note: Value(note),
    isRecurring: Value(isRecurring),
    recurrence: Value(recurrence),
    nextDueDate: Value(nextDueDate),
    recurrenceEndDate: Value(recurrenceEndDate),
    templateOnly: Value(templateOnly),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );

  /// Content fingerprint used to dedupe on Merge for entries written before
  /// this field existed or by a backup file that predates it entirely —
  /// same role as [BackupExpense.fingerprint]. [mappedAccountId] and
  /// [mappedCounterAccountId] are *local* account ids, so fingerprints
  /// compare like for like even when the backup's own account ids don't
  /// match this device's.
  ///
  /// Includes [templateOnly] for the same reason [BackupExpense.fingerprint]
  /// does: a recurring template is cloned from the real income entry that
  /// started it, and without this the two would collide on Merge.
  String fingerprint({
    required int? mappedAccountId,
    int? mappedCounterAccountId,
  }) =>
      '${kind.name}|$amountMinor|${date.toIso8601String()}|'
      '$mappedAccountId|$mappedCounterAccountId|$sourceLabel|$note|$templateOnly';
}

/// A savings goal (backup v10, schema v17). No FK to any other table — the
/// simplest of these DTOs, same shape as [BackupTag] minus the color.
class BackupGoal {
  const BackupGoal({
    required this.id,
    required this.name,
    required this.targetMinor,
    required this.savedMinor,
    required this.isArchived,
    required this.externalId,
    this.startDate,
    this.endDate,
    this.toAccountId,
    this.repeats = false,
    this.achievedAt,
    this.outcome,
    this.carriedFromId,
  });

  final int id;
  final String name;
  final int targetMinor;
  final int savedMinor;
  final bool isArchived;
  final String? externalId;

  /// Backup v11 (schema v24): the goal's time frame and what became of it.
  /// All absent in older files, whose goals simply have none.
  /// [toAccountId] and [carriedFromId] are ids within the same file.
  final DateTime? startDate;
  final DateTime? endDate;
  final int? toAccountId;
  final bool repeats;
  final DateTime? achievedAt;
  final GoalOutcome? outcome;
  final int? carriedFromId;

  factory BackupGoal.fromRow(SavingsGoalRow row) => BackupGoal(
    id: row.id,
    name: row.name,
    targetMinor: row.targetMinor,
    savedMinor: row.savedMinor,
    isArchived: row.isArchived,
    externalId: row.externalId,
    startDate: row.startDate,
    endDate: row.endDate,
    toAccountId: row.toAccountId,
    repeats: row.repeats,
    achievedAt: row.achievedAt,
    outcome: row.outcome,
    carriedFromId: row.carriedFromId,
  );

  factory BackupGoal.fromJson(Map<String, dynamic> j) => BackupGoal(
    id: j['id'] as int,
    name: j['name'] as String,
    targetMinor: j['targetMinor'] as int,
    savedMinor: j['savedMinor'] as int,
    isArchived: j['isArchived'] as bool,
    externalId: j['externalId'] as String?,
    startDate: _date(j['startDate']),
    endDate: _date(j['endDate']),
    toAccountId: j['toAccountId'] as int?,
    repeats: j['repeats'] as bool? ?? false,
    achievedAt: _date(j['achievedAt']),
    outcome: j['outcome'] == null
        ? null
        : GoalOutcome.values.byName(j['outcome'] as String),
    carriedFromId: j['carriedFromId'] as int?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'targetMinor': targetMinor,
    'savedMinor': savedMinor,
    'isArchived': isArchived,
    'externalId': externalId,
    'startDate': startDate?.toIso8601String(),
    'endDate': endDate?.toIso8601String(),
    'toAccountId': toAccountId,
    'repeats': repeats,
    'achievedAt': achievedAt?.toIso8601String(),
    'outcome': outcome?.name,
    'carriedFromId': carriedFromId,
  };

  /// Merge: new row, id auto-assigned. Carries the backup's own saved
  /// progress along — a goal only exists on this merge path when it didn't
  /// already match one locally, so there's no local progress it could
  /// clobber.
  SavingsGoalsCompanion toInsertCompanion({
    int? mappedToAccountId,
    int? mappedCarriedFromId,
  }) => SavingsGoalsCompanion.insert(
    name: name,
    targetMinor: targetMinor,
    savedMinor: Value(savedMinor),
    isArchived: Value(isArchived),
    startDate: Value(startDate),
    endDate: Value(endDate),
    toAccountId: Value(mappedToAccountId),
    repeats: Value(repeats),
    achievedAt: Value(achievedAt),
    outcome: Value(outcome),
    carriedFromId: Value(mappedCarriedFromId),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  SavingsGoalsCompanion toReplaceCompanion() => SavingsGoalsCompanion(
    id: Value(id),
    name: Value(name),
    targetMinor: Value(targetMinor),
    savedMinor: Value(savedMinor),
    isArchived: Value(isArchived),
    startDate: Value(startDate),
    endDate: Value(endDate),
    toAccountId: Value(toAccountId),
    repeats: Value(repeats),
    achievedAt: Value(achievedAt),
    outcome: Value(outcome),
    carriedFromId: Value(carriedFromId),
    externalId: externalId == null
        ? const Value.absent()
        : Value(externalId),
  );
}

DateTime? _date(Object? json) =>
    json == null ? null : DateTime.parse(json as String);

/// How one account grows or is paid off by itself (backup v11, schema v24).
/// [accountId], [payFromAccountId] and [spendingCategoryId] are ids within
/// the same file.
class BackupPlan {
  const BackupPlan(this.row);

  final AccountPlanRow row;

  factory BackupPlan.fromJson(Map<String, dynamic> j) => BackupPlan(
    AccountPlanRow(
      id: j['id'] as int,
      accountId: j['accountId'] as int,
      kind: PlanKind.values.byName(j['kind'] as String),
      interestMode: InterestMode.values.byName(j['interestMode'] as String),
      rates: j['rates'] as String,
      everyMonths: j['everyMonths'] as int,
      interestDay: j['interestDay'] as int,
      nextInterestDate: _date(j['nextInterestDate']),
      interestFrom: _date(j['interestFrom']),
      startDate: DateTime.parse(j['startDate'] as String),
      startBalanceMinor: j['startBalanceMinor'] as int,
      periodsPosted: j['periodsPosted'] as int,
      yearBaseMinor: j['yearBaseMinor'] as int,
      paymentMinor: j['paymentMinor'] as int?,
      paymentDay: j['paymentDay'] as int,
      nextPaymentDate: _date(j['nextPaymentDate']),
      payFromAccountId: j['payFromAccountId'] as int?,
      autoPay: j['autoPay'] as bool,
      countAsSpending: j['countAsSpending'] as bool,
      spendingCategoryId: j['spendingCategoryId'] as int?,
      earnedBeforeMinor: j['earnedBeforeMinor'] as int,
      remindToUpdate: j['remindToUpdate'] as bool,
      estimateBps: j['estimateBps'] as int?,
      // Backup v12 (schema v25).
      paymentEveryMonths: j['paymentEveryMonths'] as int? ?? 1,
      paymentUntil: _date(j['paymentUntil']),
      maturesOn: _date(j['maturesOn']),
      maturesMinor: j['maturesMinor'] as int?,
      paidOutOn: _date(j['paidOutOn']),
      externalId: j['externalId'] as String?,
    ),
  );

  Map<String, dynamic> toJson() => {
    'id': row.id,
    'accountId': row.accountId,
    'kind': row.kind.name,
    'interestMode': row.interestMode.name,
    'rates': row.rates,
    'everyMonths': row.everyMonths,
    'interestDay': row.interestDay,
    'nextInterestDate': row.nextInterestDate?.toIso8601String(),
    'interestFrom': row.interestFrom?.toIso8601String(),
    'startDate': row.startDate.toIso8601String(),
    'startBalanceMinor': row.startBalanceMinor,
    'periodsPosted': row.periodsPosted,
    'yearBaseMinor': row.yearBaseMinor,
    'paymentMinor': row.paymentMinor,
    'paymentDay': row.paymentDay,
    'nextPaymentDate': row.nextPaymentDate?.toIso8601String(),
    'payFromAccountId': row.payFromAccountId,
    'autoPay': row.autoPay,
    'countAsSpending': row.countAsSpending,
    'spendingCategoryId': row.spendingCategoryId,
    'earnedBeforeMinor': row.earnedBeforeMinor,
    'remindToUpdate': row.remindToUpdate,
    'estimateBps': row.estimateBps,
    'paymentEveryMonths': row.paymentEveryMonths,
    'paymentUntil': row.paymentUntil?.toIso8601String(),
    'maturesOn': row.maturesOn?.toIso8601String(),
    'maturesMinor': row.maturesMinor,
    'paidOutOn': row.paidOutOn?.toIso8601String(),
    'externalId': row.externalId,
  };

  /// Merge: new row for an account that had no plan here.
  AccountPlansCompanion toInsertCompanion({
    required int mappedAccountId,
    required int? mappedPayFromAccountId,
    required int? mappedCategoryId,
  }) => row
      .copyWith(
        accountId: mappedAccountId,
        payFromAccountId: Value(mappedPayFromAccountId),
        spendingCategoryId: Value(mappedCategoryId),
      )
      .toCompanion(false)
      .copyWith(id: const Value.absent());

  /// Replace: tables are wiped first, so the original id is reused verbatim.
  AccountPlansCompanion toReplaceCompanion() => row.toCompanion(false);
}

class BackupSetting {
  const BackupSetting({required this.key, required this.value});

  final String key;
  final String? value;

  factory BackupSetting.fromRow(SettingRow row) =>
      BackupSetting(key: row.key, value: row.value);

  factory BackupSetting.fromJson(Map<String, dynamic> j) =>
      BackupSetting(key: j['key'] as String, value: j['value'] as String?);

  Map<String, dynamic> toJson() => {'key': key, 'value': value};

  SettingsCompanion toCompanion() =>
      SettingsCompanion.insert(key: key, value: Value(value));
}

/// The full exported dataset (`data` in the envelope). [exportedAt]/[counts]
/// are informational (drive the restore preview), not load-bearing for import.
class BackupPayload {
  const BackupPayload({
    required this.exportedAt,
    required this.categories,
    required this.expenses,
    required this.budgets,
    required this.settings,
    required this.tags,
    this.receipts = const [],
    this.accounts = const [],
    this.ledgerEntries = const [],
    this.savingsGoals = const [],
    this.plans = const [],
  });

  final DateTime exportedAt;
  final List<BackupCategory> categories;
  final List<BackupExpense> expenses;
  final List<BackupBudget> budgets;
  final List<BackupSetting> settings;
  final List<BackupTag> tags;
  final List<BackupReceipt> receipts;
  final List<BackupAccount> accounts;
  final List<BackupLedgerEntry> ledgerEntries;
  final List<BackupGoal> savingsGoals;
  final List<BackupPlan> plans;

  (DateTime, DateTime)? get expenseDateRange {
    if (expenses.isEmpty) return null;
    var min = expenses.first.date;
    var max = expenses.first.date;
    for (final e in expenses.skip(1)) {
      if (e.date.isBefore(min)) min = e.date;
      if (e.date.isAfter(max)) max = e.date;
    }
    return (min, max);
  }

  factory BackupPayload.fromJson(Map<String, dynamic> j) {
    final settings = (j['settings'] as List)
        .map((e) => BackupSetting.fromJson(e as Map<String, dynamic>))
        .toList();
    // Legacy v2 backups carried the photo in its own top-level key instead
    // of as an ordinary setting — fold it in so old exports still restore.
    final legacyPhoto = j['profilePhotoBase64'] as String?;
    if (legacyPhoto != null &&
        !settings.any(
          (s) => s.key == SettingsRepository.profilePhotoBase64Key,
        )) {
      settings.add(
        BackupSetting(
          key: SettingsRepository.profilePhotoBase64Key,
          value: legacyPhoto,
        ),
      );
    }

    return BackupPayload(
      exportedAt: DateTime.parse(j['exportedAt'] as String),
      categories: (j['categories'] as List)
          .map((e) => BackupCategory.fromJson(e as Map<String, dynamic>))
          .toList(),
      expenses: (j['expenses'] as List)
          .map((e) => BackupExpense.fromJson(e as Map<String, dynamic>))
          .toList(),
      budgets: (j['budgets'] as List)
          .map((e) => BackupBudget.fromJson(e as Map<String, dynamic>))
          .toList(),
      settings: settings,
      // Pre-trip-feature backups have no "tags" key at all.
      tags: j['tags'] == null
          ? const []
          : (j['tags'] as List)
                .map((e) => BackupTag.fromJson(e as Map<String, dynamic>))
                .toList(),
      // Pre-v7 backups have no "receipts" key at all.
      receipts: j['receipts'] == null
          ? const []
          : (j['receipts'] as List)
                .map((e) => BackupReceipt.fromJson(e as Map<String, dynamic>))
                .toList(),
      // Pre-v8 backups have no "accounts" key at all.
      accounts: j['accounts'] == null
          ? const []
          : (j['accounts'] as List)
                .map((e) => BackupAccount.fromJson(e as Map<String, dynamic>))
                .toList(),
      // Pre-v9 backups have no "ledgerEntries" key at all.
      ledgerEntries: j['ledgerEntries'] == null
          ? const []
          : (j['ledgerEntries'] as List)
                .map(
                  (e) =>
                      BackupLedgerEntry.fromJson(e as Map<String, dynamic>),
                )
                .toList(),
      // Pre-v10 backups have no "savingsGoals" key at all.
      savingsGoals: j['savingsGoals'] == null
          ? const []
          : (j['savingsGoals'] as List)
                .map((e) => BackupGoal.fromJson(e as Map<String, dynamic>))
                .toList(),
      // Pre-v11 backups have no "plans" key at all.
      plans: [
        for (final e in j['plans'] as List? ?? const [])
          BackupPlan.fromJson(e as Map<String, dynamic>),
      ],
    );
  }

  Map<String, dynamic> toJson() => {
    'exportedAt': exportedAt.toIso8601String(),
    'counts': {
      'expenses': expenses.length,
      'categories': categories.length,
      'budgets': budgets.length,
      'tags': tags.length,
    },
    'categories': categories.map((c) => c.toJson()).toList(),
    'expenses': expenses.map((e) => e.toJson()).toList(),
    'budgets': budgets.map((b) => b.toJson()).toList(),
    'settings': settings.map((s) => s.toJson()).toList(),
    'tags': tags.map((t) => t.toJson()).toList(),
    'receipts': receipts.map((r) => r.toJson()).toList(),
    'accounts': accounts.map((a) => a.toJson()).toList(),
    'ledgerEntries': ledgerEntries.map((l) => l.toJson()).toList(),
    'savingsGoals': savingsGoals.map((g) => g.toJson()).toList(),
    'plans': plans.map((p) => p.toJson()).toList(),
  };
}
