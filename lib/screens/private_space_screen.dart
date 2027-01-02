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

const List<Color> _kAvatarPalette = [
  Color(0xFFD8E8DF),
  Color(0xFFE3DCF2),
  Color(0xFFF2E2CE),
  Color(0xFFD6E6F2),
  Color(0xFFF2D7D9),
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
  String? wallpaperPath;

  _ChatThread({
    required this.id,
    required this.name,
    required this.initial,
    required this.avatarColor,
    this.wallpaperPath,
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

bool _isDeviceOnline(Map<String, dynamic> d) {
  final isOn = (d['is_online'] as bool?) ?? false;
  if (!isOn) return false;
  final iso = d['last_seen'] as String?;
  if (iso == null) return true;
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return true;
  return DateTime.now().difference(dt).inSeconds < 70;
}

String _formatLastSeen(String? iso, bool isOnline) {
  if (isOnline) return 'online';
  if (iso == null) return 'offline';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return 'offline';
  final diff = DateTime.now().difference(dt);
  if (diff.inSeconds < 60) return 'last seen just now';
  if (diff.inMinutes < 60) return 'last seen ${diff.inMinutes}m ago';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  if (diff.inHours < 24) return 'last seen at $hour:$minute $period';
  return 'last seen ${dt.day}/${dt.month} $hour:$minute $period';
}

String _formatShortTime(String? iso) {
  if (iso == null) return '';
  final dt = DateTime.tryParse(iso)?.toLocal();
  if (dt == null) return '';
  final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $period';
}

void _showCustomizeSheet(
  BuildContext context,
  _UiSettings settings,
  VoidCallback onChanged, {
  _ChatThread? activeThread,
  Future<void> Function()? onClearChat,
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
                if (activeThread != null && onClearChat != null) ...[
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final confirm = await showDialog<bool>(
                          context: ctx,
                          builder: (dCtx) => AlertDialog(
                            backgroundColor: p.appBar,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            title: Text(
                              'Clear all messages?',
                              style: TextStyle(color: p.textDark),
                            ),
                            content: Text(
                              'This deletes every message in "${activeThread.name}" for both phones.',
                              style: TextStyle(color: p.textMuted),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(dCtx, false),
                                child: Text(
                                  'Cancel',
                                  style: TextStyle(color: p.textMuted),
                                ),
                              ),
                              ElevatedButton(
                                onPressed: () => Navigator.pop(dCtx, true),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFC85A53),
                                  foregroundColor: Colors.white,
                                ),
                                child: const Text('Clear'),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          if (ctx.mounted) Navigator.pop(ctx);
                          await onClearChat();
                        }
                      },
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFC85A53),
                        side: const BorderSide(color: Color(0xFFC85A53)),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.delete_sweep_outlined, size: 18),
                      label: const Text('Clear Chat Messages'),
                    ),
                  ),
                ],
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

