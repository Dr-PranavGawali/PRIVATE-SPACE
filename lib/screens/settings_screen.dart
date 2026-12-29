import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const SettingsScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = themeMode == ThemeMode.dark;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Appearance',
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppTheme.gold,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        Card(
          child: SwitchListTile(
            secondary: Icon(
              isDark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
            ),
            title: const Text('Dark Mode'),
            subtitle: Text(
              isDark ? 'Deep Obsidian (#101116)' : 'Soft Light (#F5F5F7)',
            ),
            value: isDark,
            activeThumbColor: AppTheme.gold,
            onChanged: (value) {
              onThemeChanged(value ? ThemeMode.dark : ThemeMode.light);
            },
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Application Information',
          style: theme.textTheme.labelLarge?.copyWith(
            color: AppTheme.gold,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 10),
        const Card(
          child: Column(
            children: [
              ListTile(
                leading: Icon(Icons.apps_outlined),
                title: Text('App Name'),
                trailing: Text('QuickTools'),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.info_outline),
                title: Text('Version'),
                trailing: Text('1.0.0'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
