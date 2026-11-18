import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:rinari_app/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  testWidgets('RinariApp smoke test verifies root widget mounts', (WidgetTester tester) async {
    // Build RINARI application and trigger a frame.
    await tester.pumpWidget(const RinariApp());

    // Verify that the root RinariApp widget mounts successfully.
    expect(find.byType(RinariApp), findsOneWidget);
  });
}
