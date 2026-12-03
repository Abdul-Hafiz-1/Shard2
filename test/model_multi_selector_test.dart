import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shard2/widgets/model_multi_selector.dart';
import 'package:shard2/providers/chat_provider.dart';

void main() {
  testWidgets('ModelMultiSelector renders correctly with headers and pills', (WidgetTester tester) async {
    final provider = ChatProvider();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ModelMultiSelector(provider: provider),
        ),
      ),
    );

    await tester.pump();

    // Verify Header
    expect(find.text('Select Jury Models'), findsOneWidget);
    expect(find.textContaining('selected'), findsWidgets);

    // Verify Inset Search Bar
    expect(find.text('Search models by name, provider, or capabilities...'), findsOneWidget);

    // Verify Filter Pills
    expect(find.text('All'), findsOneWidget);
    expect(find.text('Reasoning'), findsWidgets);
    expect(find.text('Vision'), findsWidgets);
    expect(find.text('Coding'), findsWidgets);
    expect(find.text('Fast'), findsOneWidget);

    // Verify model list cards and provider badges
    expect(find.text('NVIDIA'), findsWidgets);
    expect(find.text('Done'), findsOneWidget);
  });
}
