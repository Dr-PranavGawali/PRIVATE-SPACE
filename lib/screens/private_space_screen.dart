import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'notes_screen.dart';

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
  int themeIndex;
  double fontSize;
  double bubbleRadius;
  String headerTitle;

  _UiSettings({
    this.themeIndex = 0,
    this.fontSize = 15.0,
    this.bubbleRadius = 18.0,
    this.headerTitle = 'Notes Sync',
  });

  _ChatThemePalette get palette => _kThemes[themeIndex];
}

class _ChatMessage {
  final String id;
  final String text;
  final bool isMe;
  final String time;
  final String? replyToText;
  final String? reaction;
  final bool isSeen;

  const _ChatMessage({
    required this.id,
    required this.text,
    required this.isMe,
    required this.time,
    this.replyToText,
    this.reaction,
    this.isSeen = true,
  });

  _ChatMessage copyWith({
    String? reaction,
    bool clearReaction = false,
  }) {
    return _ChatMessage(
      id: id,
      text: text,
      isMe: isMe,
      time: time,
      replyToText: replyToText,
      reaction: clearReaction ? null : (reaction ?? this.reaction),
      isSeen: isSeen,
    );
  }
}

class _ChatThread {
  final String id;
  String name; // Editable nickname
  String initial;
  final Color avatarColor;
  final bool isOnline;
  String lastSeenText;
  String? wallpaperPath; // Local gallery image path
  final List<_ChatMessage> messages;

  _ChatThread({
    required this.id,
    required this.name,
    required this.initial,
    required this.avatarColor,
    this.isOnline = true,
    this.lastSeenText = 'last seen today',
    this.wallpaperPath,
    List<_ChatMessage>? messages,
  }) : messages = messages ?? [];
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
                      color: p.textMuted.withOpacity(0.35),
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

                // 1. Nickname (inside chat) or Header Title (on hub)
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
                    hintText: activeThread != null
                        ? 'Enter nickname'
                        : 'Notes Sync',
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

                // 2. Theme Colors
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

                // 3. Gallery Wallpaper Picker (when inside a chat)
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
                          icon: const Icon(Icons.photo_library_outlined, size: 18),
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

                // 4. Bubble Corners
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

