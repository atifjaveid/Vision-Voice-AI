// Vision Voice AI - Widget Tests
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:visionvoiceai/main.dart';

void main() {
  testWidgets('Vision Voice AI splash screen smoke test',
      (WidgetTester tester) async {
    // Build the Vision Voice AI app and trigger a frame.
    await tester.pumpWidget(const VisionVoiceApp());

    // Verify the splash screen is shown initially.
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
