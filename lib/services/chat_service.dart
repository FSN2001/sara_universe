import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/chat_conversation.dart';
import '../models/chat_message.dart';
import '../models/user_report.dart';
import '../repositories/interfaces/i_chat_repository.dart';
import 'dummy_auth_repository.dart';

class ChatService implements IChatRepository {
  static const String _messagesStorageKey = 'sara_dummy_chat_messages_v1';
  static const String _blockedUsersKey = 'sara_dummy_blocked_users_v1';
  static const String _userReportsKey = 'sara_dummy_user_reports_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<ChatMessage> _dummyMessages = [];
  final Set<String> _blockedUserIds = {};
  bool _isInitialized = false;

  ChatService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  /// Current active user ID (real Supabase Auth UUID or dev dummy ID).
  String? get currentUserId {
    if (DevModeConfig.isDummyAuthMode) {
      return _dummy.cachedActiveAccount?.id;
    }
    return _client.auth.currentUser?.id;
  }

  Future<void> _initLocal() async {
    if (_isInitialized) return;
    _prefs ??= await SharedPreferences.getInstance();

    final msgJson = _prefs!.getString(_messagesStorageKey);
    if (msgJson != null && msgJson.isNotEmpty) {
      try {
        final list = jsonDecode(msgJson) as List;
        _dummyMessages.clear();
        for (final item in list) {
          _dummyMessages.add(ChatMessage.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyMessages.clear();
      }
    }

    final blockedList = _prefs!.getStringList(_blockedUsersKey);
    if (blockedList != null) {
      _blockedUserIds.addAll(blockedList);
    }

    if (_dummyMessages.isEmpty) {
      _seedSampleConversations();
    }

    _isInitialized = true;
  }

  void _seedSampleConversations() {
    final now = DateTime.now();
    final convId = getConversationId('dummy-student-001', 'dummy-alumni-001');

    _dummyMessages.addAll([
      ChatMessage(
        id: 'msg-seed-001',
        conversationId: convId,
        senderId: 'dummy-student-001',
        senderName: 'Arun Kumar',
        receiverId: 'dummy-alumni-001',
        content: 'Hello Priya ma\'am, thank you for connecting! I am preparing for cloud infrastructure interviews.',
        timestamp: now.subtract(const Duration(days: 2, hours: 4)),
        isDelivered: true,
        isRead: true,
      ),
      ChatMessage(
        id: 'msg-seed-002',
        conversationId: convId,
        senderId: 'dummy-alumni-001',
        senderName: 'Priya Sharma',
        receiverId: 'dummy-student-001',
        content: 'Hi Arun! Great to connect with you. Have you explored containerization with Kubernetes yet?',
        timestamp: now.subtract(const Duration(days: 2, hours: 2)),
        isDelivered: true,
        isRead: true,
      ),
      ChatMessage(
        id: 'msg-seed-003',
        conversationId: convId,
        senderId: 'dummy-student-001',
        senderName: 'Arun Kumar',
        receiverId: 'dummy-alumni-001',
        content: 'Yes, I built a microservices project on Docker and deployed a test cluster on Azure!',
        timestamp: now.subtract(const Duration(days: 1)),
        isDelivered: true,
        isRead: true,
      ),
      ChatMessage(
        id: 'msg-seed-004',
        conversationId: convId,
        senderId: 'dummy-alumni-001',
        senderName: 'Priya Sharma',
        receiverId: 'dummy-student-001',
        content: 'Impressive! Let us schedule a mock technical review this weekend. Check my mentorship slots.',
        timestamp: now.subtract(const Duration(minutes: 45)),
        isDelivered: true,
        isRead: false,
      ),
    ]);

    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final list = _dummyMessages.map((m) => m.toJson()).toList();
    await _prefs!.setString(_messagesStorageKey, jsonEncode(list));
    await _prefs!.setStringList(_blockedUsersKey, _blockedUserIds.toList());
  }

  String getConversationId(String userA, String userB) {
    final list = [userA, userB]..sort();
    return 'conv-${list[0]}_${list[1]}';
  }

  /// Resolves or creates the canonical 1-to-1 conversation with an accepted connection.
  /// Enforces accepted connection & non-blocked status at the database level.
  Future<String> getOrCreateConversation(String peerId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not authenticated.');
      return getConversationId(current.id, peerId);
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final res = await _client.rpc(
      'get_or_create_conversation',
      params: {'p_peer_id': peerId},
    );
    return res.toString();
  }

  /// Subscribes to live message inserts and read-receipt updates in a conversation.
  RealtimeChannel? subscribeToMessages({
    required String conversationId,
    required void Function(ChatMessage message) onInsert,
    void Function(ChatMessage message)? onUpdate,
  }) {
    if (DevModeConfig.isDummyAuthMode) return null;

    final channel = _client.channel('chat-conv-$conversationId');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            if (payload.newRecord.isNotEmpty) {
              onInsert(ChatMessage.fromJson(payload.newRecord));
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'conversation_id',
            value: conversationId,
          ),
          callback: (payload) {
            if (onUpdate != null && payload.newRecord.isNotEmpty) {
              onUpdate(ChatMessage.fromJson(payload.newRecord));
            }
          },
        )
        .subscribe();

    return channel;
  }

  /// Subscribes to incoming message events so the conversation list updates live.
  RealtimeChannel? subscribeToConversations(void Function() onChanged) {
    if (DevModeConfig.isDummyAuthMode) return null;
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final channel = _client.channel('chat-list-${user.id}');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: user.id,
          ),
          callback: (_) => onChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'sender_id',
            value: user.id,
          ),
          callback: (_) => onChanged(),
        )
        .subscribe();

    return channel;
  }

  /// Retrieves all conversations for the current user.
  @override
  Future<List<ChatConversation>> getConversations() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];

      final convMap = <String, List<ChatMessage>>{};
      for (final msg in _dummyMessages) {
        if (msg.senderId == current.id || msg.receiverId == current.id) {
          convMap.putIfAbsent(msg.conversationId, () => []).add(msg);
        }
      }

      final conversations = <ChatConversation>[];
      for (final entry in convMap.entries) {
        final messages = entry.value..sort((a, b) => b.timestamp.compareTo(a.timestamp));
        final lastMsg = messages.first;
        final peerId = lastMsg.senderId == current.id ? lastMsg.receiverId : lastMsg.senderId;
        if (_blockedUserIds.contains(peerId)) continue;

        final peerAccount = await _dummy.getAccountById(peerId);
        final unreadCount = messages
            .where((m) => m.receiverId == current.id && !m.isRead)
            .length;

        conversations.add(
          ChatConversation(
            id: entry.key,
            peerId: peerId,
            peerName: peerAccount?.fullName ?? 'Sara Member',
            peerRole: peerAccount?.role ?? 'student',
            peerDepartment: peerAccount?.department ?? '',
            peerAvatar: peerAccount?.avatarUrl,
            lastMessage: lastMsg.content,
            lastMessageTime: lastMsg.timestamp,
            unreadCount: unreadCount,
          ),
        );
      }

      conversations.sort((a, b) {
        final tA = a.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
        final tB = b.lastMessageTime ?? DateTime.fromMillisecondsSinceEpoch(0);
        return tB.compareTo(tA);
      });

      return conversations;
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client.rpc('get_my_conversations');
    if (res is List) {
      return res
          .map((e) => ChatConversation.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Retrieves paginated messages in a conversation (oldest -> newest).
  @override
  Future<List<ChatMessage>> getMessages(
    String conversationId, {
    int limit = 50,
    int offset = 0,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final msgs = _dummyMessages
          .where((m) => m.conversationId == conversationId)
          .toList();
      msgs.sort((a, b) => a.timestamp.compareTo(b.timestamp));
      return msgs;
    }

    final res = await _client
        .from('messages')
        .select()
        .eq('conversation_id', conversationId)
        .order('timestamp', ascending: false)
        .range(offset, offset + limit - 1);

    final list = (res as List)
        .map((e) => ChatMessage.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    return list.reversed.toList();
  }

  /// Sends a message inside a conversation.
  @override
  Future<ChatMessage> sendMessage({
    required String conversationId,
    required String receiverId,
    required String content,
  }) async {
    final trimmed = content.trim();
    if (trimmed.isEmpty) throw Exception('Message cannot be empty.');

    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not authenticated.');
      if (_blockedUserIds.contains(receiverId)) {
        throw Exception('You cannot message a blocked user.');
      }

      final msg = ChatMessage(
        id: 'msg-${DateTime.now().millisecondsSinceEpoch}',
        conversationId: conversationId,
        senderId: current.id,
        senderName: current.fullName,
        receiverId: receiverId,
        content: trimmed,
        timestamp: DateTime.now(),
        isDelivered: true,
        isRead: false,
      );

      _dummyMessages.add(msg);
      await _saveLocal();
      return msg;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final res = await _client
        .from('messages')
        .insert({
          'conversation_id': conversationId,
          'sender_id': user.id,
          'receiver_id': receiverId,
          'content': trimmed,
        })
        .select()
        .single();

    return ChatMessage.fromJson(res);
  }

  /// Marks all received messages in a conversation as read.
  @override
  Future<void> markAsRead(String conversationId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return;

      bool changed = false;
      for (int i = 0; i < _dummyMessages.length; i++) {
        final m = _dummyMessages[i];
        if (m.conversationId == conversationId &&
            m.receiverId == current.id &&
            !m.isRead) {
          _dummyMessages[i] = ChatMessage(
            id: m.id,
            conversationId: m.conversationId,
            senderId: m.senderId,
            senderName: m.senderName,
            receiverId: m.receiverId,
            content: m.content,
            timestamp: m.timestamp,
            isDelivered: m.isDelivered,
            isRead: true,
            readAt: DateTime.now(),
          );
          changed = true;
        }
      }
      if (changed) await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('messages')
        .update({
          'is_read': true,
          'read_at': DateTime.now().toIso8601String(),
        })
        .eq('conversation_id', conversationId)
        .eq('receiver_id', user.id)
        .eq('is_read', false);
  }

  /// Clears conversation history (participants only via RLS).
  @override
  Future<void> clearConversation(String conversationId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return;
      _dummyMessages.removeWhere((m) =>
          m.conversationId == conversationId &&
          (m.senderId == current.id || m.receiverId == current.id));
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('messages').delete().eq('conversation_id', conversationId);
  }

  /// Blocks a user.
  @override
  Future<void> blockUser(String userId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      _blockedUserIds.add(userId);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('user_blocks').upsert({
      'blocker_id': user.id,
      'blocked_id': userId,
    });
  }

  /// Unblocks a previously blocked user.
  @override
  Future<void> unblockUser(String userId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      _blockedUserIds.remove(userId);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client
        .from('user_blocks')
        .delete()
        .eq('blocker_id', user.id)
        .eq('blocked_id', userId);
  }

  /// Returns list of users blocked by the current user.
  Future<List<Map<String, dynamic>>> getBlockedUsers() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final list = <Map<String, dynamic>>[];
      for (final id in _blockedUserIds) {
        final acc = await _dummy.getAccountById(id);
        list.add({
          'id': id,
          'full_name': acc?.fullName ?? id,
          'role': acc?.role ?? 'member',
          'department': acc?.department ?? '',
          'avatar_url': acc?.avatarUrl,
        });
      }
      return list;
    }

    final res = await _client.rpc('get_blocked_users');
    if (res is List) {
      return res.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    }
    return [];
  }

  /// Returns the current user's submitted report history.
  Future<List<UserReport>> getMyReports() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      _prefs ??= await SharedPreferences.getInstance();
      final json = _prefs!.getString(_userReportsKey);
      if (json == null || json.isEmpty) return [];
      try {
        final list = jsonDecode(json) as List;
        return list
            .map((e) => UserReport.fromJson(e as Map<String, dynamic>))
            .where((r) => current == null || r.reporterId == current.id)
            .toList();
      } catch (_) {
        return [];
      }
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];
    final res = await _client
        .from('user_reports')
        .select()
        .eq('reporter_id', user.id)
        .order('created_at', ascending: false);
    return (res as List)
        .map((e) => UserReport.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// Reports a user for moderation review.
  @override
  Future<void> reportUser(String userId, String reason) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      final target = await _dummy.getAccountById(userId);

      _prefs ??= await SharedPreferences.getInstance();
      final existingReportsJson = _prefs!.getString(_userReportsKey);
      final List<UserReport> reports = [];
      if (existingReportsJson != null && existingReportsJson.isNotEmpty) {
        try {
          final list = jsonDecode(existingReportsJson) as List;
          reports.addAll(list.map((e) => UserReport.fromJson(e as Map<String, dynamic>)));
        } catch (_) {}
      }

      final report = UserReport(
        id: 'report-${DateTime.now().millisecondsSinceEpoch}',
        reporterId: current?.id ?? 'anonymous',
        reporterName: current?.fullName ?? 'Anonymous',
        reportedUserId: userId,
        reportedUserName: target?.fullName ?? 'User',
        reportedUserRole: target?.role ?? 'student',
        reason: reason.trim(),
        createdAt: DateTime.now(),
      );

      reports.insert(0, report);
      await _prefs!.setString(
        _userReportsKey,
        jsonEncode(reports.map((r) => r.toJson()).toList()),
      );
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('user_reports').insert({
      'reporter_id': user.id,
      'reported_id': userId,
      'reason': reason.trim(),
    });
  }

  /// Checks whether a user is blocked (either direction in cloud mode).
  @override
  Future<bool> isUserBlocked(String userId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      return _blockedUserIds.contains(userId);
    }

    final user = _client.auth.currentUser;
    if (user == null) return false;
    try {
      final res = await _client.rpc(
        'is_user_blocked_either_way',
        params: {'p_user_a': user.id, 'p_user_b': userId},
      );
      return res == true;
    } catch (_) {
      final row = await _client
          .from('user_blocks')
          .select('blocked_id')
          .eq('blocker_id', user.id)
          .eq('blocked_id', userId)
          .maybeSingle();
      return row != null;
    }
  }
}
