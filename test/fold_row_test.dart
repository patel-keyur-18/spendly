import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/ui/ui.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';

/// The rule behind every row that folds into "More" instead of running off
/// the screen.
void main() {
  group('fitCount', () {
    test('everything stays when it fits, with no room kept for More', () {
      expect(fitCount([50, 50, 50], 166, gap: 8, moreWidth: 60), 3);
    });

    test('one pixel short folds, and leaves room for More', () {
      // 50 + 8 + 50 + 8 + 60 = 176 needs more than 165, so only one stays.
      expect(fitCount([50, 50, 50], 165, gap: 8, moreWidth: 60), 1);
    });

    test('never overflows: shown items plus More always fit', () {
      final widths = [84.0, 78.0, 118.0, 116.0, 92.0, 134.0];
      for (var w = 70.0; w < 700; w += 7) {
        final n = fitCount(widths, w, gap: 8, moreWidth: 60);
        final used =
            widths.take(n).fold(0.0, (a, b) => a + b) + 8 * (n > 0 ? n - 1 : 0);
        final more = n < widths.length ? 60 + (n > 0 ? 8 : 0) : 0;
        expect(n == 0 || used + more <= w, isTrue, reason: 'width $w');
      }
    });

    test('an empty row needs nothing', () {
      expect(fitCount([], 100, gap: 8, moreWidth: 60), 0);
    });
  });

  group('foldAround', () {
    const all = ['a', 'b', 'c', 'd', 'e', 'f'];

    test('a visible choice leaves the row as it is', () {
      expect(foldAround(all, 'b', max: 4), ['a', 'b', 'c', 'd']);
    });

    test('a choice made in the popup takes the last place', () {
      expect(foldAround(all, 'f', max: 4), ['a', 'b', 'c', 'f']);
    });

    test('a value no longer offered still shows as chosen', () {
      expect(foldAround(all, 'z', max: 4), ['a', 'b', 'c', 'z']);
      expect(foldAround(['a', 'b'], 'z', max: 4), ['a', 'b', 'z']);
    });
  });

  group('shareWidth', () {
    test('spare room is shared evenly', () {
      expect(shareWidth([50, 70], 140), [60, 80]);
    });

    test('when tight, only the widest gives way', () {
      final w = shareWidth([60, 200, 70], 230);
      expect(w[0], 60);
      expect(w[2], 70);
      expect(w[1], closeTo(100, 0.5));
    });

    test('never exceeds what is available', () {
      final w = shareWidth([120, 200, 170, 90], 300);
      expect(w.reduce((a, b) => a + b), lessThanOrEqualTo(300.001));
    });
  });
}
