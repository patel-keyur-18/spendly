import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/db/providers.dart';
import '../../core/money/money.dart';

/// Savings goal CRUD (schema v17, time frames v24). Never hard-deleted from
/// the archived-only convention shared with categories/tags/accounts — a goal
/// you've stopped tracking still has a history worth keeping visible rather
/// than erased.
///
/// A goal is *reached* when enough is saved, and *achieved* once that money
/// was used ([achieve]). Carrying one on makes a new goal for the next
/// stretch, so every year's stays on record.
class GoalRepository {
  GoalRepository(this._db);
  final AppDatabase _db;

  Future<int> create({
    required String name,
    required Money target,
    DateTime? startDate,
    DateTime? endDate,
    int? toAccountId,
    bool repeats = false,
    int? carriedFromId,
  }) => _db
      .into(_db.savingsGoals)
      .insert(
        SavingsGoalsCompanion.insert(
          name: name,
          targetMinor: target.minor,
          startDate: Value(startDate),
          endDate: Value(endDate),
          toAccountId: Value(toAccountId),
          repeats: Value(repeats),
          carriedFromId: Value(carriedFromId),
        ),
      );

  Future<void> update(int id, {String? name, Money? target}) =>
      (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
        SavingsGoalsCompanion(
          name: name == null ? const Value.absent() : Value(name),
          targetMinor: target == null
              ? const Value.absent()
              : Value(target.minor),
        ),
      );

  /// When the goal is for, where its money goes, and whether it starts again.
  /// All of them are written, null included.
  Future<void> setPlan(
    int id, {
    required DateTime? startDate,
    required DateTime? endDate,
    required int? toAccountId,
    required bool repeats,
  }) => (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
    SavingsGoalsCompanion(
      startDate: Value(startDate),
      endDate: Value(endDate),
      toAccountId: Value(toAccountId),
      repeats: Value(repeats),
    ),
  );

  /// Adds [delta] to the goal's saved total — positive to contribute,
  /// negative to withdraw. Clamped at zero: a withdrawal larger than what's
  /// saved so far never takes the total negative.
  Future<void> adjustSaved(int id, Money delta) async {
    final row = await byId(id);
    if (row == null) return;
    final next = (row.savedMinor + delta.minor).clamp(0, 1 << 62);
    await (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
      SavingsGoalsCompanion(savedMinor: Value(next)),
    );
  }

  /// The money was used, so the goal is achieved. What was saved stays on it
  /// as the record of how much.
  ///
  /// With [from] and [to] the move is recorded as a transfer in the same
  /// step, so the goal and both balances can't disagree. One set to repeat
  /// starts again right away. Does nothing to a goal already achieved.
  Future<void> achieve(
    int id,
    GoalOutcome outcome,
    DateTime at, {
    int? from,
    int? to,
  }) => _db.transaction(() async {
    final goal = await byId(id);
    if (goal == null || goal.achievedAt != null) return;
    await (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
      SavingsGoalsCompanion(
        achievedAt: Value(at),
        outcome: Value(outcome),
        toAccountId: to == null ? const Value.absent() : Value(to),
      ),
    );
    if (from != null && to != null && from != to && goal.savedMinor > 0) {
      await _db
          .into(_db.ledgerEntries)
          .insert(
            LedgerEntriesCompanion.insert(
              amountMinor: goal.savedMinor,
              date: at,
              kind: const Value(LedgerEntryKind.transfer),
              accountId: Value(from),
              counterAccountId: Value(to),
              note: Value(goal.name),
            ),
          );
    }
    if (goal.repeats) await carryOn((await byId(id))!);
  });

  /// Back to reached but not used. A transfer recorded with it stays.
  Future<void> reopen(int id) =>
      (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
        const SavingsGoalsCompanion(
          achievedAt: Value(null),
          outcome: Value(null),
        ),
      );

  /// Starts the same goal again for the stretch after it, empty. Returns the
  /// one already carried on from it if there is one, so a second tap never
  /// makes two.
  Future<int> carryOn(SavingsGoalRow goal) => _db.transaction(() async {
    final existing =
        await (_db.select(_db.savingsGoals)..where(
              (t) =>
                  t.carriedFromId.equals(goal.id) & t.isArchived.equals(false),
            ))
            .get();
    if (existing.isNotEmpty) return existing.first.id;
    final next = nextStretch(goal.startDate, goal.endDate);
    return create(
      name: goal.name,
      target: Money.fromMinor(goal.targetMinor),
      startDate: next?.start,
      endDate: next?.end,
      toAccountId: goal.toAccountId,
      repeats: goal.repeats,
      carriedFromId: goal.id,
    );
  });

  /// More time for a goal that ran out of it: moves it to the next stretch
  /// with everything saved so far.
  Future<void> extend(SavingsGoalRow goal) async {
    final next = nextStretch(goal.startDate, goal.endDate);
    if (next == null) return;
    await (_db.update(
      _db.savingsGoals,
    )..where((t) => t.id.equals(goal.id))).write(
      SavingsGoalsCompanion(
        startDate: Value(next.start),
        endDate: Value(next.end),
      ),
    );
  }

