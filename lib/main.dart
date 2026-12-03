import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';
import 'theme/shard_style.dart';
import 'screens/auth_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/chat_screen.dart';
import 'providers/chat_provider.dart';
import 'widgets/custom_title_bar.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize window_manager on desktop platforms
  if (!kIsWeb && (Platform.isWindows || Platform.isMacOS || Platform.isLinux)) {
    await windowManager.ensureInitialized();
    WindowOptions windowOptions = const WindowOptions(
      size: Size(1280, 800),
      minimumSize: Size(800, 600),
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
    );
    windowManager.waitUntilReadyToShow(windowOptions, () async {
      await windowManager.show();
      await windowManager.focus();
    });
  }
  
  // Lock orientation to portrait and set premium dark system navbar overlay
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFF202123),
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  runApp(const ShardApp());
}

class ShardApp extends StatefulWidget {
  const ShardApp({Key? key}) : super(key: key);

  @override
  State<ShardApp> createState() => _ShardAppState();
}

class _ShardAppState extends State<ShardApp> {
  late ChatProvider _chatProvider;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _chatProvider = ChatProvider();
    _initProvider();
  }

  Future<void> _initProvider() async {
    await _chatProvider.init();
    _chatProvider.addListener(() {
      if (mounted) setState(() {});
    });
    if (mounted) {
      setState(() {
        _initialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = _chatProvider.isDarkMode;
    if (!_initialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: const Color(0xFF121214),
        ),
        home: Scaffold(
          backgroundColor: const Color(0xFF121214),
          body: Center(
            child: CircularProgressIndicator(color: ShardColors.accentPlus(true)),
          ),
        ),
      );
    }

    // OpenCode Desktop experience: direct entrance into main workspace chassis
    final Widget homeScreen = ChatScreen(provider: _chatProvider);

    return MaterialApp(
      title: 'Shard',
      debugShowCheckedModeBanner: false,
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      theme: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: ShardColors.background(false),
        primaryColor: ShardColors.accentPlus(false),
        hintColor: ShardColors.textMuted(false),
        colorScheme: ColorScheme.light(
          primary: ShardColors.accentPlus(false),
          secondary: ShardColors.accentPlus(false),
          surface: ShardColors.background(false),
          error: ShardColors.error,
        ),
        dividerTheme: const DividerThemeData(
          color: Colors.transparent,
          space: 0,
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ShardColors.chassis(true),
        primaryColor: ShardColors.accentPlus(true),
        hintColor: ShardColors.textMuted(true),
        colorScheme: ColorScheme.dark(
          primary: ShardColors.accentPlus(true),
          secondary: ShardColors.accentPlus(true),
          surface: ShardColors.background(true),
          error: ShardColors.error,
        ),
        dividerTheme: const DividerThemeData(
          color: Colors.transparent,
          space: 0,
        ),
      ),
      builder: (context, child) {
        return Scaffold(
          backgroundColor: ShardColors.chassis(isDark),
          body: Column(
            children: [
              CustomTitleBar(isDarkMode: isDark),
              Expanded(child: child ?? const SizedBox.shrink()),
            ],
          ),
        );
      },
      home: homeScreen,
      onGenerateRoute: (settings) {
        if (settings.name == '/chat') {
          return MaterialPageRoute(
            builder: (_) => ChatScreen(provider: _chatProvider),
          );
        }
        return null;
      },
    );
  }
}
