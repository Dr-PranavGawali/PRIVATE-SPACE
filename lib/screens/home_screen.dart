import 'package:flutter/material.dart';
import '../widgets/utility_card.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeChanged;

  const HomeScreen({
    super.key,
    required this.themeMode,
    required this.onThemeChanged,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  void _showPlaceholder(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$feature — ready for utility implementation.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildDashboard(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Welcome back',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Your everyday workspace and utilities.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
        const SizedBox(height: 24),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 1.05,
          children: [
            UtilityCard(
              title: 'Notes',
              subtitle: 'Quick local notes',
              icon: Icons.note_alt_outlined,
              onTap: () => _showPlaceholder('Notes'),
            ),
            UtilityCard(
              title: 'Calculator',
              subtitle: 'Everyday math',
              icon: Icons.calculate_outlined,
              onTap: () => _showPlaceholder('Calculator'),
            ),
            UtilityCard(
              title: 'Calendar',
              subtitle: 'Schedule & dates',
              icon: Icons.calendar_month_outlined,
              onTap: () => _showPlaceholder('Calendar'),
            ),
            UtilityCard(
              title: 'App Info',
              subtitle: 'Version & status',
              icon: Icons.info_outline,
              onTap: () => setState(() => _currentIndex = 1),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = ['QuickTools', 'Settings'];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_currentIndex],
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      body: _currentIndex == 0
          ? _buildDashboard(context)
          : SettingsScreen(
              themeMode: widget.themeMode,
              onThemeChanged: widget.onThemeChanged,
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) {
          setState(() => _currentIndex = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
