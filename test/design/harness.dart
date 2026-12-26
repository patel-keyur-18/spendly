import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/db/database.dart';
import 'package:spendly/core/db/providers.dart';
import 'package:spendly/core/ui/ui.dart';

bool _fonts = false;

Future<void> loadAppFonts() async {
  // Tests draw shadows as solid blocks unless told otherwise.
  debugDisableShadows = false;
  if (_fonts) return;
  _fonts = true;
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
  for (final (family, path) in [
    ('Sora', 'assets/fonts/Sora.ttf'),
    ('Inter', 'assets/fonts/Inter.ttf'),
    (
      'MaterialIcons',
      '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ),
  ]) {
    final bytes = File(path).readAsBytesSync();
    final loader = FontLoader(family)
      ..addFont(Future.value(ByteData.sublistView(bytes)));
    await loader.load();
  }
}

final shotKey = GlobalKey();

Widget appFor(
  AppDatabase db,
  Widget home, {
  bool dark = false,
  bool calm = false,
  double textScale = 1,
  EdgeInsets padding = EdgeInsets.zero,
  List<dynamic> overrides = const [],
}) => ProviderScope(
  overrides: [databaseProvider.overrideWithValue(db), ...overrides.cast()],
  child: RepaintBoundary(
    key: shotKey,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: uiTheme(dark ? Brightness.dark : Brightness.light),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          disableAnimations: calm,
          padding: padding,
          viewPadding: padding,
          textScaler: TextScaler.linear(textScale),
        ),
        child: child!,
      ),
      home: home,
    ),
  ),
);

/// Lets Drift's real-async streams deliver, and runs animations out.
Future<void> settle(WidgetTester t, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 25)));
    await t.pump(const Duration(milliseconds: 60));
  }
  await t.pump(const Duration(milliseconds: 1500));
  await t.pump(const Duration(milliseconds: 1500));
}

/// Unmounts and lets Drift's stream-closing timers fire, so the test ends
/// without pending timers.
Future<void> finish(WidgetTester t, AppDatabase db) async {
  await t.pumpWidget(const SizedBox());
  await t.pump(const Duration(seconds: 6));
  await t.runAsync(db.close);
}

Future<void> shoot(WidgetTester t, String path, {double ratio = 2}) async {
  final box =
      shotKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final image = await box.toImage(pixelRatio: ratio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    File(path)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
}
