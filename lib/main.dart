import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'theme/shard_style.dart';
import 'screens/auth_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/chat_screen.dart';
import 'providers/chat_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Lock orientation to portrait and set premium dark system navbar overlay
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);
  
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: ShardColors.background,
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
    if (mounted) {
      setState(() {
        _initialized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_initialized) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.dark,
        darkTheme: ThemeData(
          brightness: Brightness.dark,
          scaffoldBackgroundColor: ShardColors.background,
        ),
        home: const Scaffold(
          backgroundColor: ShardColors.background,
          body: Center(
            child: CircularProgressIndicator(color: ShardColors.primary),
          ),
        ),
      );
    }

    // Determine the dynamic landing screen based on local persistent state flags
    Widget homeScreen;
    if (_chatProvider.isLoggedIn) {
      if (_chatProvider.isOnboarded) {
        homeScreen = ChatScreen(provider: _chatProvider);
      } else {
        homeScreen = AuthScreen(provider: _chatProvider, initialStep: 1); // Resume at onboarding name step
      }
    } else {
      homeScreen = SplashScreen(provider: _chatProvider);
    }

    return MaterialApp(
      title: 'Shard AI',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: ShardColors.background,
        primaryColor: ShardColors.primary,
        hintColor: ShardColors.secondary,
        colorScheme: const ColorScheme.dark(
          primary: ShardColors.primary,
          secondary: ShardColors.secondary,
          surface: ShardColors.surface,
          error: ShardColors.error,
        ),
        dividerTheme: const DividerThemeData(
          color: Colors.transparent,
          space: 0,
        ),
      ),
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
