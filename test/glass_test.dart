import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendly/core/theme/app_theme.dart';
import 'package:spendly/core/widgets/glass.dart';

void main() {
  testWidgets('GlassSurface blurs what is behind it', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: const GlassSurface(
          borderRadius: BorderRadius.all(Radius.circular(20)),
          child: SizedBox(height: 100, child: Text('content')),
        ),
      ),
    );
    expect(find.text('content'), findsOneWidget);
    expect(find.byType(BackdropFilter), findsWidgets);
  });
}
