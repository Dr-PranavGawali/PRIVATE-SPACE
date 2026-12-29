import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  String _selectedClass = '11th';

  final List> _subjects = const [
    {'name': 'Physics', 'icon': Icons.bolt_outlined, 'desc': 'Notes & exercises'},
    {'name': 'Chemistry', 'icon': Icons.science_outlined, 'desc': 'Notes & exercises'},
    {'name': 'Biology', 'icon': Icons.biotech_outlined, 'desc': 'Notes & exercises'},
    {'name': 'English', 'icon': Icons.menu_book_outlined, 'desc': 'Notes & exercises'},
    {'name': 'Marathi', 'icon': Icons.translate_outlined, 'desc': 'Notes & exercises'},
  ];

  void _openSubject(String subject) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text('$_selectedClass $subject')),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: ListTile(
                  leading: const Icon(Icons.description_outlined, color: AppTheme.gold),
                  title: const Text('Chapter 1 — Notes'),
                  subtitle: Text('$_selectedClass • $subject'),
                ),
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.quiz_outlined, color: AppTheme.gold),
                  title: const Text('Chapter 1 — Exercise'),
                  subtitle: Text('$_selectedClass • $subject'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Study Notes')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: '11th', label: Text('11th Standard')),
              ButtonSegment(value: '12th', label: Text('12th Standard')),
            ],
            selected: {_selectedClass},
            onSelectionChanged: (selection) {
              setState(() => _selectedClass = selection.first);
            },
          ),
          const SizedBox(height: 20),
          Text(
            '$_selectedClass Science Subjects',
            style: theme.textTheme.labelLarge?.copyWith(
              color: AppTheme.gold,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          ..._subjects.map(
            (subject) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: ListTile(
                  leading: Icon(subject['icon'] as IconData, color: AppTheme.gold),
                  title: Text(subject['name'] as String),
                  subtitle: Text(subject['desc'] as String),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _openSubject(subject['name'] as String),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
