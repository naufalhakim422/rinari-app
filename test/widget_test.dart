import 'package:flutter_test/flutter_test.dart';
import 'package:rinari_app/main.dart';

void main() {
  testWidgets('RinariApp smoke test verifies root widget mounts', (WidgetTester tester) async {
    // Build RINARI application and trigger a frame.
    await tester.pumpWidget(const RinariApp());

    // Verify that the root RinariApp widget mounts successfully.
    expect(find.byType(RinariApp), findsOneWidget);
  });
}
