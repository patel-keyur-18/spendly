import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/accounts/account_repository.dart';
import 'package:spendly/features/backup/backup_format.dart';
import 'package:spendly/features/backup/backup_repository.dart';
import 'package:spendly/features/goals/goal_repository.dart';

void main() {
  late AppDatabase db;
  late GoalRepository goals;
  late int salary, nps;
  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    goals = GoalRepository(db);
    final accounts = AccountRepository(db);
    salary = await accounts.create(name: 'Salary', type: AccountType.bank);
    nps = await accounts.create(name: 'NPS', type: AccountType.custom);
  });
  tearDown(() => db.close());

  final april = DateTime(2026, 4), march = DateTime(2027, 3, 31);
  final now = DateTime(2026, 12, 23, 10);

  Future<SavingsGoalRow> make({int saved = 50000, bool repeats = false}) async {
    final id = await goals.create(
      name: 'NPS',
      target: Money.parse('50000'),
      startDate: april,
      endDate: march,
      toAccountId: nps,
      repeats: repeats,
    );
    await goals.adjustSaved(id, Money.parse('$saved'));
    return (await goals.byId(id))!;
  }

  test('from saving, to reached, to achieved', () async {
    var g = await make(saved: 20000);
    expect(goalStage(g, now), GoalStage.saving);
    expect(goalStage(g, DateTime(2026, 3, 31)), GoalStage.coming);
    expect(goalStage(g, DateTime(2027, 3, 31, 23)), GoalStage.saving);
    expect(goalStage(g, DateTime(2027, 4)), GoalStage.late);
    await goals.adjustSaved(g.id, Money.parse('30000'));
    g = (await goals.byId(g.id))!;
    expect(goalStage(g, now), GoalStage.reached);
    // Enough saved is never "late", however long it waits to be used.
    expect(goalStage(g, DateTime(2028)), GoalStage.reached);
    await goals.achieve(g.id, GoalOutcome.spent, now);
    g = (await goals.byId(g.id))!;
    expect(goalStage(g, now), GoalStage.achieved);
    expect(g.savedMinor, 5000000, reason: 'kept as the record');
  });

  test('moving the money records one transfer, only once', () async {
    final g = await make();
    await goals.achieve(g.id, GoalOutcome.moved, now, from: salary, to: nps);
    await goals.achieve(g.id, GoalOutcome.moved, now, from: salary, to: nps);
    final t = (await db.select(db.ledgerEntries).get()).single;
    expect(t.kind, LedgerEntryKind.transfer);
    expect(
      (t.accountId, t.counterAccountId, t.amountMinor),
      (salary, nps, 5000000),
    );
  });

  test('already moved elsewhere: achieved with no second transfer', () async {
    final g = await make();
    await goals.achieve(g.id, GoalOutcome.moved, now, to: nps);
    expect(await db.select(db.ledgerEntries).get(), isEmpty);
  });

  test(
    'carrying on makes next year’s once, empty, on the same terms',
    () async {
      final g = await make();
      await goals.achieve(g.id, GoalOutcome.moved, now, to: nps);
      final done = (await goals.byId(g.id))!;
      final id = await goals.carryOn(done);
      expect(await goals.carryOn(done), id);
      final next = (await goals.byId(id))!;
      expect(
        (next.startDate, next.endDate),
        (DateTime(2027, 4), DateTime(2028, 3, 31)),
      );
      expect((next.savedMinor, next.targetMinor), (0, 5000000));
      expect((next.toAccountId, next.carriedFromId), (nps, g.id));
      expect(goalStage(next, now), GoalStage.coming);
    },
  );

  test(
    'one that repeats starts again by itself; one that does not, waits',
    () async {
      final a = await make(repeats: true);
      await goals.achieve(a.id, GoalOutcome.spent, now);
      expect(await db.select(db.savingsGoals).get(), hasLength(2));
      final b = await make();
      await goals.achieve(b.id, GoalOutcome.spent, now);
      expect(await db.select(db.savingsGoals).get(), hasLength(3));
    },
  );

  test('more time keeps what was saved, a year at a time', () async {
    var g = await make(saved: 42000);
    await goals.extend(g);
    g = (await goals.byId(g.id))!;
    expect(
      (g.startDate, g.endDate),
      (DateTime(2027, 4), DateTime(2028, 3, 31)),
    );
    await goals.extend(g);
    g = (await goals.byId(g.id))!;
    expect(g.endDate, DateTime(2029, 3, 31));
    expect(g.savedMinor, 4200000);
  });

  test('stretches of any length follow on', () {
    expect(nextStretch(DateTime(2026, 11), DateTime(2027, 1, 31)), (
      start: DateTime(2027, 2),
      end: DateTime(2027, 4, 30),
    ));
    expect(nextStretch(null, null), isNull);
  });

  test('what to put aside each month counts this month and rounds up', () {
    int? need(int left, DateTime? s, DateTime? e) =>
        monthlyNeed(left, s, e, now)?.minor;
    expect(need(5000000, april, march), 1250000);
    expect(need(8000000, DateTime(2026), DateTime(2027, 6, 30)), 1142900);
    // Not begun: only its own months count.
    expect(need(1200000, DateTime(2027, 4), DateTime(2028, 3, 31)), 100000);
    expect(need(5000000, april, null), isNull);
    expect(need(0, april, march), isNull);
    expect(need(5000000, april, DateTime(2026, 11, 30)), isNull);
  });

  test(
    'a backup keeps time frames, outcomes and which one follows which',
    () async {
      final g = await make(repeats: true);
      await goals.achieve(g.id, GoalOutcome.moved, now, from: salary, to: nps);
      final file = await encodeEnvelope(await BackupRepository(db).exportAll());
      final other = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(other.close);
      final there = GoalRepository(other);
      await there.create(name: 'Laptop', target: Money.parse('80000'));
      for (var i = 0; i < 2; i++) {
        await BackupRepository(other).mergeAll(await decodePayload(file));
        final rows = await other.select(other.savingsGoals).get();
        expect(rows, hasLength(3));
        final old = rows.singleWhere((r) => r.achievedAt != null);
        final next = rows.singleWhere((r) => r.carriedFromId != null);
        expect(next.carriedFromId, old.id);
        expect(old.outcome, GoalOutcome.moved);
        expect(old.endDate, march);
        final to = await AccountRepository(other).byId(old.toAccountId!);
        expect(to!.name, 'NPS');
      }
    },
  );
}
