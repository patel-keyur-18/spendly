import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/features/expenses/quick_add_screen.dart';

void main() {
  final now = DateTime(2026, 7, 24, 15, 30);

  test('today is the last day, two years ago the first', () {
    expect(backdatePickerBounds(now), (
      DateTime(2024, 7, 24),
      DateTime(2026, 7, 24),
    ));
  });

  test('a leap day still has a first day', () {
    expect(backdatePickerBounds(DateTime(2028, 2, 29)).$1, DateTime(2026, 3));
  });

  test('an expense outside them stretches them to its own day', () {
    expect(
      backdatePickerBounds(now, selected: DateTime(2021, 1, 5, 9, 1)).$1,
      DateTime(2021, 1, 5),
    );
    expect(
      backdatePickerBounds(now, selected: DateTime(2026, 8, 1, 9)).$2,
      DateTime(2026, 8),
    );
    expect(
      backdatePickerBounds(now, selected: DateTime(2025, 1, 5)),
      backdatePickerBounds(now),
    );
  });
}
