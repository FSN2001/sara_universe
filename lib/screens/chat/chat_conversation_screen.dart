import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/config/dev_mode_config.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_message.dart';
import '../../services/chat_service.dart';

class ChatConversationScreen extends StatefulWidget {
  final String conversationId;
  final String peerId;
  final String peerName;
  final String peerRole;
  final String peerDepartment;
  final String? peerAvatar;
  final ChatService? chatService;

  const ChatConversationScreen({
    super.key,
    required this.conversationId,
    required this.peerId,
    required this.peerName,
    required this.peerRole,
    required this.peerDepartment,
    this.peerAvatar,
    this.chatService,
  });

  @override
  State<ChatConversationScreen> createState() => _ChatConversationScreenState();
}

class _ChatConversationScreenState extends State<ChatConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final ChatService _chatService;

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _isSending = false;
  bool _isPeerBlocked = false;
  bool _isSearching = false;
  String? _errorMessage;
  String _searchFilter = '';
  RealtimeChannel? _realtimeChannel;
  static const int _pageSize = 50;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _loadMessages();
    _subscribeRealtime();
  }

  void _subscribeRealtime() {
    _realtimeChannel = _chatService.subscribeToMessages(
      conversationId: widget.conversationId,
      onInsert: (incoming) {
        if (!mounted) return;
        final exists = _messages.any((m) => m.id == incoming.id);
        if (!exists) {
          setState(() {
            _messages.add(incoming);
            _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
          });
          _scrollToBottom();
        }
        if (incoming.senderId == widget.peerId && !incoming.isRead) {
          _chatService.markAsRead(widget.conversationId);
        }
      },
      onUpdate: (updated) {
        if (!mounted) return;
        final idx = _messages.indexWhere((m) => m.id == updated.id);
        if (idx != -1) {
          setState(() => _messages[idx] = updated);
        }
      },
    );
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final isBlocked = await _chatService.isUserBlocked(widget.peerId);
      final msgs = await _chatService.getMessages(
        widget.conversationId,
        limit: _pageSize,
        offset: 0,
      );
      await _chatService.markAsRead(widget.conversationId);

      if (!mounted) return;
      setState(() {
        _isPeerBlocked = isBlocked;
        _messages = msgs;
        _hasMore = msgs.length >= _pageSize;
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _loadOlderMessages() async {
    if (_isLoadingMore || !_hasMore) return;
    setState(() => _isLoadingMore = true);
    try {
      final older = await _chatService.getMessages(
        widget.conversationId,
        limit: _pageSize,
        offset: _messages.length,
      );
      if (!mounted) return;
      setState(() {
        final existingIds = _messages.map((m) => m.id).toSet();
        final uniqueOlder = older.where((m) => !existingIds.contains(m.id)).toList();
        _messages.insertAll(0, uniqueOlder);
        _messages.sort((a, b) => a.timestamp.compareTo(b.timestamp));
        _hasMore = older.length >= _pageSize;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _handleSend() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    _messageController.clear();
    setState(() => _isSending = true);

    try {
      final newMsg = await _chatService.sendMessage(
        conversationId: widget.conversationId,
        receiverId: widget.peerId,
        content: text,
      );

      if (!mounted) return;
      setState(() {
        if (!_messages.any((m) => m.id == newMsg.id)) {
          _messages.add(newMsg);
        }
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _handleBlockUser() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Block ${widget.peerName}?'),
        content: const Text(
          'Blocked users will not be able to message you or view your updates. You can unblock them later.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Block', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _chatService.blockUser(widget.peerId);
      if (!mounted) return;
      setState(() => _isPeerBlocked = true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.peerName} has been blocked.')),
      );
    }
  }

  Future<void> _handleReportUser() async {
    final reasonController = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Report ${widget.peerName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Please state the reason for reporting this user:', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Inappropriate message, spam, harassment...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Submit Report', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true && reasonController.text.trim().isNotEmpty) {
      await _chatService.reportUser(widget.peerId, reasonController.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your report has been submitted to campus administrators.')),
      );
    }
  }

  Future<void> _handleClearChat() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Conversation?'),
        content: const Text('Are you sure you want to delete all messages in this conversation?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _chatService.clearConversation(widget.conversationId);
      if (!mounted) return;
      _loadMessages();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.peerRole == 'student';
    final displayedMessages = _searchFilter.trim().isEmpty
        ? _messages
        : _messages.where((m) => m.content.toLowerCase().contains(_searchFilter.trim().toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search in conversation...',
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() => _searchFilter = val),
              )
            : Row(
                children: [
                  Stack(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: isStudent
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : AppColors.secondary.withValues(alpha: 0.15),
                        child: Text(
                          widget.peerName.isNotEmpty ? widget.peerName[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isStudent ? AppColors.primary : AppColors.secondary,
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: AppColors.success,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 1.5),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.peerName,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                        Row(
                          children: [
                            Text(
                              DevModeConfig.isDummyAuthMode
                                  ? 'Local Dev Chat'
                                  : 'Realtime Connected Chat',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.success,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchFilter = '';
              });
            },
          ),
          PopupMenuButton<String>(
            onSelected: (val) {
              if (val == 'block') _handleBlockUser();
              if (val == 'report') _handleReportUser();
              if (val == 'clear') _handleClearChat();
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'clear',
                child: Row(
                  children: [
                    Icon(Icons.delete_sweep_outlined, size: 18, color: AppColors.textPrimary),
                    SizedBox(width: 8),
                    Text('Clear Conversation'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'report',
                child: Row(
                  children: [
                    Icon(Icons.flag_outlined, size: 18, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Report User'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'block',
                child: Row(
                  children: [
                    const Icon(Icons.block, size: 18, color: AppColors.error),
                    const SizedBox(width: 8),
                    Text(_isPeerBlocked ? 'Blocked' : 'Block User'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Connection Security Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            color: const Color(0xFFF0FDF4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.lock_outline_rounded, size: 13, color: AppColors.success),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    DevModeConfig.isDummyAuthMode
                        ? 'Dev mode chat • Stored locally on device'
                        : 'Private accepted-connection chat • Synced in real time',
                    style: const TextStyle(fontSize: 11, color: AppColors.success, fontWeight: FontWeight.w500),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          if (_errorMessage != null)
            Container(
              color: AppColors.error.withValues(alpha: 0.1),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.wifi_off_rounded, color: AppColors.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(fontSize: 12, color: AppColors.error),
                    ),
                  ),
                  TextButton(
                    onPressed: _loadMessages,
                    child: const Text('Retry', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          if (_isPeerBlocked)
            Container(
              color: AppColors.error.withValues(alpha: 0.1),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: const Row(
                children: [
                  Icon(Icons.block, color: AppColors.error, size: 18),
                  SizedBox(width: 8),
                  Text('You have blocked this user. Messaging is disabled.', style: TextStyle(fontSize: 12, color: AppColors.error)),
                ],
              ),
            ),

          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : displayedMessages.isEmpty
                    ? _buildEmptyChat()
                    : RefreshIndicator(
                        onRefresh: _loadMessages,
                        child: ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(16),
                          itemCount: displayedMessages.length + (_hasMore && _searchFilter.isEmpty ? 1 : 0),
                          itemBuilder: (ctx, i) {
                            if (_hasMore && _searchFilter.isEmpty && i == 0) {
                              return Center(
                                child: TextButton(
                                  onPressed: _isLoadingMore ? null : _loadOlderMessages,
                                  child: Text(_isLoadingMore ? 'Loading...' : 'Load older messages'),
                                ),
                              );
                            }
                            final msgIndex = (_hasMore && _searchFilter.isEmpty) ? i - 1 : i;
                            final msg = displayedMessages[msgIndex];
                            final myId = _chatService.currentUserId;
                            final isMe = myId != null ? msg.senderId == myId : msg.senderId != widget.peerId;
                            return _buildMessageBubble(msg, isMe);
                          },
                        ),
                      ),
          ),

          // Message Input Field
          if (!_isPeerBlocked)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: 'Write a professional message...',
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        ),
                        onSubmitted: (_) => _handleSend(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: AppColors.primary,
                      radius: 20,
                      child: IconButton(
                        icon: _isSending
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                        onPressed: _handleSend,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isMe ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(isMe ? 14 : 2),
            bottomRight: Radius.circular(isMe ? 2 : 14),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              msg.content,
              style: TextStyle(
                color: isMe ? Colors.white : AppColors.textPrimary,
                fontSize: 14,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _formatTime(msg.timestamp),
                  style: TextStyle(
                    fontSize: 10,
                    color: isMe ? Colors.white70 : AppColors.textMuted,
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 4),
                  Icon(
                    msg.isRead ? Icons.done_all : Icons.done,
                    size: 14,
                    color: msg.isRead ? Colors.lightBlueAccent : Colors.white70,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(DateTime time) {
    final hour = time.hour > 12 ? time.hour - 12 : (time.hour == 0 ? 12 : time.hour);
    final period = time.hour >= 12 ? 'PM' : 'AM';
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute $period';
  }

  Widget _buildEmptyChat() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline_rounded, size: 56, color: AppColors.primary.withValues(alpha: 0.4)),
            const SizedBox(height: 14),
            Text(
              'Start Conversation with ${widget.peerName}',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            const Text(
              'Exchange thoughts, mentorship queries, project discussions, and campus updates.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
