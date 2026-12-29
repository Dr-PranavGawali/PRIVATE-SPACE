import 'package:flutter_test/flutter_test.dart';
import 'package:quicktools/main.dart';

void main() {
  testWidgets('QuickTools app loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const QuickToolsApp());
    expect(find.text('QuickTools'), findsOneWidget);
  });
}
