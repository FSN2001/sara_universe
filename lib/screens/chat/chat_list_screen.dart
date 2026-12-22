import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_conversation.dart';
import '../../services/chat_service.dart';
import '../../services/networking_service.dart';
import 'chat_conversation_screen.dart';

class ChatListScreen extends StatefulWidget {
  final ChatService? chatService;
  final NetworkingService? networkingService;

  const ChatListScreen({
    super.key,
    this.chatService,
    this.networkingService,
  });

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late final ChatService _chatService;
  late final NetworkingService _networkingService;

  List<ChatConversation> _conversations = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String _searchQuery = '';
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _chatService = widget.chatService ?? ChatService();
    _networkingService = widget.networkingService ?? NetworkingService();
    _loadConversations();
    _realtimeChannel = _chatService.subscribeToConversations(() {
      if (mounted) _loadConversations(silent: true);
    });
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadConversations({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      final list = await _chatService.getConversations();
      if (!mounted) return;
      setState(() {
        _conversations = list;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _openConversation(ChatConversation conv) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatConversationScreen(
          conversationId: conv.id,
          peerId: conv.peerId,
          peerName: conv.peerName,
          peerRole: conv.peerRole,
          peerDepartment: conv.peerDepartment,
          peerAvatar: conv.peerAvatar,
          chatService: _chatService,
        ),
      ),
    ).then((_) => _loadConversations());
  }

  Future<void> _startNewChat() async {
    final connections = await _networkingService.getAcceptedConnections();
    if (!mounted) return;

    if (connections.isEmpty) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('No Accepted Connections'),
          content: const Text(
            'To maintain privacy and professional security, messaging is only allowed between accepted connections. Connect with peers or alumni mentors first!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Start a Conversation', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Select an accepted connection to message:', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
              const Divider(height: 20),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: connections.length,
                  itemBuilder: (c, i) {
                    final p = connections[i];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: p.isStudent ? AppColors.primary.withValues(alpha: 0.15) : AppColors.secondary.withValues(alpha: 0.15),
                        child: Text(p.fullName[0]),
                      ),
                      title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text('${p.department} • ${p.role.toUpperCase()}'),
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        try {
                          final convId = await _chatService.getOrCreateConversation(p.id);
                          if (!mounted) return;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ChatConversationScreen(
                                conversationId: convId,
                                peerId: p.id,
                                peerName: p.fullName,
                                peerRole: p.role,
                                peerDepartment: p.department,
                                peerAvatar: p.avatarUrl,
                                chatService: _chatService,
                              ),
                            ),
                          ).then((_) => _loadConversations());
                        } catch (e) {
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredConversations = _searchQuery.trim().isEmpty
        ? _conversations
        : _conversations.where((c) {
            final q = _searchQuery.trim().toLowerCase();
            return c.peerName.toLowerCase().contains(q) ||
                (c.lastMessage?.toLowerCase().contains(q) ?? false);
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search chats...',
                  border: InputBorder.none,
                ),
                onChanged: (val) => setState(() => _searchQuery = val),
              )
            : const Text('Messages'),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) _searchQuery = '';
              });
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.edit, color: Colors.white),
        label: const Text('New Message', style: TextStyle(color: Colors.white)),
        onPressed: _startNewChat,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : filteredConversations.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadConversations,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: filteredConversations.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 76),
                    itemBuilder: (ctx, i) {
                      final conv = filteredConversations[i];
                      final isStudent = conv.peerRole == 'student';

                      return ListTile(
                        onTap: () => _openConversation(conv),
                        tileColor: Colors.white,
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: isStudent
                              ? AppColors.primary.withValues(alpha: 0.15)
                              : AppColors.secondary.withValues(alpha: 0.15),
                          child: Text(
                            conv.peerName.isNotEmpty ? conv.peerName[0].toUpperCase() : '?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isStudent ? AppColors.primary : AppColors.secondary,
                            ),
                          ),
                        ),
                        title: Row(
                          children: [
                            Expanded(
                              child: Text(
                                conv.peerName,
                                style: TextStyle(
                                  fontWeight: conv.unreadCount > 0 ? FontWeight.bold : FontWeight.w600,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            if (conv.lastMessageTime != null)
                              Text(
                                _formatRelativeTime(conv.lastMessageTime!),
                                style: TextStyle(
                                  fontSize: 11,
                                  color: conv.unreadCount > 0 ? AppColors.primary : AppColors.textMuted,
                                  fontWeight: conv.unreadCount > 0 ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                          ],
                        ),
                        subtitle: Row(
                          children: [
                            Expanded(
                              child: Text(
                                conv.lastMessage ?? 'No messages yet',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: conv.unreadCount > 0 ? AppColors.textPrimary : AppColors.textSecondary,
                                  fontWeight: conv.unreadCount > 0 ? FontWeight.w600 : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (conv.unreadCount > 0)
                              Container(
                                margin: const EdgeInsets.only(left: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppColors.primary,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  '${conv.unreadCount}',
                                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
    );
  }

  String _formatRelativeTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h';
    } else {
      return '${diff.inDays}d';
    }
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.mark_chat_unread_outlined, size: 64, color: AppColors.primary.withValues(alpha: 0.4)),
            const SizedBox(height: 16),
            const Text(
              'No Conversations Yet',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'Private messaging is enabled exclusively between accepted connections. Connect with peers or alumni mentors to start chatting.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _startNewChat,
              icon: const Icon(Icons.add_comment_outlined, size: 16),
              label: const Text('Start New Conversation'),
            ),
          ],
        ),
      ),
    );
  }
}
