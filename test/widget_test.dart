import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:private_space/main.dart';

void main() {
  testWidgets('QuickTools app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const QuickToolsApp());
    expect(find.text('QuickTools'), findsOneWidget);
  });
}
