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

class QuickToolsApp extends StatelessWidget {
  const QuickToolsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'QuickTools',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
