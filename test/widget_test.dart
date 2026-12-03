import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:midterm/main.dart';

void main() {
  testWidgets('Smart Landmarks app smoke test', (WidgetTester tester) async {
    // Build our app and trigger frames.
    await tester.pumpWidget(const SmartLandmarksApp());
    // Advance time past the 1.8s splash timer
    await tester.pump(const Duration(milliseconds: 1850));
    await tester.pump(const Duration(milliseconds: 600));

    // Verify that app bar title exists
    expect(find.text('Smart Landmarks'), findsOneWidget);

    // Verify bottom navigation destinations exist
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Landmarks'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);

    // Tap on Landmarks tab
    await tester.tap(find.text('Landmarks'));
    await tester.pump(const Duration(milliseconds: 500));

    // Verify search field is present
    expect(find.byType(TextField), findsOneWidget);
  });
}
