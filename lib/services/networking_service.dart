import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/connection_request.dart';
import '../models/user_profile.dart';
import '../repositories/interfaces/i_connection_repository.dart';
import 'dummy_auth_repository.dart';
import 'notification_service.dart';

class NetworkingService implements IConnectionRepository {
  static const String _storageKey = 'sara_dummy_connection_requests_v1';
  static const String _connectionsKey = 'sara_dummy_accepted_connections_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<ConnectionRequest> _dummyRequests = [];
  final List<String> _dummyAcceptedConnections = []; // stores "userIdA:userIdB"
  bool _isInitialized = false;

  NetworkingService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  Future<void> _initLocal() async {
    if (_isInitialized) return;
    _prefs ??= await SharedPreferences.getInstance();

    final reqJson = _prefs!.getString(_storageKey);
    if (reqJson != null && reqJson.isNotEmpty) {
      try {
        final list = jsonDecode(reqJson) as List;
        _dummyRequests.clear();
        for (final item in list) {
          _dummyRequests.add(ConnectionRequest.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyRequests.clear();
      }
    }

    final connJson = _prefs!.getString(_connectionsKey);
    if (connJson != null && connJson.isNotEmpty) {
      try {
        final list = jsonDecode(connJson) as List;
        _dummyAcceptedConnections.clear();
        _dummyAcceptedConnections.addAll(list.map((e) => e.toString()));
      } catch (_) {
        _dummyAcceptedConnections.clear();
      }
    }

    if (_dummyRequests.isEmpty && _dummyAcceptedConnections.isEmpty) {
      _seedInitialRequests();
    }

    _isInitialized = true;
  }

  void _seedInitialRequests() {
    _dummyAcceptedConnections.add('dummy-student-001:dummy-alumni-001');
    _dummyRequests.add(
      ConnectionRequest(
        id: 'conn-req-seed-001',
        senderId: 'dummy-alumni-002',
        receiverId: 'dummy-student-001',
        senderName: 'Rajesh Nambiar',
        senderRole: 'alumni',
        senderDepartment: 'Computer Science and Engineering',
        receiverName: 'Arun Kumar',
        receiverRole: 'student',
        receiverDepartment: 'Computer Science and Engineering',
        message: 'Hi Arun, I noticed your interest in cloud native systems. Would love to connect and share guidance!',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(hours: 12)),
      ),
    );
    _dummyRequests.add(
      ConnectionRequest(
        id: 'conn-req-seed-002',
        senderId: 'dummy-student-002',
        receiverId: 'dummy-student-001',
        senderName: 'Sneha Rao',
        senderRole: 'student',
        senderDepartment: 'Electronics and Communication',
        receiverName: 'Arun Kumar',
        receiverRole: 'student',
        receiverDepartment: 'Computer Science and Engineering',
        message: 'Hey Arun, are you working on the upcoming Campus Hackathon project? Let us connect.',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    );
    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final reqs = _dummyRequests.map((r) => r.toJson()).toList();
    await _prefs!.setString(_storageKey, jsonEncode(reqs));
    await _prefs!.setString(_connectionsKey, jsonEncode(_dummyAcceptedConnections));
  }

  String _connectionKey(String userA, String userB) {
    final list = [userA, userB]..sort();
    return '${list[0]}:${list[1]}';
  }

  /// Subscribes to realtime updates for connection requests involving current user.
  RealtimeChannel? subscribeToRequests(void Function() onChanged) {
    if (DevModeConfig.isDummyAuthMode) return null;
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final channel = _client.channel('conn-reqs-${user.id}');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'connection_requests',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'receiver_id',
            value: user.id,
          ),
          callback: (_) => onChanged(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'connection_requests',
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

  /// Returns current connection status with a specific peer.
  @override
  Future<ConnectionStateStatus> getConnectionStatus(String peerId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null || current.id == peerId) return ConnectionStateStatus.none;

      final key = _connectionKey(current.id, peerId);
      if (_dummyAcceptedConnections.contains(key)) {
        return ConnectionStateStatus.accepted;
      }

      for (final r in _dummyRequests) {
        if (r.status == 'pending') {
          if (r.senderId == current.id && r.receiverId == peerId) {
            return ConnectionStateStatus.pending;
          }
          if (r.senderId == peerId && r.receiverId == current.id) {
            return ConnectionStateStatus.pending;
          }
        }
      }
      return ConnectionStateStatus.none;
    }

    final user = _client.auth.currentUser;
    if (user == null || user.id == peerId) return ConnectionStateStatus.none;

    final existingConn = await _client
        .from('connections')
        .select('id')
        .or('and(user_a.eq.${user.id},user_b.eq.$peerId),and(user_a.eq.$peerId,user_b.eq.${user.id})')
        .maybeSingle();

    if (existingConn != null) return ConnectionStateStatus.accepted;

    final existingReq = await _client
        .from('connection_requests')
        .select('status, sender_id')
        .or('and(sender_id.eq.${user.id},receiver_id.eq.$peerId),and(sender_id.eq.$peerId,receiver_id.eq.${user.id})')
        .eq('status', 'pending')
        .maybeSingle();

    if (existingReq != null) {
      return existingReq['sender_id'] == user.id
          ? ConnectionStateStatus.pendingSent
          : ConnectionStateStatus.pendingReceived;
    }

    return ConnectionStateStatus.none;
  }

  /// Sends a connection request with a personal message.
  @override
  Future<ConnectionRequest> sendConnectionRequest({
    required String receiverId,
    String? message,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User is not logged in.');
      if (current.id == receiverId) {
        throw Exception('You cannot send a connection request to yourself.');
      }

      final key = _connectionKey(current.id, receiverId);
      if (_dummyAcceptedConnections.contains(key)) {
        throw Exception('You are already connected with this user.');
      }

      final target = await _dummy.getAccountById(receiverId);
      if (target == null) throw Exception('Target user profile not found.');

      for (final r in _dummyRequests) {
        if (r.status == 'pending' &&
            ((r.senderId == current.id && r.receiverId == receiverId) ||
                (r.senderId == receiverId && r.receiverId == current.id))) {
          throw Exception('A connection request is already pending for this user.');
        }
      }

      final req = ConnectionRequest(
        id: 'conn-req-${DateTime.now().millisecondsSinceEpoch}',
        senderId: current.id,
        receiverId: receiverId,
        senderName: current.fullName,
        senderRole: current.role,
        senderDepartment: current.department,
        senderAvatar: current.avatarUrl,
        receiverName: target.fullName,
        receiverRole: target.role,
        receiverDepartment: target.department,
        receiverAvatar: target.avatarUrl,
        message: message?.trim().isNotEmpty == true
            ? message!.trim()
            : 'Hi ${target.fullName}, I would like to connect with you on Sara Universe!',
        status: 'pending',
        createdAt: DateTime.now(),
      );

      _dummyRequests.insert(0, req);
      await _saveLocal();

      await NotificationService().sendNotification(
        targetUserId: target.id,
        title: 'New Connection Request',
        body: '${current.fullName} sent you a connection request.',
        type: 'connection_request',
        referenceId: req.id,
      );

      return req;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('Authenticated session required.');
    if (user.id == receiverId) {
      throw Exception('You cannot send a connection request to yourself.');
    }

    final res = await _client.rpc(
      'send_connection_request',
      params: {
        'p_receiver_id': receiverId,
        'p_message': message?.trim() ?? '',
      },
    );

    return ConnectionRequest.fromJson(Map<String, dynamic>.from(res as Map));
  }

  String _formatConnectionError(Object error, String fallback) {
    if (error is PostgrestException) {
      final msg = error.message.trim();
      if (msg.isNotEmpty) return msg;
    }
    final cleaned = error.toString().replaceFirst('Exception: ', '').trim();
    return cleaned.isEmpty ? fallback : cleaned;
  }

  /// Accepts a received connection request atomically (creates connection + conversation).
  @override
  Future<void> acceptRequest(String requestId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyRequests.indexWhere((r) => r.id == requestId);
      if (idx == -1) throw Exception('Connection request not found.');

      final req = _dummyRequests[idx];
      if (!req.isPending) {
        throw Exception('This connection request has already been processed.');
      }

      final current = await _dummy.getActiveAccount();
      if (current != null && req.receiverId != current.id) {
        throw Exception('Only the recipient can respond to this connection request.');
      }

      final key = _connectionKey(req.senderId, req.receiverId);
      if (!_dummyAcceptedConnections.contains(key)) {
        _dummyAcceptedConnections.add(key);
      }

      _dummyRequests[idx] = ConnectionRequest(
        id: req.id,
        senderId: req.senderId,
        receiverId: req.receiverId,
        senderName: req.senderName,
        senderRole: req.senderRole,
        senderDepartment: req.senderDepartment,
        senderAvatar: req.senderAvatar,
        receiverName: req.receiverName,
        receiverRole: req.receiverRole,
        receiverDepartment: req.receiverDepartment,
        receiverAvatar: req.receiverAvatar,
        message: req.message,
        status: 'accepted',
        createdAt: req.createdAt,
        updatedAt: DateTime.now(),
      );

      await _saveLocal();

      await NotificationService().sendNotification(
        targetUserId: req.senderId,
        title: 'Connection Accepted',
        body: '${current?.fullName ?? "Your contact"} accepted your connection request.',
        type: 'connection_accepted',
        referenceId: req.id,
      );
      return;
    }

    try {
      await _client.rpc(
        'respond_connection_request',
        params: {
          'p_request_id': requestId,
          'p_action': 'accept',
        },
      );
    } catch (e) {
      throw Exception(
        _formatConnectionError(e, 'Could not accept connection request. Please try again.'),
      );
    }
  }

  /// Rejects a received connection request.
  @override
  Future<void> rejectRequest(String requestId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final req = _dummyRequests[idx];
        _dummyRequests[idx] = ConnectionRequest(
          id: req.id,
          senderId: req.senderId,
          receiverId: req.receiverId,
          senderName: req.senderName,
          senderRole: req.senderRole,
          senderDepartment: req.senderDepartment,
          senderAvatar: req.senderAvatar,
          receiverName: req.receiverName,
          receiverRole: req.receiverRole,
          receiverDepartment: req.receiverDepartment,
          receiverAvatar: req.receiverAvatar,
          message: req.message,
          status: 'rejected',
          createdAt: req.createdAt,
          updatedAt: DateTime.now(),
        );
        await _saveLocal();
      }
      return;
    }

