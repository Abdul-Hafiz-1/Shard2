import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shard2/providers/chat_provider.dart';
import 'package:shard2/screens/settings_screen.dart';
import 'package:shard2/screens/updates_faq_screen.dart';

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

  testWidgets('SettingsScreen renders without layout overflow at 1280x800', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: SettingsScreen(provider: provider),
    ));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('PROFILE & IDENTITY'), findsOneWidget);
    expect(find.text('OPENROUTER API ENGINE'), findsOneWidget);
    expect(find.text('INFERENCE & SAMPLING PARAMETERS'), findsOneWidget);

    // Scroll to check preferences and bottom sections
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('APPLICATION PREFERENCES'), findsOneWidget);
    expect(find.text('DATA & SESSIONS'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('UpdatesFaqScreen renders without layout overflow at 1280x800 with BUILD badge and FAQ accordions', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: UpdatesFaqScreen(provider: provider),
    ));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(UpdatesFaqScreen), findsOneWidget);
    expect(find.text('Updates & FAQ'), findsOneWidget);
    expect(find.text('BUILD 2.4.1'), findsOneWidget);
    expect(find.text('FEATURE RELEASES & CHANGELOG'), findsOneWidget);

    // Scroll down to view and expand FAQ
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('FREQUENTLY ASKED QUESTIONS'), findsOneWidget);
    
    // Tap an FAQ item to test accordion expansion
    final firstFaq = find.text('How does the Multi-AI Jury mode work?');
    expect(firstFaq, findsOneWidget);
    await tester.tap(firstFaq);
    await tester.pumpAndSettle();
    expect(find.textContaining('Jury broadcasts a single user prompt'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
