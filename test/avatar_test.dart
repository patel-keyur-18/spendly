import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/features/profile/avatar.dart';

void main() {
  group('initialsFor', () {
    test('single word takes its first grapheme', () {
      expect(initialsFor('Ada'), 'A');
    });

    test('multi-word name takes first + last word initials', () {
      expect(initialsFor('Aditi Sharma'), 'AS');
      expect(initialsFor('  Mary   Jane   Watson  '), 'MW');
    });

    test('blank/whitespace-only name resolves to empty, never throws', () {
      expect(initialsFor(''), '');
      expect(initialsFor('   '), '');
    });

    test('emoji/special-character name never throws and is non-empty', () {
      expect(() => initialsFor('🐶 Rex'), returnsNormally);
      expect(initialsFor('🐶 Rex').isNotEmpty, isTrue);
      expect(() => initialsFor('🐶🐱'), returnsNormally);
      expect(initialsFor('🐶🐱').isNotEmpty, isTrue);
    });
  });

  group('avatarColorAt', () {
    test('index 0 is the default colour', () {
      expect(avatarColorAt(null), avatarColorAt(0));
    });

    test(
      'there are still 5 presets, so every stored index keeps a meaning',
      () {
        expect(avatarColors, hasLength(5));
        expect(avatarColors.toSet(), hasLength(5));
      },
    );

    test('out-of-range index clamps instead of throwing', () {
      expect(avatarColorAt(999), avatarColors.last);
      expect(avatarColorAt(-5), avatarColors.first);
    });
  });
}
