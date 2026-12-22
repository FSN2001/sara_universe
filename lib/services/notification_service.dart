import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/app_notification.dart';
import '../repositories/interfaces/i_notification_repository.dart';
import 'dummy_auth_repository.dart';

class NotificationService implements INotificationRepository {
  static const String _storageKey = 'sara_dummy_notifications_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<AppNotification> _dummyNotifications = [];
  bool _isInitialized = false;

  NotificationService({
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

    final rawJson = _prefs!.getString(_storageKey);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final list = jsonDecode(rawJson) as List;
        _dummyNotifications.clear();
        for (final item in list) {
          _dummyNotifications.add(AppNotification.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyNotifications.clear();
      }
    }

    if (_dummyNotifications.isEmpty) {
      _seedDefaultNotifications();
    }

    _isInitialized = true;
  }

  void _seedDefaultNotifications() {
    final now = DateTime.now();
    _dummyNotifications.addAll([
      AppNotification(
        id: 'notif-001',
        userId: 'dummy-student-001',
        title: 'New Connection Request',
        body: 'Rajesh Nambiar (Staff AI Engineer at Google) sent you a connection request.',
        type: 'connection_request',
        isRead: false,
        timestamp: now.subtract(const Duration(hours: 2)),
        referenceId: 'conn-req-seed-001',
      ),
      AppNotification(
        id: 'notif-002',
        userId: 'dummy-student-001',
        title: 'Connection Accepted',
        body: 'Priya Sharma accepted your connection request. You can now chat directly!',
        type: 'connection_accepted',
        isRead: true,
        timestamp: now.subtract(const Duration(days: 1)),
        referenceId: 'dummy-alumni-001',
      ),
      AppNotification(
        id: 'notif-003',
        userId: 'dummy-student-001',
        title: 'Mentorship Confirmed',
        body: 'Priya Sharma accepted your mentorship request on Cloud Architecture.',
        type: 'mentorship_request',
        isRead: false,
        timestamp: now.subtract(const Duration(hours: 5)),
        referenceId: 'mentor-req-001',
      ),
      AppNotification(
        id: 'notif-004',
        userId: 'dummy-student-001',
        title: 'New Job Opportunity',
        body: 'Microsoft posted Cloud Solutions Engineering Intern - Summer 2026 with Alumni Referral.',
        type: 'job_alert',
        isRead: true,
        timestamp: now.subtract(const Duration(days: 2)),
        referenceId: 'job-001',
      ),
    ]);

    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final list = _dummyNotifications.map((n) => n.toJson()).toList();
    await _prefs!.setString(_storageKey, jsonEncode(list));
  }

  /// Retrieves notifications for the active user.
  @override
  Future<List<AppNotification>> getNotifications() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];
      final list = _dummyNotifications.where((n) => n.userId == current.id).toList();
      list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return list;
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client
        .from('notifications')
        .select()
        .eq('user_id', user.id)
        .order('timestamp', ascending: false);

    return (res as List).map((e) => AppNotification.fromJson(e)).toList();
  }

  /// Returns unread notification count.
  @override
  Future<int> getUnreadCount() async {
    final list = await getNotifications();
    return list.where((n) => !n.isRead).length;
  }

  /// Marks a single notification as read.
  @override
  Future<void> markAsRead(String notificationId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyNotifications.indexWhere((n) => n.id == notificationId);
      if (idx != -1) {
        _dummyNotifications[idx] = _dummyNotifications[idx].copyWith(isRead: true);
        await _saveLocal();
      }
      return;
    }

    await _client.from('notifications').update({
      'is_read': true,
    }).eq('id', notificationId);
  }

  /// Marks all notifications as read.
  @override
  Future<void> markAllAsRead() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return;

      for (int i = 0; i < _dummyNotifications.length; i++) {
        if (_dummyNotifications[i].userId == current.id) {
          _dummyNotifications[i] = _dummyNotifications[i].copyWith(isRead: true);
        }
      }
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    await _client.from('notifications').update({
      'is_read': true,
    }).eq('user_id', user.id);
  }

  /// Subscribes to live notifications for the currently authenticated user.
  RealtimeChannel? subscribeToNotifications(
    void Function(AppNotification notification) onInsert,
  ) {
    if (DevModeConfig.isDummyAuthMode) return null;
    final user = _client.auth.currentUser;
    if (user == null) return null;

    final channel = _client.channel('notifications-${user.id}');
    channel
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'notifications',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'user_id',
            value: user.id,
          ),
          callback: (payload) {
            if (payload.newRecord.isNotEmpty) {
              onInsert(AppNotification.fromJson(payload.newRecord));
            }
          },
        )
        .subscribe();

    return channel;
  }

  /// Dispatches a notification to a target user (in cloud mode, server-side
  /// database triggers create notifications securely; client fallback is safe).
  @override
  Future<void> sendNotification({
    required String targetUserId,
    required String title,
    required String body,
    required String type,
    String? referenceId,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final notif = AppNotification(
        id: 'notif-${DateTime.now().millisecondsSinceEpoch}',
        userId: targetUserId,
        title: title,
        body: body,
        type: type,
        isRead: false,
        timestamp: DateTime.now(),
        referenceId: referenceId,
      );
      _dummyNotifications.insert(0, notif);
      await _saveLocal();
      return;
    }

    try {
      await _client.from('notifications').insert({
        'user_id': targetUserId,
        'title': title,
        'body': body,
        'type': type,
        'reference_id': referenceId,
        'is_read': false,
      });
    } catch (_) {
      // Expected in hardened RLS mode where triggers dispatch notifications.
    }
  }
}
