import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../lib/main.dart';

void main() {
  testWidgets('Registration Wizard direct launch test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      const AcademyApp(),
    );

    // Verify that the title of the Academy is loaded.
    expect(find.text('زيرو وان أكاديمي'), findsWidgets);
    expect(find.text('التسجيل المبدئي'), findsOneWidget);
  });
}
