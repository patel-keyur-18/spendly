import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/features/plans/plan_math.dart';

void main() {
  const lakh = 10000000; // ₹1,00,000 in paise

  group('loans', () {
    test('₹10,00,000 at 7.9% over 5 years, as drawn', () {
      final emi = emiFor(10 * lakh, 790, 60);
      expect(emi, 2022900);
      final floating = projectLoan(
        owed: 10 * lakh,
        bps: 790,
        mode: InterestMode.floating,
        payment: emi,
        firstDue: DateTime(2026, 7, 5),
        day: 5,
      );
      expect(floating.length, 60);
      expect(floating.first.interest, 658300);
      expect(floating.first.left, 98635400);
      expect(floating[5].left, 91676500);
      expect(floating.last.left, 0);
      expect(floating.last.date, DateTime(2031, 6, 5));
      expect(floating.last.interestSoFar, 21370500);
    });

    test('fixed for the year: the same interest for 12 months, then again', () {
      final months = projectLoan(
        owed: 10 * lakh,
        bps: 790,
        mode: InterestMode.fixedYear,
        payment: 2022900,
        firstDue: DateTime(2026, 7, 5),
        day: 5,
      );
      expect(months.take(12).map((m) => m.interest).toSet(), {658300});
      expect(months[12].interest, lessThan(658300));
      expect(months[12].interest, monthInterest(months[11].left, 790));
      expect(months.length, 63);
      expect(months.last.interestSoFar, 25581600);
    });

    test('a year already under way keeps its fixed amount', () {
      final rest = projectLoan(
        owed: 91676500,
        bps: 790,
        mode: InterestMode.fixedYear,
        payment: 2022900,
        firstDue: DateTime(2027, 1, 5),
        day: 5,
        periodsPosted: 6,
        yearBase: 10 * lakh,
      );
      expect(rest.take(6).map((m) => m.interest).toSet(), {658300});
      expect(rest[6].interest, isNot(658300));
    });

    test('no interest means the principal split evenly', () {
      expect(emiFor(12000000, 0, 12), 1000000);
    });

    test('an EMI below the interest never clears the loan', () {
      expect(neverEnds(owed: 10 * lakh, bps: 790, payment: 600000), isTrue);
      expect(
        projectLoan(
          owed: 10 * lakh,
          bps: 790,
          mode: InterestMode.floating,
          payment: 600000,
          firstDue: DateTime(2026, 7, 5),
          day: 5,
        ),
        isEmpty,
      );
    });
  });

  group('days', () {
    test('the 31st holds to the end of a short month and comes back', () {
      expect(onDay(DateTime(2026, 1), 31, 1), DateTime(2026, 2, 28));
      expect(onDay(DateTime(2026, 1), 31, 2), DateTime(2026, 3, 31));
      expect(onDay(DateTime(2026, 11), 5, 2), DateTime(2027, 1, 5));
    });

    test('the next day is always after today', () {
      expect(nextOnDay(DateTime(2026, 12, 23), 5), DateTime(2027, 1, 5));
      expect(nextOnDay(DateTime(2026, 12, 5), 5), DateTime(2027, 1, 5));
      expect(nextOnDay(DateTime(2026, 12, 4, 18), 5), DateTime(2026, 12, 5));
    });

    test('credit days: month end, quarter end, 31 March', () {
      final d = DateTime(2026, 12, 23);
      expect(nextCredit(d, every: 1, day: 31), DateTime(2026, 12, 31));
      expect(nextCredit(d, every: 3, day: 31), DateTime(2026, 12, 31));
      expect(
        nextCredit(DateTime(2026, 12, 31), every: 3, day: 31),
        DateTime(2027, 3, 31),
      );
      expect(nextCredit(d, every: 12, day: 31), DateTime(2027, 3, 31));
      expect(
        nextCredit(DateTime(2027, 3, 31), every: 12, day: 31),
        DateTime(2028, 3, 31),
      );
    });
  });

  group('steady interest', () {
    // The PPF on the drawing: ₹2,38,111 in April, ₹12,500 on the 5th.
    final moves = [
      for (var k = 0; k < 9; k++)
        (date: DateTime(2026, 4 + k, 5, 9), delta: 1250000),
    ];
    final rates = [(from: DateTime(2026, 4), bps: 710)];

    test('builds up month by month, as drawn', () {
      final now = DateTime(2026, 12, 23);
      final built = steadyInterest(
        opening: 23811100,
        moves: moves,
        rates: rates,
        from: DateTime(2026, 4),
        until: now,
      );
      expect(rupeesOfInterest(built), 1600800); // ₹16,007.54
      expect(
        expectedInterest(
          opening: 23811100,
          moves: moves,
          rates: rates,
          from: DateTime(2026, 4),
          now: now,
          due: DateTime(2027, 3, 31),
          deposit: 1250000,
        ),
        2267500,
      );
    });

    test('money added after the 5th waits until next month', () {
      int on(int day) => rupeesOfInterest(
        steadyInterest(
          opening: lakh,
          moves: [(date: DateTime(2026, 4, day), delta: 10 * lakh)],
          rates: rates,
          from: DateTime(2026, 4),
          until: DateTime(2026, 4, 30),
        ),
      );
      expect(on(6), monthInterest(lakh, 710));
      expect(on(5), monthInterest(11 * lakh, 710));
    });

    test('money taken out mid-month earns nothing that month', () {
      expect(
        lowestBetween(
          5 * lakh,
          [
            (date: DateTime(2026, 4, 10), delta: -2 * lakh),
            (date: DateTime(2026, 4, 20), delta: 2 * lakh),
          ],
          DateTime(2026, 4, 5),
          DateTime(2026, 4, 30),
        ),
        3 * lakh,
      );
    });

    test('a new rate leaves earlier months alone', () {
      final changed = withRate(rates, DateTime(2026, 10), 700);
      expect(rateOn(changed, DateTime(2026, 9, 30)), 710);
      expect(rateOn(changed, DateTime(2026, 10, 1)), 700);
      expect(parseRates(formatRates(changed)), changed);
      final both = steadyInterest(
        opening: lakh,
        moves: const [],
        rates: changed,
        from: DateTime(2026, 4),
        until: DateTime(2027, 3, 31),
      );
      expect(both, lakh * 710 * 6 + lakh * 700 * 6);
    });
  });

  test('an estimate grows with the days and never before the start', () {
    final from = DateTime(2026, 12, 1);
    expect(estimateOf(18650000, 1000, from, from), 18650000);
    expect(
      estimateOf(18650000, 1000, from, DateTime(2027, 12, 1)),
      closeTo(20515000, 100),
    );
  });
}
