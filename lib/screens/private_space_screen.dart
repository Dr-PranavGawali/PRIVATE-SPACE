import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'notes_screen.dart';

typedef ChatRows = List<Map<String, dynamic>>;

class _ChatThemePalette {
  final String name;
  final Color bg;
  final Color appBar;
  final Color myBubble;
  final Color otherBubble;
  final Color accent;
  final Color textDark;
  final Color textMuted;
  final bool isDark;

  const _ChatThemePalette({
    required this.name,
    required this.bg,
    required this.appBar,
    required this.myBubble,
    required this.otherBubble,
    required this.accent,
    required this.textDark,
    required this.textMuted,
    this.isDark = false,
  });
}

const List<_ChatThemePalette> _kThemes = [
  _ChatThemePalette(
    name: 'Sage',
    bg: Color(0xFFF8F6F2),
    appBar: Color(0xFFFFFFFF),
    myBubble: Color(0xFFD8E8DF),
    otherBubble: Color(0xFFFFFFFF),
    accent: Color(0xFF5B8A72),
    textDark: Color(0xFF2B2D2F),
    textMuted: Color(0xFF7B8085),
  ),
  _ChatThemePalette(
    name: 'Blush',
    bg: Color(0xFFFDF6F6),
    appBar: Color(0xFFFFFFFF),
    myBubble: Color(0xFFF2D7D9),
    otherBubble: Color(0xFFFFFFFF),
    accent: Color(0xFFB56576),
    textDark: Color(0xFF332629),
    textMuted: Color(0xFF8A757A),
  ),
  _ChatThemePalette(
    name: 'Lavender',
    bg: Color(0xFFF7F5FC),
    appBar: Color(0xFFFFFFFF),
    myBubble: Color(0xFFE3DCF2),
    otherBubble: Color(0xFFFFFFFF),
    accent: Color(0xFF7562A3),
    textDark: Color(0xFF2A2636),
    textMuted: Color(0xFF7B748C),
  ),
  _ChatThemePalette(
    name: 'Sky',
    bg: Color(0xFFF3F7FA),
    appBar: Color(0xFFFFFFFF),
    myBubble: Color(0xFFD6E6F2),
    otherBubble: Color(0xFFFFFFFF),
    accent: Color(0xFF4A7C9D),
    textDark: Color(0xFF232F36),
    textMuted: Color(0xFF71828C),
  ),
  _ChatThemePalette(
    name: 'Dark',
    bg: Color(0xFF121212),
    appBar: Color(0xFF1C1C1E),
    myBubble: Color(0xFF2B4A3E),
    otherBubble: Color(0xFF242426),
    accent: Color(0xFF6BA88E),
    textDark: Color(0xFFF1F1F1),
    textMuted: Color(0xFF9A9A9E),
    isDark: true,
  ),
];

class _UiSettings {
  int themeIndex = 0;
  double fontSize = 15.0;
  double bubbleRadius = 18.0;
  String headerTitle = 'Notes Sync';

  _ChatThemePalette get palette => _kThemes[themeIndex];
}

class _ChatThread {
  final String id;
  String name;
  String initial;
  final Color avatarColor;
  final bool isOnline;
  String lastSeenText;
  String? wallpaperPath;

  _ChatThread({
    required this.id,
    required this.name,
    required this.initial,
    required this.avatarColor,
    this.isOnline = true,
    this.lastSeenText = 'last seen today',
  });
}

Future<String> _getOrCreateDeviceId() async {
  final prefs = await SharedPreferences.getInstance();
  var id = prefs.getString('qt_device_id');
  if (id == null || id.isEmpty) {
    final rand = Random();
    id =
        'dev_${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(999999).toString().padLeft(6, '0')}';
    await prefs.setString('qt_device_id', id);
  }
  return id;
}