                // 5. Text Size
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
  final _UiSettings _settings = _UiSettings();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<_ChatThread> _threads = [
    _ChatThread(
      id: 'tannu',
      name: 'Tannu',
      initial: 'T',
      avatarColor: const Color(0xFFF2D7D9),
      isOnline: true,
      lastSeenText: 'last seen today at 2:10 PM',
      messages: [
        const _ChatMessage(
          id: 't1',
          text: 'Hey, I checked the Physics notes too.',
          isMe: false,
          time: '2:08 PM',
        ),
        const _ChatMessage(
          id: 't2',
          text: 'Nice! Swipe right on any message to reply.',
          isMe: true,
          time: '2:09 PM',
          reaction: '❤️',
        ),
      ],
    ),
    _ChatThread(
      id: 'friend_1',
      name: 'Friend 1',
      initial: 'F',
      avatarColor: const Color(0xFFD8E8DF),
      isOnline: false,
      lastSeenText: 'last seen today at 1:15 PM',
      messages: [
        const _ChatMessage(
          id: 'f1',
          text: 'Bro send the assignment pdf when free.',
          isMe: false,
          time: '1:10 PM',
        ),
      ],
    ),
  ];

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
          'New Chat',
          style: TextStyle(color: p.textDark, fontWeight: FontWeight.w600),
        ),
        content: TextField(
          controller: nameController,
          autofocus: true,
          style: TextStyle(color: p.textDark),
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            hintText: 'Enter name',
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
              setState(() {
                _threads.add(
                  _ChatThread(
                    id: DateTime.now().microsecondsSinceEpoch.toString(),
                    name: name,
                    initial: name[0].toUpperCase(),
                    avatarColor: palette[_threads.length % palette.length],
                    isOnline: false,
                    lastSeenText: 'offline',
                  ),
                );
              });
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
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = _settings.palette;
    final filtered = _threads.where((t) {
      return t.name.toLowerCase().contains(_searchQuery.toLowerCase());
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
            IconButton(
              tooltip: 'Customize UI',
              icon: Icon(Icons.palette_outlined, color: p.textDark),
              onPressed: () =>
                  _showCustomizeSheet(context, _settings, () => setState(() {})),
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
                        color: p.textMuted.withOpacity(0.16),
                      ),
                      itemBuilder: (context, index) {
                        final thread = filtered[index];
                        final lastMsg = thread.messages.isNotEmpty
                            ? thread.messages.last
                            : null;
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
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
                              if (thread.isOnline)
                                Positioned(
                                  right: 1,
                                  bottom: 1,
                                  child: Container(
                                    width: 12,
                                    height: 12,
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
                            lastMsg?.text ?? 'No messages yet',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 13.5,
                            ),
                          ),
                          trailing: Text(
                            lastMsg?.time ?? '',
                            style: TextStyle(
                              color: p.textMuted,
                              fontSize: 11.5,
                            ),
                          ),
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => _ChatRoomScreen(
                                  thread: thread,
                                  settings: _settings,
                                  onThemeChanged: () => setState(() {}),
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
        floatingActionButton: FloatingActionButton(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          onPressed: _showAddChatDialog,
          tooltip: 'Add chat',
          child: const Icon(Icons.person_add_alt_1_rounded),
        ),
      ),
    );
  }
}

class _ChatRoomScreen extends StatefulWidget {
  final _ChatThread thread;
  final _UiSettings settings;
  final VoidCallback onThemeChanged;

  const _ChatRoomScreen({
    required this.thread,
    required this.settings,
    required this.onThemeChanged,
  });

  @override
  State<_ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends State<_ChatRoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  late bool _isOnline;
  _ChatMessage? _replyingTo;

  @override
  void initState() {
    super.initState();
    _isOnline = widget.thread.isOnline;
  }

  String _formatNow() {
    final now = TimeOfDay.now();
    final hour = now.hourOfPeriod == 0 ? 12 : now.hourOfPeriod;
    final minute = now.minute.toString().padLeft(2, '0');
    final period = now.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  void _sendMessage() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    setState(() {
      widget.thread.messages.add(
        _ChatMessage(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          text: text,
          isMe: true,
          time: _formatNow(),
          replyToText: _replyingTo?.text,
        ),
      );
      _messageController.clear();
      _replyingTo = null;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _deleteMessage(String id) {
    setState(() {
      widget.thread.messages.removeWhere((m) => m.id == id);
      if (_replyingTo?.id == id) _replyingTo = null;
    });
  }

  void _setReaction(String id, String emoji) {
    setState(() {
      final index = widget.thread.messages.indexWhere((m) => m.id == id);
      if (index != -1) {
        final current = widget.thread.messages[index];
        widget.thread.messages[index] = current.reaction == emoji
            ? current.copyWith(clearReaction: true)
            : current.copyWith(reaction: emoji);
      }
    });
  }

  void _confirmClearChat() {
    final p = widget.settings.palette;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.appBar,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Clear chat?',
          style: TextStyle(color: p.textDark, fontWeight: FontWeight.w600),
        ),
        content: Text(
          'All messages with ${widget.thread.name} will be removed.',
          style: TextStyle(color: p.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Cancel', style: TextStyle(color: p.textMuted)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                widget.thread.messages.clear();
                _replyingTo = null;
              });
              Navigator.pop(ctx);
            },
            child: const Text(
              'Clear',
              style: TextStyle(
                color: Color(0xFFC85A53),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showMessageActions(_ChatMessage msg) {
    final p = widget.settings.palette;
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
                  final selected = msg.reaction == emoji;
                  return InkWell(
                    borderRadius: BorderRadius.circular(30),
                    onTap: () {
                      Navigator.pop(ctx);
                      _setReaction(msg.id, emoji);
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
              Divider(height: 1, color: p.textMuted.withOpacity(0.2)),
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
                  msg.isMe ? 'Unsend / Delete' : 'Delete for me',
                  style: const TextStyle(color: Color(0xFFC85A53)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _deleteMessage(msg.id);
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
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.settings.palette;
    final messages = widget.thread.messages;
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
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _isOnline
                              ? const Color(0xFF56A876)
                              : const Color(0xFFB5B9BD),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _isOnline ? 'Online' : widget.thread.lastSeenText,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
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
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: p.textDark),
              color: p.appBar,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) {
                if (value == 'clear') {
                  _confirmClearChat();
                } else if (value == 'toggle_status') {
                  setState(() {
                    _isOnline = !_isOnline;
                    if (!_isOnline) {
                      widget.thread.lastSeenText =
                          'last seen today at ${_formatNow()}';
                    }
                  });
                }
              },
              itemBuilder: (ctx) => [
                PopupMenuItem(
                  value: 'toggle_status',
                  child: Row(
                    children: [
                      Icon(
                        _isOnline
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        size: 19,
                        color: p.textDark,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        _isOnline ? 'Show Last Seen' : 'Show Online',
                        style: TextStyle(color: p.textDark),
                      ),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'clear',
                  child: Row(
                    children: [
                      Icon(
                        Icons.cleaning_services_outlined,
                        size: 19,
                        color: Color(0xFFC85A53),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Clear Chat',
                        style: TextStyle(color: Color(0xFFC85A53)),
                      ),
                    ],
                  ),
                ),
              ],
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
                      p.bg.withOpacity(p.isDark ? 0.45 : 0.25),
                      BlendMode.srcATop,
                    ),
                  ),
                )
              : null,
          child: Column(
            children: [
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: Text(
                          'Say hi to ${widget.thread.name}',
                          style: TextStyle(color: p.textMuted, fontSize: 14),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          return _SwipeToReplyBubble(
                            accentColor: p.accent,
                            onSwipeReply: () {
                              HapticFeedback.lightImpact();
                              setState(() => _replyingTo = messages[index]);
                            },
                            child: _buildMessageBubble(messages[index], p),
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
                              _replyingTo!.isMe ? 'Replying to you' : 'Replying',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.accent,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _replyingTo!.text,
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
                                color: Colors.black.withOpacity(0.05),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: _messageController,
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

  Widget _buildMessageBubble(_ChatMessage msg, _ChatThemePalette p) {
    final r = widget.settings.bubbleRadius;
    return GestureDetector(
      onLongPress: () => _showMessageActions(msg),
      child: Align(
        alignment: msg.isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: EdgeInsets.only(
                top: 4,
                bottom: msg.reaction != null ? 14 : 6,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              constraints: BoxConstraints(
                maxWidth: MediaQuery.of(context).size.width * 0.78,
              ),
              decoration: BoxDecoration(
                color: msg.isMe ? p.myBubble : p.otherBubble,
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(r),
                  topRight: Radius.circular(r),
                  bottomLeft: Radius.circular(msg.isMe ? r : 4),
                  bottomRight: Radius.circular(msg.isMe ? 4 : r),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (msg.replyToText != null)
                    Container(
                      margin: const EdgeInsets.only(bottom: 6),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.045),
                        borderRadius: BorderRadius.circular(8),
                        border: Border(
                          left: BorderSide(color: p.accent, width: 3),
                        ),
                      ),
                      child: Text(
                        msg.replyToText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.textMuted,
                        ),
                      ),
                    ),
                  Text(
                    msg.text,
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
                        msg.time,
                        style: TextStyle(
                          fontSize: 11,
                          color: p.textMuted,
                        ),
                      ),
                      if (msg.isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: msg.isSeen ? p.accent : p.textMuted,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            if (msg.reaction != null)
              Positioned(
                bottom: 2,
                right: msg.isMe ? 8 : null,
                left: msg.isMe ? null : 8,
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
                        color: Colors.black.withOpacity(0.08),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: Text(
                    msg.reaction!,
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Smooth WhatsApp/Instagram-style swipe-right-to-reply wrapper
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
                    color: widget.accentColor.withOpacity(0.16),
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
