import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'mac_harness.dart';

// Temporary: writes the sample data to a file for the preview build.
void main() {
  test('seed', () async {
    final out = Platform.environment['SEED_OUT'];
    if (out == null) return;
    final db = await macDatabase(DateTime.now(), busy: true);
    await db.customStatement("VACUUM INTO '$out'");
    await db.close();
  });
}
