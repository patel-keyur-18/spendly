import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/money/money.dart';
import 'package:spendly/features/ledger/ledger_repository.dart';
import 'package:spendly/features/tags/tag_look.dart';
import 'package:spendly/features/tags/tag_repository.dart';

void main() {
  late AppDatabase db;
  late TagRepository tags;
  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    tags = TagRepository(db);
  });
  tearDown(() => db.close());

  Future<TagRow> event(
    String name, {
    DateTime? from,
    DateTime? to,
    bool autoTag = true,
    String? icon,
  }) async => (await tags.byId(
    await tags.create(
      name: name,
      colorValue: 1,
      tripStartDate: from,
      tripEndDate: to,
      autoTag: autoTag,
      icon: icon,
    ),
  ))!;

  final dec2 = DateTime(2026, 12, 2);

  test(
    'an event with no last day keeps collecting until it is finished',
    () async {
      final e = await event('Hospital', from: dec2);
      expect(TagRepository.covers(e, DateTime(2026, 12, 1, 23)), isFalse);
      expect(TagRepository.covers(e, dec2), isTrue);
      expect(TagRepository.covers(e, DateTime(2027, 6)), isTrue);
      await tags.setTripDates(e.id, dec2, DateTime(2026, 12, 23));
      final done = (await tags.byId(e.id))!;
      expect(TagRepository.covers(done, DateTime(2026, 12, 23, 22)), isTrue);
      expect(TagRepository.covers(done, DateTime(2026, 12, 24)), isFalse);
    },
  );

  test('one that does not collect by date never takes an expense', () async {
    await event('Hospital', from: dec2, autoTag: false);
    expect(await tags.tripForDate(DateTime(2026, 12, 10)), isNull);
  });

  test('only two collecting events clash; an open one clashes with anything '
      'after it began', () async {
    final open = await event('Hospital', from: dec2);
    Future<String?> clash(DateTime a, DateTime? b) async =>
        (await tags.overlapping(null, a, b))?.name;
    expect(await clash(DateTime(2027, 3), DateTime(2027, 3, 5)), 'Hospital');
    expect(await clash(DateTime(2026, 11), DateTime(2026, 11, 30)), isNull);
    expect(await clash(DateTime(2026, 11), null), 'Hospital');
    expect(await tags.overlapping(open.id, dec2, null), isNull);
    await tags.setDetails(
      open.id,
      icon: null,
      limitMinor: null,
      autoTag: false,
    );
    expect(await clash(DateTime(2027, 3), DateTime(2027, 3, 5)), isNull);
  });

  test('happening now, or finished', () async {
    final now = DateTime(2026, 12, 23);
    final open = await event('A', from: dec2);
    final past = await event('B', from: dec2, to: DateTime(2026, 12, 22));
    final today = await event('C', from: dec2, to: now);
    expect(eventIsOn(open, now), isTrue);
    expect(eventIsOn(past, now), isFalse);
    expect(eventIsOn(today, now), isTrue);
    // One made without dates is on while it is being used.
    final loose = (await event('D')).copyWith(createdAt: DateTime(2026));
    expect(eventIsOn(loose, now), isFalse);
    expect(eventIsOn(loose, now, lastExpense: DateTime(2026, 12, 20)), isTrue);
  });

  test('the chosen icon wins; older events keep a sensible guess', () async {
    expect(eventEmoji(await event('Goa', icon: '🏥')), '🏥');
    expect(eventEmoji(await event('Goa')), '🏖️');
    expect(eventEmoji(await event('Papa hospital')), '🏥');
    expect(eventEmoji(await event('Office')), '🧳');
  });

  test('deleting an event keeps the money that came back', () async {
    final e = await event('Hospital', from: dec2);
    final ledger = LedgerRepository(db);
    final id = await ledger.addIncome(
      amount: Money.parse('120000'),
      date: dec2,
      sourceLabel: 'Insurance paid back',
      tagId: e.id,
    );
    expect(await ledger.watchForTag(e.id).first, hasLength(1));
    await tags.delete(e.id);
    final kept = (await ledger.byId(id))!;
    expect((kept.amountMinor, kept.tagId), (12000000, null));
  });
}