void _showCustomizeSheet(
  BuildContext context,
  _UiSettings settings,
  VoidCallback onChanged, {
  _ChatThread? activeThread,
}) {
  final titleController = TextEditingController(
    text: activeThread != null ? activeThread.name : settings.headerTitle,
  );
  final picker = ImagePicker();

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: settings.palette.appBar,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final p = settings.palette;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: p.textMuted.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  activeThread != null ? 'Customize Chat' : 'Customize UI',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  activeThread != null ? 'Nickname' : 'Header Title',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: titleController,
                  style: TextStyle(color: p.textDark, fontSize: 14),
                  onChanged: (val) {
                    final trimmed = val.trim();
                    if (activeThread != null) {
                      if (trimmed.isNotEmpty) {
                        activeThread.name = trimmed;
                        activeThread.initial = trimmed[0].toUpperCase();
                      }
                    } else {
                      settings.headerTitle =
                          trimmed.isEmpty ? 'Notes Sync' : trimmed;
                    }
                    onChanged();
                  },
                  decoration: InputDecoration(
                    hintText:
                        activeThread != null ? 'Enter nickname' : 'Notes Sync',
                    hintStyle: TextStyle(color: p.textMuted),
                    filled: true,
                    fillColor: p.bg,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Theme',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _kThemes.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final t = _kThemes[i];
                      final selected = settings.themeIndex == i;
                      return GestureDetector(
                        onTap: () {
                          settings.themeIndex = i;
                          setModalState(() {});
                          onChanged();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: t.myBubble,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: selected ? t.accent : Colors.transparent,
                              width: 2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: t.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 7),
                              Text(
                                t.name,
                                style: TextStyle(
                                  color: t.textDark,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (activeThread != null) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Chat Wallpaper',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: p.textMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final picked = await picker.pickImage(
                              source: ImageSource.gallery,
                              imageQuality: 80,
                            );
                            if (picked != null) {
                              activeThread.wallpaperPath = picked.path;
                              setModalState(() {});
                              onChanged();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.accent,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(
                            Icons.photo_library_outlined,
                            size: 18,
                          ),
                          label: const Text('Pick from Gallery'),
                        ),
                      ),
                      if (activeThread.wallpaperPath != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: 'Remove wallpaper',
                          onPressed: () {
                            activeThread.wallpaperPath = null;
                            setModalState(() {});
                            onChanged();
                          },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: Color(0xFFC85A53),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
                const SizedBox(height: 18),
                Text(
                  'Bubble Corners',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _choiceChip(
                      label: 'Minimal',
                      selected: settings.bubbleRadius == 10.0,
                      p: p,
                      onTap: () {
                        settings.bubbleRadius = 10.0;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                    const SizedBox(width: 8),
                    _choiceChip(
                      label: 'Rounded',
                      selected: settings.bubbleRadius == 18.0,
                      p: p,
                      onTap: () {
                        settings.bubbleRadius = 18.0;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                    const SizedBox(width: 8),
                    _choiceChip(
                      label: 'Pill',
                      selected: settings.bubbleRadius == 24.0,
                      p: p,
                      onTap: () {
                        settings.bubbleRadius = 24.0;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  'Text Size',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _choiceChip(
                      label: 'Small',
                      selected: settings.fontSize == 13.5,
                      p: p,
                      onTap: () {
                        settings.fontSize = 13.5;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                    const SizedBox(width: 8),
                    _choiceChip(
                      label: 'Medium',
                      selected: settings.fontSize == 15.0,
                      p: p,
                      onTap: () {
                        settings.fontSize = 15.0;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                    const SizedBox(width: 8),
                    _choiceChip(
                      label: 'Large',
                      selected: settings.fontSize == 17.0,
                      p: p,
                      onTap: () {
                        settings.fontSize = 17.0;
                        setModalState(() {});
                        onChanged();
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Widget _choiceChip({
  required String label,
  required bool selected,
  required _ChatThemePalette p,
  required VoidCallback onTap,
}) {
  return Expanded(
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.accent : p.bg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : p.textDark,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
    ),
  );
}

class PrivateSpaceScreen extends StatefulWidget {
  const PrivateSpaceScreen({super.key});

  @override
  State<PrivateSpaceScreen> createState() => _PrivateSpaceScreenState();
}

class _PrivateSpaceScreenState extends State<PrivateSpaceScreen> {
  final _supabase = Supabase.instance.client;
  final _UiSettings _settings = _UiSettings();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  String? _deviceId;
  bool _checkingAccess = true;
  String _accessStatus = 'pending'; // 'approved', 'pending', 'blocked'
  bool _isAdmin = false;
  String? _allowedRoom;
  Timer? _heartbeatTimer;

  final List<_ChatThread> _threads = [
    _ChatThread(
      id: 'tannu',
      name: 'Tannu',
      initial: 'T',
      avatarColor: const Color(0xFFF2D7D9),
      isOnline: true,
      lastSeenText: 'live sync',
    ),
    _ChatThread(
      id: 'friend_1',
      name: 'Friend 1',
      initial: 'F',
      avatarColor: const Color(0xFFD8E8DF),
      isOnline: false,
      lastSeenText: 'live sync',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadLocalState();
    _verifyDeviceAccess();
  }

  Future<void> _saveLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('qt_theme_index', _settings.themeIndex);
    await prefs.setDouble('qt_font_size', _settings.fontSize);
    await prefs.setDouble('qt_bubble_radius', _settings.bubbleRadius);
    await prefs.setString('qt_header_title', _settings.headerTitle);

    final serialized = _threads.map((t) => {
          'id': t.id,
          'name': t.name,
          'initial': t.initial,
          'color': t.avatarColor.toARGB32(),
          'wallpaper': t.wallpaperPath,
        }).toList();
    await prefs.setString('qt_threads_json', jsonEncode(serialized));
  }

  Future<void> _loadLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    _settings.themeIndex = prefs.getInt('qt_theme_index') ?? 0;
    _settings.fontSize = prefs.getDouble('qt_font_size') ?? 15.0;
    _settings.bubbleRadius = prefs.getDouble('qt_bubble_radius') ?? 18.0;
    _settings.headerTitle = prefs.getString('qt_header_title') ?? 'Notes Sync';

    final raw = prefs.getString('qt_threads_json');
    if (raw != null && raw.isNotEmpty) {
      final decoded = jsonDecode(raw) as List;
      _threads
        ..clear()
        ..addAll(decoded.map((item) {
          final m = item as Map<String, dynamic>;
          final t = _ChatThread(
            id: m['id'] as String,
            name: m['name'] as String,
            initial: m['initial'] as String,
            avatarColor: Color(m['color'] as int),
            isOnline: false,
            lastSeenText: 'offline',
          );
          t.wallpaperPath = m['wallpaper'] as String?;
          return t;
        }));
    }
    if (mounted) setState(() {});
  }

  void _startHeartbeat() {
    if (_deviceId == null) return;
    _updatePresence(true);
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 25), (_) {
      _updatePresence(true);
    });
  }

  Future<void> _updatePresence(bool online) async {
    if (_deviceId == null) return;
    try {
      await _supabase.from('device_access').update({
        'is_online': online,
        'last_seen': DateTime.now().toUtc().toIso8601String(),
      }).eq('device_id', _deviceId!);
    } catch (_) {}
  }

  String _formatLastSeen(String? iso, bool isOnline) {
    if (isOnline) return 'online';
    if (iso == null) return 'last seen recently';
    final dt = DateTime.tryParse(iso)?.toLocal();
    if (dt == null) return 'last seen recently';
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'online';
    if (diff.inMinutes < 60) return 'last seen ${diff.inMinutes}m ago';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return 'last seen at $hour:$minute $period';
  }

  Future<void> _verifyDeviceAccess() async {
    try {
      final id = await _getOrCreateDeviceId();
      _deviceId = id;

      final existing = await _supabase
          .from('device_access')
          .select()
          .eq('device_id', id)
          .maybeSingle();

      if (existing != null) {
        if (!mounted) return;
        setState(() {
          _accessStatus = (existing['status'] as String?) ?? 'pending';
          _isAdmin = (existing['is_admin'] as bool?) ?? false;
          _allowedRoom = existing['allowed_room'] as String?;
          _checkingAccess = false;
        });
        _startHeartbeat();
        return;
      }

      // First ever device becomes Admin automatically
      final anyDevices = await _supabase
          .from('device_access')
          .select('device_id')
          .limit(1);

      final isFirstDevice = anyDevices.isEmpty;

      await _supabase.from('device_access').insert({
        'device_id': id,
        'label': isFirstDevice ? 'Admin Phone' : 'New Phone',
        'status': isFirstDevice ? 'approved' : 'pending',
        'is_admin': isFirstDevice,
      });

      if (!mounted) return;
      setState(() {
        _accessStatus = isFirstDevice ? 'approved' : 'pending';
        _isAdmin = isFirstDevice;
        _checkingAccess = false;
      });
      _startHeartbeat();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _accessStatus = 'error';
        _checkingAccess = false;
      });
    }
  }

  void _openAdminSheet() {
    final p = _settings.palette;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: p.appBar,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.55,
        minChildSize: 0.35,
        maxChildSize: 0.85,
        builder: (ctx, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: p.textMuted.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Device Approvals',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: p.textDark,
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<ChatRows>(
                stream: _supabase
                    .from('device_access')
                    .stream(primaryKey: ['device_id']).order('created_at'),
                builder: (ctx, snap) {
                  if (!snap.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final devices = snap.data!;
                  if (devices.isEmpty) {
                    return Center(
                      child: Text(
                        'No devices yet',
                        style: TextStyle(color: p.textMuted),
                      ),
                    );
                  }
                  return ListView.builder(
                    controller: scrollCtrl,
                    itemCount: devices.length,
                    itemBuilder: (_, i) {
                      final d = devices[i];
                      final dId = d['device_id'] as String;
                      final status = (d['status'] as String?) ?? 'pending';
                      final isMe = dId == _deviceId;
                      final label = (d['label'] as String?) ?? 'Device';
                      final online = (d['is_online'] as bool?) ?? false;
                      final seenText =
                          _formatLastSeen(d['last_seen'] as String?, online);
                      return ListTile(
                        title: Text(
                          isMe ? '$label (You)' : label,
                          style: TextStyle(
                            color: p.textDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '${dId.substring(0, dId.length > 16 ? 16 : dId.length)}... • $status • $seenText',
                          style: TextStyle(color: p.textMuted, fontSize: 12),
                        ),
                        trailing: isMe
                            ? const Icon(Icons.verified_user,
                                color: Color(0xFF56A876))
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (status != 'approved')
                                    IconButton(
                                      tooltip: 'Approve',
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        color: Color(0xFF56A876),
                                      ),
                                      onPressed: () async {
                                        final roomId =
                                            'room_${dId.length > 10 ? dId.substring(dId.length - 10) : dId}';
                                        await _supabase
                                            .from('device_access')
                                            .update({
                                              'status': 'approved',
                                              'allowed_room':
                                                  d['allowed_room'] ?? roomId,
                                            })
                                            .eq('device_id', dId);
                                      },
                                    ),
                                  if (status != 'blocked')
                                    IconButton(
                                      tooltip: 'Block',
                                      icon: const Icon(
                                        Icons.block,
                                        color: Color(0xFFC85A53),
                                      ),
                                      onPressed: () async {
                                        await _supabase
                                            .from('device_access')
                                            .update({'status': 'blocked'}).eq(
                                                'device_id', dId);
                                      },
                                    ),
                                ],
                              ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openNotesPanic() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const NotesScreen()),
    );
  }

  void _lockAndExit() {
    Navigator.of(context).pop();
  }

  void _showAddChatDialog() {
    final p = _settings.palette;
    final nameController = TextEditingController();
    final palette = [
      const Color(0xFFD8E8DF),
      const Color(0xFFE3DCF2),
      const Color(0xFFF2E2CE),
      const Color(0xFFD6E6F2),
      const Color(0xFFF2D7D9),
    ];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.appBar,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'New Chat Room',
          style: TextStyle(color: p.textDark, fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          style: TextStyle(color: p.textDark),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Room name (e.g. Tannu)',
            hintStyle: TextStyle(color: p.textMuted),
            filled: true,
            fillColor: p.bg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.textMuted)),
          ),
          ElevatedButton(
            onPressed: () {
              final name = nameController.text.trim();
              if (name.isEmpty) return;
              final roomId = name.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
              setState(() {
                _threads.add(
                  _ChatThread(
                    id: roomId,
                    name: name,
                    initial: name[0].toUpperCase(),
                    avatarColor: palette[_threads.length % palette.length],
                    isOnline: false,
                    lastSeenText: 'live sync',
                  ),
                );
              });
              _saveLocalState();
              Navigator.pop(ctx);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _updatePresence(false);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _settings.palette;

    if (_checkingAccess) {
      return Scaffold(
        backgroundColor: p.bg,
        body: Center(
          child: CircularProgressIndicator(color: p.accent),
        ),
      );
    }

    if (_accessStatus != 'approved') {
      return Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.appBar,
          title: Text('Notes Sync', style: TextStyle(color: p.textDark)),
          actions: [
            IconButton(
              icon: Icon(Icons.menu_book_outlined, color: p.textDark),
              onPressed: _openNotesPanic,
            ),
          ],
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _accessStatus == 'blocked'
                      ? Icons.block_rounded
                      : Icons.hourglass_top_rounded,
                  size: 48,
                  color: _accessStatus == 'blocked'
                      ? const Color(0xFFC85A53)
                      : p.accent,
                ),
                const SizedBox(height: 16),
                Text(
                  _accessStatus == 'blocked'
                      ? 'Access denied'
                      : _accessStatus == 'error'
                          ? 'Check your internet connection'
                          : 'Waiting for admin approval',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: p.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                if (_deviceId != null)
                  Text(
                    'ID: $_deviceId',
                    style: TextStyle(color: p.textMuted, fontSize: 12),
                  ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () {
                    setState(() => _checkingAccess = true);
                    _verifyDeviceAccess();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Check Again'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Non-admins only see their own assigned private room
    if (!_isAdmin && _allowedRoom != null && _allowedRoom!.isNotEmpty) {
      final hasRoom = _threads.any((t) => t.id == _allowedRoom);
      if (!hasRoom) {
        _threads.clear();
        _threads.add(
          _ChatThread(
            id: _allowedRoom!,
            name: 'Admin',
            initial: 'A',
            avatarColor: const Color(0xFFD8E8DF),
            isOnline: true,
            lastSeenText: 'live sync',
          ),
        );
      }
    }

    final filtered = _threads.where((t) {
      final matchesSearch =
          t.name.toLowerCase().contains(_searchQuery.toLowerCase());
      if (_isAdmin) return matchesSearch;
      return matchesSearch && t.id == _allowedRoom;
    }).toList();

    return Theme(
      data: ThemeData(
        brightness: p.isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: p.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: p.isDark ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.appBar,
          surfaceTintColor: Colors.transparent,
          elevation: 0.5,
          automaticallyImplyLeading: false,
          title: Text(
            _settings.headerTitle,
            style: TextStyle(
              color: p.textDark,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          actions: [
            if (_isAdmin)
              IconButton(
                tooltip: 'Device Approvals',
                icon: Icon(Icons.admin_panel_settings_outlined,
                    color: p.textDark),
                onPressed: _openAdminSheet,
              ),
            IconButton(
              tooltip: 'Customize UI',
              icon: Icon(Icons.palette_outlined, color: p.textDark),
              onPressed: () => _showCustomizeSheet(
                context,
                _settings,
                () {
                  setState(() {});
                  _saveLocalState();
                },
              ),
            ),
            IconButton(
              tooltip: '11th & 12th Notes',
              icon: Icon(Icons.menu_book_outlined, color: p.textDark),
              onPressed: _openNotesPanic,
            ),
            IconButton(
              tooltip: 'Lock',
              icon: Icon(Icons.lock_outline_rounded, color: p.textDark),
              onPressed: _lockAndExit,
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
              child: TextField(
                controller: _searchController,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                style: TextStyle(color: p.textDark, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Search chats...',
                  hintStyle: TextStyle(color: p.textMuted),
                  prefixIcon: Icon(Icons.search_rounded, color: p.textMuted),
                  filled: true,
                  fillColor: p.appBar,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'No chats found',
                        style: TextStyle(color: p.textMuted),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        indent: 76,
                        endIndent: 16,
                        color: p.textMuted.withValues(alpha: 0.16),
                      ),
                      itemBuilder: (context, index) {
                        final thread = filtered[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          leading: CircleAvatar(
                            radius: 25,
                            backgroundColor: thread.avatarColor,
                            child: Text(
                              thread.initial,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF2B2D2F),
                              ),
                            ),
                          ),
                          title: Text(
                            thread.name,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15.5,
                              color: p.textDark,
                            ),
                          ),
                          subtitle: Text(
                            'Tap to open live chat',
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 13.5,
                            ),
                          ),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _ChatRoomScreen(
                                  thread: thread,
                                  deviceId: _deviceId!,
                                  settings: _settings,
                                  onThemeChanged: () {
                                    setState(() {});
                                    _saveLocalState();
                                  },
                                ),
                              ),
                            );
                            setState(() {});
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
        floatingActionButton: _isAdmin
            ? FloatingActionButton(
                backgroundColor: p.accent,
                foregroundColor: Colors.white,
                onPressed: _showAddChatDialog,
                tooltip: 'Add chat',
                child: const Icon(Icons.person_add_alt_1_rounded),
              )
            : null,
      ),
    );
  }
}

class _ChatRoomScreen extends StatefulWidget {
  final _ChatThread thread;
  final String deviceId;
  final _UiSettings settings;
  final VoidCallback onThemeChanged;

  const _ChatRoomScreen({
    required this.thread,
    required this.deviceId,
    required this.settings,
    required this.onThemeChanged,
  });

  @override
  State<_ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<_ChatRoomScreen> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic>? _replyingTo;
  Timer? _typingTimer;
  bool _isUploadingImage = false;

  void _onTypingChanged(String val) {
    _typingTimer?.cancel();
    if (val.trim().isNotEmpty) {
      _setTypingRoom(widget.thread.id);
      _typingTimer = Timer(const Duration(seconds: 2), () {
        _setTypingRoom(null);
      });
    } else {
      _setTypingRoom(null);
    }
  }

  Future<void> _setTypingRoom(String? roomId) async {
    try {
      await _supabase
          .from('device_access')
          .update({'typing_room': roomId})
          .eq('device_id', widget.deviceId);
    } catch (_) {}
  }

  Future<void> _pickAndSendImage() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked == null) return;

    setState(() => _isUploadingImage = true);
    try {
      final bytes = await picked.readAsBytes();
      final ext = picked.path.split('.').last.toLowerCase();
      final safeExt = (ext == 'png' || ext == 'webp' || ext == 'jpg' || ext == 'jpeg')
          ? ext
          : 'jpg';
      final path =
          '${widget.thread.id}/${DateTime.now().millisecondsSinceEpoch}.$safeExt';

      await _supabase.storage.from('chat_images').uploadBinary(
            path,
            bytes,
            fileOptions: FileOptions(contentType: 'image/$safeExt'),
          );

      final imageUrl = _supabase.storage.from('chat_images').getPublicUrl(path);
      final replyText = (_replyingTo?['text'] as String?)?.isNotEmpty == true
          ? _replyingTo!['text'] as String
          : (_replyingTo?['image_url'] != null ? 'Photo' : null);

      await _supabase.from('private_messages').insert({
        'room_id': widget.thread.id,
        'sender_id': widget.deviceId,
        'text': '',
        'image_url': imageUrl,
        'reply_to_text': replyText,
      });

      if (mounted) setState(() => _replyingTo = null);

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 220,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
          );
        }
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not send image: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  String _formatTime(String? iso) {
    final dt = iso != null ? DateTime.tryParse(iso)?.toLocal() : DateTime.now();
    if (dt == null) return '';
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final replyText = (_replyingTo?['text'] as String?)?.isNotEmpty == true
        ? _replyingTo!['text'] as String
        : (_replyingTo?['image_url'] != null ? 'Photo' : null);
    _messageController.clear();
    _typingTimer?.cancel();
    _setTypingRoom(null);
    setState(() => _replyingTo = null);

    await _supabase.from('private_messages').insert({
      'room_id': widget.thread.id,
      'sender_id': widget.deviceId,
      'text': text,
      'reply_to_text': replyText,
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 80,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _deleteMessage(String id) async {
    await _supabase.from('private_messages').delete().eq('id', id);
  }

  Future<void> _setReaction(String id, String? current, String emoji) async {
    await _supabase.from('private_messages').update({
      'reaction': current == emoji ? null : emoji,
    }).eq('id', id);
  }

  void _showMessageActions(Map<String, dynamic> msg, bool isMe) {
    final p = widget.settings.palette;
    final id = msg['id'] as String;
    final currentReaction = msg['reaction'] as String?;
    final reactions = ['❤️', '😊', '👍', '✨', '😂'];

    showModalBottomSheet(
      context: context,
      backgroundColor: p.appBar,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: reactions.map((emoji) {
                  final selected = currentReaction == emoji;
                  return InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () {
                      Navigator.pop(ctx);
                      _setReaction(id, currentReaction, emoji);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: selected ? p.myBubble : p.bg,
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Divider(height: 1, color: p.textMuted.withValues(alpha: 0.2)),
              ListTile(
                leading: Icon(Icons.reply_rounded, color: p.accent),
                title: Text('Reply', style: TextStyle(color: p.textDark)),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _replyingTo = msg);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFC85A53),
                ),
                title: Text(
                  isMe ? 'Unsend / Delete' : 'Delete',
                  style: const TextStyle(color: Color(0xFFC85A53)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteMessage(id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _setTypingRoom(null);
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.settings.palette;
    final wallpaper = widget.thread.wallpaperPath;

    return Theme(
      data: ThemeData(
        brightness: p.isDark ? Brightness.dark : Brightness.light,
        scaffoldBackgroundColor: p.bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: p.isDark ? Brightness.dark : Brightness.light,
        ),
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(
          backgroundColor: p.appBar,
          surfaceTintColor: Colors.transparent,
          elevation: 0.5,
          titleSpacing: 0,
          iconTheme: IconThemeData(color: p.textDark),
          title: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: widget.thread.avatarColor,
                child: Text(
                  widget.thread.initial,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF2B2D2F),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.thread.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: p.textDark,
                    ),
                  ),
                  StreamBuilder<ChatRows>(
                    stream: _supabase
                        .from('device_access')
                        .stream(primaryKey: ['device_id']),
                    builder: (ctx, snap) {
                      if (!snap.hasData) {
                        return Text(
                          'live sync',
                          style: TextStyle(fontSize: 11.5, color: p.textMuted),
                        );
                      }
                      final others = snap.data!
                          .where((d) => d['device_id'] != widget.deviceId)
                          .toList();
                      final typingHere = others.any(
                        (d) => d['typing_room'] == widget.thread.id,
                      );
                      if (typingHere) {
                        return Text(
                          'typing...',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: p.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }
                      final anyOnline = others.any((d) {
                        final isOn = (d['is_online'] as bool?) ?? false;
                        final last = DateTime.tryParse(
                          (d['last_seen'] as String?) ?? '',
                        )?.toLocal();
                        final recent = last != null &&
                            DateTime.now().difference(last).inSeconds < 60;
                        return isOn || recent;
                      });
                      return Text(
                        anyOnline ? 'online' : 'offline',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: anyOnline
                              ? const Color(0xFF56A876)
                              : p.textMuted,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Customize Chat',
              icon: Icon(Icons.palette_outlined, color: p.textDark),
              onPressed: () => _showCustomizeSheet(
                context,
                widget.settings,
                () {
                  setState(() {});
                  widget.onThemeChanged();
                },
                activeThread: widget.thread,
              ),
            ),
            IconButton(
              tooltip: '11th & 12th Notes',
              icon: Icon(Icons.menu_book_outlined, color: p.textDark),
              onPressed: () {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const NotesScreen()),
                  (route) => route.isFirst,
                );
              },
            ),
          ],
        ),
        body: Container(
          decoration: wallpaper != null
              ? BoxDecoration(
                  image: DecorationImage(
                    image: FileImage(File(wallpaper)),
                    fit: BoxFit.cover,
                    colorFilter: ColorFilter.mode(
                      p.bg.withValues(alpha: p.isDark ? 0.45 : 0.25),
                      BlendMode.srcATop,
                    ),
                  ),
                )
              : null,
          child: Column(
            children: [
              Expanded(
                child: StreamBuilder<ChatRows>(
                  stream: _supabase
                      .from('private_messages')
                      .stream(primaryKey: ['id'])
                      .eq('room_id', widget.thread.id)
                      .order('created_at', ascending: true),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) {
                      return Center(
                        child: CircularProgressIndicator(color: p.accent),
                      );
                    }
                    final messages = snapshot.data!;
                    if (messages.isEmpty) {
                      return Center(
                        child: Text(
                          'Say hi to ${widget.thread.name}',
                          style: TextStyle(color: p.textMuted, fontSize: 14),
                        ),
                      );
                    }
                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final msg = messages[index];
                        final isMe = msg['sender_id'] == widget.deviceId;
                        return _SwipeToReplyBubble(
                          accentColor: p.accent,
                          onSwipeReply: () {
                            HapticFeedback.lightImpact();
                            setState(() => _replyingTo = msg);
                          },
                          child: _buildMessageBubble(msg, isMe, p),
                        );
                      },
                    );
                  },
                ),
              ),
              if (_replyingTo != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: p.appBar,
                    borderRadius: BorderRadius.circular(14),
                    border: Border(
                      left: BorderSide(color: p.accent, width: 3.5),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Replying',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              ((_replyingTo!['text'] as String?)?.isNotEmpty ==
                                      true)
                                  ? (_replyingTo!['text'] as String)
                                  : (_replyingTo!['image_url'] != null
                                      ? 'Photo'
                                      : ''),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                color: p.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: p.textMuted,
                        ),
                        onPressed: () => setState(() => _replyingTo = null),
                      ),
                    ],
                  ),
                ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: p.appBar,
                            borderRadius: BorderRadius.circular(26),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _messageController,
                            onChanged: _onTypingChanged,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                            style: TextStyle(
                              color: p.textDark,
                              fontSize: widget.settings.fontSize,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Message...',
                              hintStyle: TextStyle(color: p.textMuted),
                              border: InputBorder.none,
                              prefixIcon: _isUploadingImage
                                  ? Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: p.accent,
                                        ),
                                      ),
                                    )
                                  : IconButton(
                                      icon: Icon(
                                        Icons.photo_outlined,
                                        color: p.textMuted,
                                      ),
                                      onPressed: _pickAndSendImage,
                                    ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _sendMessage,
                        child: Container(
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: p.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.send_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> msg,
    bool isMe,
    _ChatThemePalette p,
  ) {
    final r = widget.settings.bubbleRadius;
    final text = (msg['text'] as String?) ?? '';
    final imageUrl = msg['image_url'] as String?;
    final replyTo = msg['reply_to_text'] as String?;
    final reaction = msg['reaction'] as String?;
    final time = _formatTime(msg['created_at'] as String?);

    return GestureDetector(
      onLongPress: () => _showMessageActions(msg, isMe),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: EdgeInsets.only(
                top: 4,
                bottom: reaction != null ? 14 : 6,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              decoration: BoxDecoration(
                color: isMe ? p.myBubble : p.otherBubble,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(r),
                  topRight: Radius.circular(r),
                  bottomLeft: Radius.circular(isMe ? r : 4),
                  bottomRight: Radius.circular(isMe ? 4 : r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (replyTo != null && replyTo.isNotEmpty)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.045),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(color: p.accent, width: 3),
                        ),
                      ),
                      child: Text(
                        replyTo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: p.textMuted),
                      ),
                    ),
                  if (imageUrl != null && imageUrl.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.only(bottom: text.isNotEmpty ? 6 : 0),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          imageUrl,
                          width: 220,
                          fit: BoxFit.cover,
                          loadingBuilder: (_, child, progress) {
                            if (progress == null) return child;
                            return const SizedBox(
                              width: 220,
                              height: 140,
                              child: Center(
                                child: CircularProgressIndicator(),
                              ),
                            );
                          },
                          errorBuilder: (_, __, ___) => const SizedBox(
                            width: 220,
                            height: 100,
                            child: Center(
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (text.isNotEmpty)
                    Text(
                      text,
                      style: TextStyle(
                        fontSize: widget.settings.fontSize,
                        height: 1.35,
                        color: p.textDark,
                      ),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        time,
                        style: TextStyle(fontSize: 11, color: p.textMuted),
                      ),
                      if (isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: p.accent,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (reaction != null)
              Positioned(
                bottom: 2,
                right: isMe ? 8 : null,
                left: isMe ? null : 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: p.appBar,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(reaction, style: const TextStyle(fontSize: 13)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SwipeToReplyBubble extends StatefulWidget {
  final Widget child;
  final Color accentColor;
  final VoidCallback onSwipeReply;

  const _SwipeToReplyBubble({
    required this.child,
    required this.accentColor,
    required this.onSwipeReply,
  });

  @override
  State<_SwipeToReplyBubble> createState() => _SwipeToReplyBubbleState();
}

class _SwipeToReplyBubbleState extends State<_SwipeToReplyBubble> {
  double _dragOffset = 0.0;
  bool _triggered = false;
  static const double _triggerDistance = 58.0;

  @override
  Widget build(BuildContext context) {
    final progress = (_dragOffset / _triggerDistance).clamp(0.0, 1.0);
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        if (details.delta.dx > 0 || _dragOffset > 0) {
          setState(() {
            _dragOffset = (_dragOffset + details.delta.dx).clamp(0.0, 82.0);
          });
          if (_dragOffset >= _triggerDistance && !_triggered) {
            _triggered = true;
            widget.onSwipeReply();
          }
        }
      },
      onHorizontalDragEnd: (_) {
        setState(() {
          _dragOffset = 0.0;
          _triggered = false;
        });
      },
      onHorizontalDragCancel: () {
        setState(() {
          _dragOffset = 0.0;
          _triggered = false;
        });
      },
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          if (_dragOffset > 6)
            Opacity(
              opacity: progress,
              child: Transform.scale(
                scale: 0.7 + (0.3 * progress),
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: widget.accentColor.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.reply_rounded,
                    size: 18,
                    color: widget.accentColor,
                  ),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
