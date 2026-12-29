import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuickToolsApp());
}

class QuickToolsApp extends StatefulWidget {
  const QuickToolsApp({super.key});

  @override
  State<QuickToolsApp> createState() => _QuickToolsAppState();
}

class _QuickToolsAppState extends State<QuickToolsApp> {
  ThemeMode _themeMode = ThemeMode.dark;

  void _updateTheme(ThemeMode mode) {
    setState(() => _themeMode = mode);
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
        onThemeChanged: _updateTheme,
      ),
    );
  }
}