  Future<void> setArchived(int id, bool archived) =>
      (_db.update(_db.savingsGoals)..where((t) => t.id.equals(id))).write(
        SavingsGoalsCompanion(isArchived: Value(archived)),
      );

  Future<void> delete(int id) =>
      (_db.delete(_db.savingsGoals)..where((t) => t.id.equals(id))).go();

  Future<SavingsGoalRow?> byId(int id) => (_db.select(
    _db.savingsGoals,
  )..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<List<SavingsGoalRow>> watchAll() {
    return (_db.select(
      _db.savingsGoals,
    )..orderBy([(t) => OrderingTerm(expression: t.createdAt)])).watch();
  }

  Stream<List<SavingsGoalRow>> watchActive() {
    return (_db.select(_db.savingsGoals)
          ..where((t) => t.isArchived.equals(false))
          ..orderBy([
            (t) => OrderingTerm(expression: t.createdAt),
            (t) => OrderingTerm(expression: t.id),
          ]))
        .watch();
  }
}

/// The stretch of the same number of months straight after this one. Null for
/// a goal without dates.
({DateTime start, DateTime end})? nextStretch(DateTime? start, DateTime? end) {
  if (start == null || end == null) return null;
  final months = monthsIn(start, end);
  return (
    start: DateTime(end.year, end.month + 1),
    end: DateTime(end.year, end.month + 1 + months, 0),
  );
}

/// Months from [start]'s to [end]'s, both counted.
int monthsIn(DateTime start, DateTime end) =>
    (end.year - start.year) * 12 + end.month - start.month + 1;

/// Where a goal stands.
enum GoalStage {
  /// Its first day hasn't come yet.
  coming,
  saving,

  /// Enough is saved; the money is waiting to be used.
  reached,

  /// Its last day passed before enough was saved.
  late,

  /// The money was used.
  achieved,
}

GoalStage goalStage(SavingsGoalRow g, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  if (g.achievedAt != null) return GoalStage.achieved;
  if (g.targetMinor > 0 && g.savedMinor >= g.targetMinor) {
    return GoalStage.reached;
  }
  if (g.startDate != null && g.startDate!.isAfter(today)) {
    return GoalStage.coming;
  }
  if (g.endDate != null && today.isAfter(g.endDate!)) return GoalStage.late;
  return GoalStage.saving;
}

/// Goals in the order they matter: what needs something first, then the ones
/// being saved for. An achieved one keeps its place until its own time is up,
/// then joins the ones before it.
({
  List<SavingsGoalRow> now,
  List<SavingsGoalRow> coming,
  List<SavingsGoalRow> earlier,
})
sortGoals(List<SavingsGoalRow> goals, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  bool current(SavingsGoalRow g) => g.endDate != null
      ? !day.isAfter(g.endDate!)
      : day
                .difference(
                  DateTime(
                    g.achievedAt!.year,
                    g.achievedAt!.month,
                    g.achievedAt!.day,
                  ),
                )
                .inDays <
            30;
  final now = <SavingsGoalRow>[], coming = <SavingsGoalRow>[];
  final earlier = <SavingsGoalRow>[];
  for (final g in goals) {
    final stage = goalStage(g, today);
    (stage == GoalStage.coming
            ? coming
            : stage == GoalStage.achieved && !current(g)
            ? earlier
            : now)
        .add(g);
  }
  int rank(SavingsGoalRow g) => switch (goalStage(g, today)) {
    GoalStage.reached => 0,
    GoalStage.late => 1,
    GoalStage.achieved => 2,
    _ => 3,
  };
  final order = {for (final (i, g) in now.indexed) g.id: i};
  now.sort((a, b) {
    final r = rank(a) - rank(b);
    return r != 0 ? r : order[a.id]! - order[b.id]!;
  });
  earlier.sort((a, b) => b.achievedAt!.compareTo(a.achievedAt!));
  return (now: now, coming: coming, earlier: earlier);
}

/// What to put aside each month to get there, this month included. Null
/// without a last day, or once it has passed.
Money? monthlyNeed(
  int leftMinor,
  DateTime? start,
  DateTime? end,
  DateTime now,
) {
  if (end == null || leftMinor <= 0) return null;
  final month = DateTime(now.year, now.month);
  final from = start != null && start.isAfter(month) ? start : month;
  final months = monthsIn(from, end);
  if (months <= 0) return null;
  // Whole rupees, rounded up: rounding down would leave it short.
  return Money.fromMinor((leftMinor / months / 100).ceil() * 100);
}

final goalRepositoryProvider = Provider<GoalRepository>(
  (ref) => GoalRepository(ref.watch(databaseProvider)),
);

final activeGoalsProvider = StreamProvider<List<SavingsGoalRow>>(
  (ref) => ref.watch(goalRepositoryProvider).watchActive(),
);
