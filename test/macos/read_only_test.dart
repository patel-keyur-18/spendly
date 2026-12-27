import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The Mac app only shows things. Writing is kept to one file, and none of the
/// phone's forms or its tappable rows may find their way in.
void main() {
  final files = Directory('lib/platforms/macos')
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.dart'))
      .toList();
  String name(File f) => f.uri.pathSegments.last;

  test('nothing opens a form or changes the data', () {
    final banned = RegExp(
      r'\b(ExpenseTile|LedgerTile|PlanHistory|AddInterestRow|PastInvite|'
      r'show\w*EditSheet|showTransfer\w*|showIncome\w*Sheet|openQuickAdd\w*|'
      r'openPlanSetup|payLoan|confirmUiDelete|planCatchUpProvider|'
      r'planRepositoryProvider)\b',
    );
    for (final f in files) {
      expect(banned.stringMatch(f.readAsStringSync()), isNull, reason: f.path);
    }
  });

  test('only the sync takes in a backup, and only settings are saved', () {
    for (final f in files) {
      final text = f.readAsStringSync();
      if (name(f) != 'macos_sync.dart') {
        expect(text, isNot(contains('executeRestore')), reason: f.path);
        expect(text, isNot(contains('backupRepositoryProvider')));
      }
      if (!{'macos_sync.dart', 'macos_state.dart'}.contains(name(f))) {
        expect(text, isNot(contains('.set(SettingsRepository')));
        expect(text, isNot(contains('settingsRepositoryProvider')));
      }
      expect(text, isNot(contains('databaseProvider)')), reason: f.path);
    }
  });

  test("Flutter's own dialog is used somewhere", () {
    // Without it a Mac release can't be built; see `macos_menu_bar.dart`.
    expect(
      files.any((f) => f.readAsStringSync().contains('showDialog<')),
      isTrue,
    );
  });

  test('no scope sits around the one that brings the Mac database', () {
    // Providers built on the database would live in the outer one, and open
    // the phone's default file in ~/Documents.
    expect(
      File('lib/main.dart').readAsStringSync(),
      contains('runApp(const MacosSpendlyApp());'),
    );
  });
}