    try {
      await _client.rpc(
        'respond_connection_request',
        params: {
          'p_request_id': requestId,
          'p_action': 'reject',
        },
      );
    } catch (e) {
      throw Exception(
        _formatConnectionError(e, 'Could not decline connection request. Please try again.'),
      );
    }
  }

  /// Cancels a pending sent connection request.
  @override
  Future<void> cancelRequest(String requestId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      _dummyRequests.removeWhere((r) => r.id == requestId);
      await _saveLocal();
      return;
    }

    try {
      await _client.rpc(
        'cancel_connection_request',
        params: {'p_request_id': requestId},
      );
    } catch (e) {
      throw Exception(
        _formatConnectionError(e, 'Could not cancel connection request. Please try again.'),
      );
    }
  }

  /// Retrieves received pending requests with sender profile info.
  @override
  Future<List<ConnectionRequest>> getReceivedPendingRequests() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];
      return _dummyRequests
          .where((r) => r.receiverId == current.id && r.isPending)
          .toList();
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client.rpc(
      'get_my_connection_requests',
      params: {'p_direction': 'received'},
    );

    if (res is List) {
      return res
          .map((e) => ConnectionRequest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Retrieves sent pending requests with receiver profile info.
  @override
  Future<List<ConnectionRequest>> getSentPendingRequests() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];
      return _dummyRequests
          .where((r) => r.senderId == current.id && r.isPending)
          .toList();
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client.rpc(
      'get_my_connection_requests',
      params: {'p_direction': 'sent'},
    );

    if (res is List) {
      return res
          .map((e) => ConnectionRequest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Retrieves all accepted connections (safe public profiles) for the current user.
  @override
  Future<List<UserProfile>> getAcceptedConnections() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];

      final peerIds = <String>{};
      for (final key in _dummyAcceptedConnections) {
        final parts = key.split(':');
        if (parts.length == 2) {
          if (parts[0] == current.id) peerIds.add(parts[1]);
          if (parts[1] == current.id) peerIds.add(parts[0]);
        }
      }

      final profiles = <UserProfile>[];
      for (final pid in peerIds) {
        final acc = await _dummy.getAccountById(pid);
        if (acc != null) {
          profiles.add(acc.toUserProfile());
        }
      }
      return profiles;
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client.rpc('get_my_connections');
    if (res is List) {
      return res
          .map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }
}
