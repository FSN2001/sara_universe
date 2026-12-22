import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../models/app_notification.dart';
import '../../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  final NotificationService? notificationService;

  const NotificationsScreen({
    super.key,
    this.notificationService,
  });

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  late final NotificationService _notificationService;
  List<AppNotification> _notifications = [];
  bool _isLoading = true;
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _notificationService = widget.notificationService ?? NotificationService();
    _loadNotifications();
    _realtimeChannel = _notificationService.subscribeToNotifications((notif) {
      if (!mounted) return;
      setState(() {
        if (!_notifications.any((n) => n.id == notif.id)) {
          _notifications.insert(0, notif);
        }
      });
    });
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    setState(() => _isLoading = true);
    try {
      final list = await _notificationService.getNotifications();
      if (!mounted) return;
      setState(() {
        _notifications = list;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markAllAsRead() async {
    await _notificationService.markAllAsRead();
    await _loadNotifications();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All notifications marked as read.')),
    );
  }

  Future<void> _handleTapNotification(AppNotification notif) async {
    if (!notif.isRead) {
      await _notificationService.markAsRead(notif.id);
      await _loadNotifications();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadCount = _notifications.where((n) => !n.isRead).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: _markAllAsRead,
              child: const Text('Mark all read', style: TextStyle(color: AppColors.primary, fontSize: 13, fontWeight: FontWeight.w600)),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _notifications.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _loadNotifications,
                  child: ListView.separated(
                    itemCount: _notifications.length,
                    separatorBuilder: (ctx, i) => const Divider(height: 1, indent: 72),
                    itemBuilder: (ctx, i) {
                      final item = _notifications[i];
                      return ListTile(
                        onTap: () => _handleTapNotification(item),
                        tileColor: item.isRead ? Colors.white : AppColors.primary.withValues(alpha: 0.04),
                        leading: CircleAvatar(
                          radius: 22,
                          backgroundColor: _getIconColor(item.type).withValues(alpha: 0.15),
                          child: Icon(_getIcon(item.type), color: _getIconColor(item.type), size: 20),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 3),
                            Text(item.body, style: const TextStyle(fontSize: 13, height: 1.3, color: AppColors.textSecondary)),
                            const SizedBox(height: 4),
                            Text(_formatTime(item.timestamp), style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          ],
                        ),
                        trailing: !item.isRead
                            ? Container(
                                width: 8,
                                height: 8,
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                      );
                    },
                  ),
                ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'connection_request':
        return Icons.person_add_rounded;
      case 'connection_accepted':
        return Icons.check_circle_rounded;
      case 'message':
        return Icons.chat_bubble_rounded;
      case 'mentorship_request':
        return Icons.school_rounded;
      case 'job_alert':
        return Icons.work_rounded;
      case 'project_invite':
        return Icons.hub_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  Color _getIconColor(String type) {
    switch (type) {
      case 'connection_request':
      case 'connection_accepted':
        return AppColors.primary;
      case 'mentorship_request':
        return AppColors.secondary;
      case 'job_alert':
        return const Color(0xFFD97706);
      case 'message':
        return const Color(0xFF2563EB);
      default:
        return AppColors.primary;
    }
  }

  String _formatTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.notifications_none_rounded, size: 64, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            const Text('No Notifications', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            const Text(
              'You are all caught up! Updates regarding connection requests, messages, and mentorship will be notified here.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
