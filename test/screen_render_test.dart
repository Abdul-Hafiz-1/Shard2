import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shard2/providers/chat_provider.dart';
import 'package:shard2/screens/chat_screen.dart';
import 'package:shard2/screens/settings_screen.dart';
import 'package:shard2/screens/updates_faq_screen.dart';
import 'package:shard2/widgets/custom_title_bar.dart';
import 'package:shard2/widgets/model_multi_selector.dart';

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

  testWidgets('ChatScreen renders without layout overflow at 1280x800', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: Scaffold(
        body: Column(
          children: [
            const CustomTitleBar(isDarkMode: true),
            Expanded(child: ChatScreen(provider: provider)),
          ],
        ),
      ),
    ));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ChatScreen renders without layout overflow at 800x600', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: Scaffold(
        body: Column(
          children: [
            const CustomTitleBar(isDarkMode: true),
            Expanded(child: ChatScreen(provider: provider)),
          ],
        ),
      ),
    ));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ModelMultiSelector dialog renders cleanly with cost pills and hover rows', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final provider = ChatProvider();
    await provider.init();

    await tester.pumpWidget(MaterialApp(
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData.dark(),
      home: Scaffold(
        body: Center(
          child: ModelMultiSelector(provider: provider),
        ),
      ),
    ));

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ModelMultiSelector), findsOneWidget);
    // Verify FREE mono pill is displayed
    expect(find.text('FREE'), findsWidgets);
    expect(tester.takeException(), isNull);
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
    expect(tester.takeException(), isNull);
  });

  testWidgets('UpdatesFaqScreen renders without layout overflow at 1280x800', (WidgetTester tester) async {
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
    expect(tester.takeException(), isNull);
  });
}
