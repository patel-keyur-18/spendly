import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/platforms/macos/macos_sidebar.dart';
import 'package:spendly/platforms/macos/macos_tab.dart';
import 'package:spendly/platforms/macos/screens/macos_goals_screen.dart';
import 'package:spendly/platforms/macos/screens/macos_sync_screen.dart';
import 'package:spendly/platforms/macos/widgets/macos_treemap.dart';
import 'package:flutter/material.dart' show Icons;

void main() {
  group('splitByShare', () {
    const bounds = Rect.fromLTWH(0, 0, 570, 420);
    double area(Rect r) => r.width * r.height;

    test('gives each its share of the space, without overlaps', () {
      const shares = [7260, 5900, 4815, 4115, 2180, 1020];
      final sum = shares.reduce((a, b) => a + b);
      final places = splitByShare(shares, bounds);
      expect(places, hasLength(6));
      for (final (i, r) in places.indexed) {
        expect(area(r) / area(bounds), closeTo(shares[i] / sum, 0.001));
        for (final other in places.skip(i + 1)) {
          final both = r.intersect(other);
          expect(both.width > 0.01 && both.height > 0.01, isFalse);
        }
      }
    });

    test('copes with one, none, and nothing at all', () {
      expect(splitByShare(const [5], bounds), [bounds]);
      expect(splitByShare(const [], bounds), isEmpty);
      expect(splitByShare(const [0, 0], bounds), hasLength(2));
    });
  });

  test('sidebar items never meet in the smallest window', () {
    const height = 640 - MacosSidebar.inset * 2;
    final tops = [
      for (final t in MacosTab.values) MacosSidebar.topOf(t, height),
    ];
    for (var i = 1; i < tops.length; i++) {
      expect(
        tops[i] - tops[i - 1],
        greaterThanOrEqualTo(MacosSidebar.itemHeight),
      );
    }
    expect(tops.last + MacosSidebar.itemHeight, lessThan(height - 40));
  });

  test('file sizes', () {
    expect(sizeLabel(900), '900 bytes');
    expect(sizeLabel(184320), '180 KB');
    expect(sizeLabel(3 * 1024 * 1024), '3.0 MB');
  });

  test('goals get an icon from their name', () {
    expect(goalIcon('Emergency fund'), Icons.shield_rounded);
    expect(goalIcon('New laptop'), Icons.laptop_mac_rounded);
    expect(goalIcon('NPS for this year'), Icons.flag_rounded);
  });
}
