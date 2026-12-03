import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shard2/main.dart';

void main() {
  testWidgets('ShardApp smoke test', (WidgetTester tester) async {
    // Mock SharedPreferences values prior to pumping to prevent missing plugin exceptions
    SharedPreferences.setMockInitialValues({});

    // Build our app and trigger a frame.
    await tester.pumpWidget(const ShardApp());

    // Pump frames to allow asynchronous initialization and route transition to complete
    await tester.pump(const Duration(milliseconds: 300));

    // Verify that the splash screen title 'Shard' is found on the active canvas
    expect(find.text('Shard'), findsAtLeastNWidgets(1));
  });
}
