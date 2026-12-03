import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shard2/models/chat_message.dart';
import 'package:shard2/providers/chat_provider.dart';
import 'package:shard2/widgets/jury_response_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'is_logged_in': true,
      'is_onboarded': true,
      'user_name': 'TestUser',
      'user_email': 'test@example.com',
      'is_dark_mode': true,
    });
  });

  testWidgets('JuryResponseCard renders tabs, thought chain, code blocks, and markdown', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    const responseGroupId = 'test-group-1';
    final reply1 = ChatMessage(
      id: 'reply-1',
      sender: 'gpt-4o',
      senderName: 'GPT-4o',
      content: '<thinking>I need to write a quick sort algorithm in Dart.</thinking>\n\nHere is the implementation:\n\n```dart\nvoid quickSort(List<int> list) {}\n```\n\n> Important: Ensure recursion limits are respected.\n\n* Step 1: Pick a pivot\n* Step 2: Partition elements',
      timestamp: DateTime.now(),
      isUser: false,
      status: MessageStatus.completed,
      modelColor: const Color(0xFF10A37F),
      responseGroup: responseGroupId,
    );

    final reply2 = ChatMessage(
      id: 'reply-2',
      sender: 'claude-3-5-sonnet',
      senderName: 'Claude 3.5 Sonnet',
      content: 'Here is an alternate approach.',
      timestamp: DateTime.now(),
      isUser: false,
      status: MessageStatus.completed,
      modelColor: const Color(0xFFD97706),
      responseGroup: responseGroupId,
    );

    provider.messages.addAll([reply1, reply2]);

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: JuryResponseCard(
            promptText: 'Implement quicksort',
            responseGroup: responseGroupId,
            provider: provider,
          ),
        ),
      ),
    ));

    await tester.pump(const Duration(milliseconds: 300));

    // 1. Verify model tabs exist
    expect(find.text('GPT-4o'), findsWidgets);
    expect(find.text('Claude 3.5 Sonnet'), findsOneWidget);

    // 2. Verify Collapsible Thought Chain
    expect(find.textContaining('Thinking Process'), findsOneWidget);

    // Expand thought chain
    await tester.tap(find.textContaining('Thinking Process'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('quick sort algorithm in Dart'), findsOneWidget);

    // 3. Verify Code Block Card toolbar and language
    expect(find.byType(ShardCodeBlockCard), findsOneWidget);
    expect(find.text('dart'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);

    // Tap copy button
    await tester.tap(find.text('Copy'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Copied'), findsOneWidget);

    // Let timer complete
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('Copy'), findsOneWidget);

    // 4. Verify Markdown elements: blockquote and bullets
    expect(find.textContaining('Important: Ensure recursion limits'), findsOneWidget);
    expect(find.textContaining('Step 1: Pick a pivot'), findsOneWidget);

    // 5. Verify Side-by-side comparison matrix toggle
    expect(find.byTooltip('Side-by-Side Comparison Matrix'), findsOneWidget);
    await tester.tap(find.byTooltip('Side-by-Side Comparison Matrix'));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('JURY COMPARISON MATRIX'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