class _PrivateSpaceScreenState extends State<PrivateSpaceScreen>
    with WidgetsBindingObserver {
  final _supabase = Supabase.instance.client;
  final _UiSettings _settings = _UiSettings();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  String? _deviceId;
  bool _checkingAccess = true;
  String _accessStatus = 'pending'; // 'approved', 'pending', 'blocked', 'error'
  bool _isAdmin = false;
  String? _allowedRoom;
  Timer? _heartbeatTimer;

  final List<_ChatThread> _threads = [
    _ChatThread(
      id: 'tannu',
      name: 'Tannu',
      initial: 'T',
      avatarColor: const Color(0xFFF2D7D9),
    ),
    _ChatThread(
      id: 'friend_1',
      name: 'Friend 1',
      initial: 'F',
      avatarColor: const Color(0xFFD8E8DF),
    ),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLocalState();
    _verifyDeviceAccess();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updatePresence(true);
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      _updatePresence(false);
    }
  }

  Future<void> _saveLocalState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('qt_theme_index', _settings.themeIndex);
    await prefs.setDouble('qt_font_size', _settings.fontSize);
    await prefs.setDouble('qt_bubble_radius', _settings.bubbleRadius);
    await prefs.setString('qt_header_title', _settings.headerTitle);

    final serialized = _threads
        .map((t) => {
              'id': t.id,
              'name': t.name,
              'initial': t.initial,
              'color': t.avatarColor.toARGB32(),
              'wallpaper': t.wallpaperPath,
            })
        .toList();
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
          return _ChatThread(
            id: m['id'] as String,
            name: m['name'] as String,
            initial: m['initial'] as String,
            avatarColor: Color(m['color'] as int),
            wallpaperPath: m['wallpaper'] as String?,
          );
        }));
    }
    if (mounted) setState(() {});
  }

  _ChatThread _ensureThreadForRoom(String roomId, String displayName) {
    final existingIndex = _threads.indexWhere((t) => t.id == roomId);
    if (existingIndex != -1) {
      return _threads[existingIndex];
    }
    final cleanName = displayName.trim().isEmpty ? roomId : displayName.trim();
    final thread = _ChatThread(
      id: roomId,
      name: cleanName,
      initial: cleanName[0].toUpperCase(),
      avatarColor: _kAvatarPalette[_threads.length % _kAvatarPalette.length],
    );
    setState(() {
      _threads.add(thread);
    });
    _saveLocalState();
    return thread;
  }

  Future<void> _syncApprovedRoomsForAdmin() async {
    if (!_isAdmin) return;
    try {
      final rows = await _supabase
          .from('device_access')
          .select('label, allowed_room, status')
          .eq('status', 'approved');
      var added = false;
      for (final r in rows) {
        final roomId = r['allowed_room'] as String?;
        if (roomId == null || roomId.isEmpty) continue;
        final exists = _threads.any((t) => t.id == roomId);
        if (!exists) {
          final label = (r['label'] as String?)?.trim();
          final name = (label != null && label.isNotEmpty) ? label : roomId;
          _threads.add(
            _ChatThread(
              id: roomId,
              name: name,
              initial: name[0].toUpperCase(),
              avatarColor:
                  _kAvatarPalette[_threads.length % _kAvatarPalette.length],
            ),
          );
          added = true;
        }
      }
      if (added) {
        if (mounted) setState(() {});
        await _saveLocalState();
      }
    } catch (_) {}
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
        if (_isAdmin) _syncApprovedRoomsForAdmin();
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

  Future<void> _showApproveDeviceDialog(Map<String, dynamic> device) async {
    final p = _settings.palette;
    final dId = device['device_id'] as String;
    final currentLabel = (device['label'] as String?) ?? 'New Phone';
    final defaultRoom = (device['allowed_room'] as String?) ??
        'room_${dId.length > 10 ? dId.substring(dId.length - 10) : dId}';

    final labelCtrl = TextEditingController(text: currentLabel);
    final roomCtrl = TextEditingController(text: defaultRoom);

    final approved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.appBar,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Approve & Assign Room',
          style: TextStyle(color: p.textDark, fontWeight: FontWeight.w600),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: labelCtrl,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: p.textDark),
              decoration: InputDecoration(
                labelText: 'Name / Label',
                labelStyle: TextStyle(color: p.textMuted),
                filled: true,
                fillColor: p.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: roomCtrl,
              style: TextStyle(color: p.textDark),
              decoration: InputDecoration(
                labelText: 'Private Room ID',
                hintText: 'e.g. tannu or room_1234',
                labelStyle: TextStyle(color: p.textMuted),
                hintStyle: TextStyle(color: p.textMuted),
                filled: true,
                fillColor: p.bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: p.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: p.accent,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );

    if (approved != true) return;

    final finalLabel =
        labelCtrl.text.trim().isEmpty ? currentLabel : labelCtrl.text.trim();
    final finalRoom = roomCtrl.text
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '_');
    final safeRoom = finalRoom.isEmpty ? defaultRoom : finalRoom;

    await _supabase.from('device_access').update({
      'status': 'approved',
      'label': finalLabel,
      'allowed_room': safeRoom,
    }).eq('device_id', dId);

    _ensureThreadForRoom(safeRoom, finalLabel);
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
        initialChildSize: 0.58,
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
                      final room = d['allowed_room'] as String?;
                      final online = _isDeviceOnline(d);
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
                          '${room != null && room.isNotEmpty ? 'room: $room • ' : ''}$status • $seenText',
                          style: TextStyle(color: p.textMuted, fontSize: 12),
                        ),
                        trailing: isMe
                            ? const Icon(
                                Icons.verified_user,
                                color: Color(0xFF56A876),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (status == 'approved' &&
                                      room != null &&
                                      room.isNotEmpty)
                                    IconButton(
                                      tooltip: 'Open Chat',
                                      icon: Icon(
                                        Icons.chat_bubble_outline_rounded,
                                        color: p.accent,
                                      ),
                                      onPressed: () {
                                        final thread =
                                            _ensureThreadForRoom(room, label);
                                        Navigator.pop(ctx);
                                        _openChatRoom(thread);
                                      },
                                    ),
                                  if (status != 'approved')
                                    IconButton(
                                      tooltip: 'Approve',
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        color: Color(0xFF56A876),
                                      ),
                                      onPressed: () =>
                                          _showApproveDeviceDialog(d),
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

  Future<void> _openChatRoom(_ChatThread thread) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _ChatRoomScreen(
          thread: thread,
          deviceId: _deviceId!,
          isAdmin: _isAdmin,
          settings: _settings,
          onThemeChanged: () {
            setState(() {});
            _saveLocalState();
          },
        ),
      ),
    );
    if (mounted) setState(() {});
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
              _ensureThreadForRoom(roomId, name);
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

  void _showThreadOptions(_ChatThread thread) {
    if (!_isAdmin) return;
    final p = _settings.palette;
    showModalBottomSheet(
      context: context,
      backgroundColor: p.appBar,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: Icon(Icons.edit_outlined, color: p.accent),
                title: Text(
                  'Customize "${thread.name}"',
                  style: TextStyle(color: p.textDark),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showCustomizeSheet(
                    context,
                    _settings,
                    () {
                      setState(() {});
                      _saveLocalState();
                    },
                    activeThread: thread,
                  );
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: Color(0xFFC85A53),
                ),
                title: const Text(
                  'Remove from list',
                  style: TextStyle(color: Color(0xFFC85A53)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() {
                    _threads.removeWhere((t) => t.id == thread.id);
                  });
                  _saveLocalState();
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
    WidgetsBinding.instance.removeObserver(this);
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

    final messagesStream = (!_isAdmin && _allowedRoom != null)
        ? _supabase
            .from('private_messages')
            .stream(primaryKey: ['id'])
            .eq('room_id', _allowedRoom!)
            .order('created_at', ascending: true)
        : _supabase
            .from('private_messages')
            .stream(primaryKey: ['id'])
            .order('created_at', ascending: true);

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
                icon: Icon(
                  Icons.admin_panel_settings_outlined,
                  color: p.textDark,
                ),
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
                  : StreamBuilder<ChatRows>(
                      stream: _supabase
                          .from('device_access')
                          .stream(primaryKey: ['device_id']),
                      builder: (context, devSnap) {
                        final allDevices = devSnap.data ?? [];
                        return StreamBuilder<ChatRows>(
                          stream: messagesStream,
                          builder: (context, msgSnap) {
                            final allMsgs = msgSnap.data ?? [];
                            return ListView.separated(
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
                                final roomMsgs = allMsgs
                                    .where((m) => m['room_id'] == thread.id)
                                    .toList();
                                final lastMsg = roomMsgs.isNotEmpty
                                    ? roomMsgs.last
                                    : null;
                                final unreadCount = roomMsgs
                                    .where((m) =>
                                        m['sender_id'] != _deviceId &&
                                        (m['is_read'] as bool?) != true)
                                    .length;

                                final otherDevices = allDevices
                                    .where((d) => d['device_id'] != _deviceId)
                                    .toList();
                                final roomDevices = _isAdmin
                                    ? otherDevices
                                        .where((d) =>
                                            d['allowed_room'] == thread.id)
                                        .toList()
                                    : otherDevices
                                        .where(
                                            (d) => (d['is_admin'] as bool?) == true)
                                        .toList();

                                final isTypingHere = otherDevices.any(
                                  (d) => d['typing_room'] == thread.id,
                                );
                                final isOnlineHere =
                                    roomDevices.any(_isDeviceOnline);

                                String subtitleText = 'Tap to open live chat';
                                if (isTypingHere) {
                                  subtitleText = 'typing...';
                                } else if (lastMsg != null) {
                                  final txt =
                                      (lastMsg['text'] as String?) ?? '';
                                  final hasImg =
                                      (lastMsg['image_url'] as String?)
                                              ?.isNotEmpty ==
                                          true;
                                  final body = txt.isNotEmpty
                                      ? txt
                                      : (hasImg ? '📷 Photo' : 'Message');
                                  final prefix =
                                      lastMsg['sender_id'] == _deviceId
                                          ? 'You: '
                                          : '';
                                  subtitleText = '$prefix$body';
                                }

                                final timeText = lastMsg != null
                                    ? _formatShortTime(
                                        lastMsg['created_at'] as String?)
                                    : '';

                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  onLongPress: () => _showThreadOptions(thread),
                                  leading: Stack(
                                    children: [
                                      CircleAvatar(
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
                                      if (isOnlineHere)
                                        Positioned(
                                          right: 1,
                                          bottom: 1,
                                          child: Container(
                                            width: 13,
                                            height: 13,
                                            decoration: BoxDecoration(
                                              color: const Color(0xFF56A876),
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: p.bg,
                                                width: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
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
                                    subtitleText,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: isTypingHere
                                          ? p.accent
                                          : p.textMuted,
                                      fontWeight: isTypingHere
                                          ? FontWeight.w600
                                          : FontWeight.normal,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                  trailing: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      if (timeText.isNotEmpty)
                                        Text(
                                          timeText,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: unreadCount > 0
                                                ? p.accent
                                                : p.textMuted,
                                            fontWeight: unreadCount > 0
                                                ? FontWeight.w600
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      if (unreadCount > 0) ...[
                                        const SizedBox(height: 5),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 7,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: p.accent,
                                            borderRadius:
                                                BorderRadius.circular(12),
                                          ),
                                          child: Text(
                                            unreadCount > 99
                                                ? '99+'
                                                : '$unreadCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  onTap: () => _openChatRoom(thread),
                                );
                              },
                            );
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
  final bool isAdmin;
  final _UiSettings settings;
  final VoidCallback onThemeChanged;

  const _ChatRoomScreen({
    required this.thread,
    required this.deviceId,
    required this.isAdmin,
    required this.settings,
    required this.onThemeChanged,
  });

  @override
  State<_ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<_ChatRoomScreen> {
  final _supabase = Supabase.instance.client;
  final TextEditingController _messageController = TextEditingController();
  final TextEditingController _chatSearchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  Map<String, dynamic>? _replyingTo;
  Timer? _typingTimer;
  bool _isUploadingImage = false;
  bool _isSearching = false;
  String _chatSearchQuery = '';
  int _lastRenderedCount = 0;
  final Set<String> _markedReadIds = {};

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

  Future<void> _markUnreadAsRead(ChatRows messages) async {
    final unread = messages
        .where((m) =>
            m['sender_id'] != widget.deviceId &&
            (m['is_read'] as bool?) != true &&
            !_markedReadIds.contains(m['id'] as String))
        .toList();

    if (unread.isEmpty) return;
    for (final m in unread) {
      _markedReadIds.add(m['id'] as String);
    }

    try {
      await _supabase
          .from('private_messages')
          .update({'is_read': true})
          .eq('room_id', widget.thread.id)
          .neq('sender_id', widget.deviceId);
    } catch (_) {}
  }

  Future<void> _clearRoomMessages() async {
    try {
      await _supabase
          .from('private_messages')
          .delete()
          .eq('room_id', widget.thread.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not clear chat: $e')),
        );
      }
    }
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
      final safeExt =
          (ext == 'png' || ext == 'webp' || ext == 'jpg' || ext == 'jpeg')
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

  void _scrollToBottom({bool jump = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent + 120;
      if (jump) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      } else {
        _scrollController.animateTo(
          target,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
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
    final text = (msg['text'] as String?) ?? '';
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
              if (text.isNotEmpty)
                ListTile(
                  leading: Icon(Icons.copy_rounded, color: p.textDark),
                  title: Text('Copy text', style: TextStyle(color: p.textDark)),
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: text));
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Copied to clipboard'),
                        duration: Duration(seconds: 1),
                      ),
                    );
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

  Widget _buildPresenceSubtitle(_ChatThemePalette p) {
    return StreamBuilder<ChatRows>(
      stream: _supabase.from('device_access').stream(primaryKey: ['device_id']),
      builder: (ctx, snap) {
        if (!snap.hasData) {
          return Text(
            'live sync',
            style: TextStyle(fontSize: 11.5, color: p.textMuted),
          );
        }
        final others =
            snap.data!.where((d) => d['device_id'] != widget.deviceId).toList();

        List<Map<String, dynamic>> targets;
        if (widget.isAdmin) {
          final roomMatches =
              others.where((d) => d['allowed_room'] == widget.thread.id).toList();
          targets = roomMatches.isNotEmpty ? roomMatches : others;
        } else {
          final admins =
              others.where((d) => (d['is_admin'] as bool?) == true).toList();
          targets = admins.isNotEmpty ? admins : others;
        }

        final typingHere = targets.any(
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

        final anyOnline = targets.any(_isDeviceOnline);
        if (anyOnline) {
          return const Text(
            'online',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF56A876),
              fontWeight: FontWeight.w500,
            ),
          );
        }

        String? latestIso;
        DateTime? latestDt;
        for (final d in targets) {
          final iso = d['last_seen'] as String?;
          final dt = iso != null ? DateTime.tryParse(iso) : null;
          if (dt != null && (latestDt == null || dt.isAfter(latestDt))) {
            latestDt = dt;
            latestIso = iso;
          }
        }

        return Text(
          _formatLastSeen(latestIso, false),
          style: TextStyle(fontSize: 11.5, color: p.textMuted),
        );
      },
    );
  }

  @override
  void dispose() {
    _typingTimer?.cancel();
    _setTypingRoom(null);
    _messageController.dispose();
    _chatSearchController.dispose();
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
          title: _isSearching
              ? TextField(
                  controller: _chatSearchController,
                  autofocus: true,
                  style: TextStyle(color: p.textDark, fontSize: 15),
                  onChanged: (v) => setState(() => _chatSearchQuery = v.trim()),
                  decoration: InputDecoration(
                    hintText: 'Search in chat...',
                    hintStyle: TextStyle(color: p.textMuted),
                    border: InputBorder.none,
                  ),
                )
              : Row(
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
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.thread.name,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: p.textDark,
                            ),
                          ),
                          _buildPresenceSubtitle(p),
                        ],
                      ),
                    ),
                  ],
                ),
          actions: _isSearching
              ? [
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: p.textDark),
                    onPressed: () {
                      setState(() {
                        _isSearching = false;
                        _chatSearchQuery = '';
                        _chatSearchController.clear();
                      });
                    },
                  ),
                ]
              : [
                  IconButton(
                    tooltip: 'Search messages',
                    icon: Icon(Icons.search_rounded, color: p.textDark),
                    onPressed: () => setState(() => _isSearching = true),
                  ),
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
                      onClearChat: _clearRoomMessages,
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
                    final allMessages = snapshot.data!;
                    _markUnreadAsRead(allMessages);

                    final messages = _chatSearchQuery.isEmpty
                        ? allMessages
                        : allMessages.where((m) {
                            final txt =
                                ((m['text'] as String?) ?? '').toLowerCase();
                            return txt.contains(_chatSearchQuery.toLowerCase());
                          }).toList();

                    if (_chatSearchQuery.isEmpty &&
                        allMessages.length > _lastRenderedCount) {
                      final isInitialLoad = _lastRenderedCount == 0;
                      _lastRenderedCount = allMessages.length;
                      _scrollToBottom(jump: isInitialLoad);
                    } else if (_chatSearchQuery.isEmpty) {
                      _lastRenderedCount = allMessages.length;
                    }

                    if (messages.isEmpty) {
                      return Center(
                        child: Text(
                          _chatSearchQuery.isNotEmpty
                              ? 'No matching messages'
                              : 'Say hi to ${widget.thread.name}',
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
    final isRead = (msg['is_read'] as bool?) ?? false;
    final time = _formatShortTime(msg['created_at'] as String?);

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
                      child: GestureDetector(
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  _FullScreenImageScreen(imageUrl: imageUrl),
                            ),
                          );
                        },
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
                          isRead ? Icons.done_all_rounded : Icons.done_rounded,
                          size: 14,
                          color: isRead ? p.accent : p.textMuted,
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

class _FullScreenImageScreen extends StatelessWidget {
  final String imageUrl;

  const _FullScreenImageScreen({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.8,
          maxScale: 4.0,
          child: Image.network(
            imageUrl,
            fit: BoxFit.contain,
            loadingBuilder: (_, child, progress) {
              if (progress == null) return child;
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            },
            errorBuilder: (_, __, ___) => const Icon(
              Icons.broken_image_outlined,
              color: Colors.white54,
              size: 48,
            ),
          ),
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
