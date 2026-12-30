import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://islmkkwitojmpnozkujz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImlzbG1ra3dpdG9qbXBub3prdWp6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTg2MjEwNTcsImV4cCI6MjExNDE5NzA1N30.VM4cSybpw6zX_2KhXKl-eoTPtcx0otsTpPQche00FIc',
  );

  runApp(const QuickToolsApp());
}

class QuickToolsApp extends StatefulWidget {
  const QuickToolsApp({super.key});

  @override
  State<QuickToolsApp> createState() => _QuickToolsAppState();
}

class _QuickToolsAppState extends State<QuickToolsApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode =
          _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuickTools',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _themeMode,
      home: SplashScreen(
        themeMode: _themeMode,
        onThemeChanged: _toggleTheme,
      ),
    );
  }
}
