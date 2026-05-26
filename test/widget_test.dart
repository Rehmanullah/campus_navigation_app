import 'package:flutter_test/flutter_test.dart';
import 'package:campus_navigation_app/main.dart';

void main() {
  testWidgets('Campus Navigator smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const CampusApp());

    // Verify that the app title is present.
    expect(find.text('Campus Navigator'), findsOneWidget);
  });
}
