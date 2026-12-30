import 'package:flutter/material.dart';
import 'notes_screen.dart';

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

class PrivateSpaceScreen extends StatefulWidget {
  const PrivateSpaceScreen({super.key});

  @override
  State<PrivateSpaceScreen> createState() => _PrivateSpaceScreenState();
}

class _PrivateSpaceScreenState extends State<PrivateSpaceScreen> {
  // Soft pastel palette
  static const Color _bgColor = Color(0xFFF8F6F2);
  static const Color _appBarColor = Color(0xFFFFFFFF);
  static const Color _myBubbleColor = Color(0xFFD8E8DF); // Soft sage
  static const Color _otherBubbleColor = Color(0xFFFFFFFF); // Warm white
  static const Color _accentColor = Color(0xFF5B8A72); // Muted forest sage
  static const Color _textDark = Color(0xFF2B2D2F);
  static const Color _textMuted = Color(0xFF7B8085);

  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _isOnline = true;
  String _lastSeenText = 'last seen today at 1:42 PM';
  _ChatMessage? _replyingTo;

  final List<_ChatMessage> _messages = [
    const _ChatMessage(
      id: '1',
      text: 'Hey! Everything is ready here. Long-press any message to reply, react, or delete.',
      isMe: false,
      time: '1:40 PM',
    ),
    const _ChatMessage(
      id: '2',
      text: 'Looks so clean and calm. And the book icon jumps straight to 11th & 12th Notes.',
      isMe: true,
      time: '1:41 PM',
      reaction: '❤️',
    ),
  ];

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
      _messages.add(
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
      _messages.removeWhere((m) => m.id == id);
      if (_replyingTo?.id == id) _replyingTo = null;
    });
  }

  void _setReaction(String id, String emoji) {
    setState(() {
      final index = _messages.indexWhere((m) => m.id == id);
      if (index != -1) {
        final current = _messages[index];
        _messages[index] = current.reaction == emoji
            ? current.copyWith(clearReaction: true)
            : current.copyWith(reaction: emoji);
      }
    });
  }

  void _confirmClearChat() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Clear chat?',
          style: TextStyle(color: _textDark, fontWeight: FontWeight.w600),
        ),
        content: const Text(
          'All messages in this view will be removed immediately.',
          style: TextStyle(color: _textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel', style: TextStyle(color: _textMuted)),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _messages.clear();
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
    final reactions = ['❤️', '😊', '👍', '✨', '😂'];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Quick reaction row (Instagram-style)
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
                        color: selected
                            ? _myBubbleColor
                            : const Color(0xFFF3F1ED),
                        shape: BoxShape.circle,
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 22)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              const Divider(height: 1, color: Color(0xFFECEAE4)),
              ListTile(
                leading: const Icon(Icons.reply_rounded, color: _accentColor),
                title: const Text('Reply', style: TextStyle(color: _textDark)),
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

  void _openNotesPanic() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const NotesScreen()),
    );
  }

  void _lockAndExit() {
    Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        brightness: Brightness.light,
        scaffoldBackgroundColor: _bgColor,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _accentColor,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _appBarColor,
          surfaceTintColor: Colors.transparent,
          elevation: 0.5,
          automaticallyImplyLeading: false,
          titleSpacing: 16,
          title: Row(
            children: [
              CircleAvatar(
                radius: 19,
                backgroundColor: _myBubbleColor,
                child: const Icon(
                  Icons.eco_rounded,
                  color: _accentColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Notes Sync',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: _textDark,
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
                        _isOnline ? 'Online' : _lastSeenText,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textMuted,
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
              tooltip: '11th & 12th Notes',
              icon: const Icon(Icons.menu_book_outlined, color: _textDark),
              onPressed: _openNotesPanic,
            ),
            IconButton(
              tooltip: 'Lock',
              icon: const Icon(Icons.lock_outline_rounded, color: _textDark),
              onPressed: _lockAndExit,
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert_rounded, color: _textDark),
              color: Colors.white,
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
                      _lastSeenText = 'last seen today at ${_formatNow()}';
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
                        color: _textDark,
                      ),
                      const SizedBox(width: 10),
                      Text(_isOnline ? 'Show Last Seen' : 'Show Online'),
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
        body: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 42,
                            color: _textMuted.withOpacity(0.45),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Quiet and clean.',
                            style: TextStyle(color: _textMuted, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      itemCount: _messages.length,
                      itemBuilder: (context, index) {
                        final msg = _messages[index];
                        return _buildMessageBubble(msg);
                      },
                    ),
            ),

            // Reply preview bar
            if (_replyingTo != null)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: const Border(
                    left: BorderSide(color: _accentColor, width: 3.5),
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
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: _accentColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _replyingTo!.text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: _textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded,
                          size: 18, color: _textMuted),
                      onPressed: () => setState(() => _replyingTo = null),
                    ),
                  ],
                ),
              ),

            // Bottom message input bar
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(26),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: TextField(
                          controller: _messageController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _sendMessage(),
                          style: const TextStyle(color: _textDark, fontSize: 15),
                          decoration: const InputDecoration(
                            hintText: 'Message...',
                            hintStyle: TextStyle(color: _textMuted),
                            border: InputBorder.none,
                            contentPadding: EdgeInsets.symmetric(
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
                        decoration: const BoxDecoration(
                          color: _accentColor,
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
    );
  }

  Widget _buildMessageBubble(_ChatMessage msg) {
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
                color: msg.isMe ? _myBubbleColor : _otherBubbleColor,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(msg.isMe ? 18 : 4),
                  bottomRight: Radius.circular(msg.isMe ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.03),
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
                        border: const Border(
                          left: BorderSide(color: _accentColor, width: 3),
                        ),
                      ),
                      child: Text(
                        msg.replyToText!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: _textMuted,
                        ),
                      ),
                    ),
                  Text(
                    msg.text,
                    style: const TextStyle(
                      fontSize: 15,
                      height: 1.35,
                      color: _textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        msg.time,
                        style: const TextStyle(
                          fontSize: 11,
                          color: _textMuted,
                        ),
                      ),
                      if (msg.isMe) ...[
                        const SizedBox(width: 4),
                        Icon(
                          Icons.done_all_rounded,
                          size: 14,
                          color: msg.isSeen
                              ? const Color(0xFF4B8E6D)
                              : _textMuted,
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
                    color: Colors.white,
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
