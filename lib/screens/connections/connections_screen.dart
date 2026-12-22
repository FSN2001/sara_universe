import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../models/connection_request.dart';
import '../../models/user_profile.dart';
import '../../services/chat_service.dart';
import '../../services/networking_service.dart';
import '../chat/chat_conversation_screen.dart';
import '../profile/user_profile_detail_screen.dart';

class ConnectionsScreen extends StatefulWidget {
  final NetworkingService? networkingService;
  final ChatService? chatService;

  const ConnectionsScreen({
    super.key,
    this.networkingService,
    this.chatService,
  });

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final NetworkingService _networkingService;
  late final ChatService _chatService;

  bool _isLoading = false;
  final Set<String> _processingRequestIds = {};
  List<UserProfile> _connections = [];
  List<ConnectionRequest> _receivedRequests = [];
  List<ConnectionRequest> _sentRequests = [];
  RealtimeChannel? _realtimeChannel;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _networkingService = widget.networkingService ?? NetworkingService();
    _chatService = widget.chatService ?? ChatService();
    _loadData();
    _realtimeChannel = _networkingService.subscribeToRequests(() {
      if (mounted) _loadData();
    });
  }

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      final conns = await _networkingService.getAcceptedConnections();
      final received = await _networkingService.getReceivedPendingRequests();
      final sent = await _networkingService.getSentPendingRequests();

      if (!mounted) return;
      setState(() {
        _connections = conns;
        _receivedRequests = received;
        _sentRequests = sent;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAccept(ConnectionRequest req) async {
    if (_processingRequestIds.contains(req.id)) return;
    setState(() => _processingRequestIds.add(req.id));
    try {
      await _networkingService.acceptRequest(req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Connected with ${req.senderName}! You can now message each other.'),
          backgroundColor: AppColors.secondary,
        ),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _processingRequestIds.remove(req.id));
    }
  }

  Future<void> _handleReject(ConnectionRequest req) async {
    if (_processingRequestIds.contains(req.id)) return;
    setState(() => _processingRequestIds.add(req.id));
    try {
      await _networkingService.rejectRequest(req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Request declined.')),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _processingRequestIds.remove(req.id));
    }
  }

  Future<void> _handleCancel(ConnectionRequest req) async {
    if (_processingRequestIds.contains(req.id)) return;
    setState(() => _processingRequestIds.add(req.id));
    try {
      await _networkingService.cancelRequest(req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invitation cancelled.')),
      );
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _processingRequestIds.remove(req.id));
    }
  }

  Future<void> _openChat(UserProfile peer) async {
    try {
      final convId = await _chatService.getOrCreateConversation(peer.id);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatConversationScreen(
            conversationId: convId,
            peerId: peer.id,
            peerName: peer.fullName,
            peerRole: peer.role,
            peerDepartment: peer.department,
            peerAvatar: peer.avatarUrl,
            chatService: _chatService,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _openProfile(UserProfile peer) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserProfileDetailScreen(
          profile: peer,
          networkingService: _networkingService,
        ),
      ),
    ).then((_) => _loadData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Network'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: [
            Tab(text: 'Connections (${_connections.length})'),
            Tab(text: 'Received (${_receivedRequests.length})'),
            Tab(text: 'Sent (${_sentRequests.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildConnectionsList(),
                _buildReceivedList(),
                _buildSentList(),
              ],
            ),
    );
  }

  Widget _buildConnectionsList() {
    if (_connections.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.people_outline,
        title: 'No Connections Yet',
        subtitle: 'Discover students and alumni mentors in the directory to build your professional campus network.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _connections.length,
        itemBuilder: (ctx, i) {
          final p = _connections[i];
          final isStudent = p.isStudent;

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              leading: CircleAvatar(
                radius: 24,
                backgroundColor: isStudent
                    ? AppColors.primary.withValues(alpha: 0.15)
                    : AppColors.secondary.withValues(alpha: 0.15),
                child: Text(
                  p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isStudent ? AppColors.primary : AppColors.secondary,
                  ),
                ),
              ),
              title: Text(p.fullName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${p.department} • ${isStudent ? (p.academicYear ?? "Student") : (p.currentCompany ?? "Alumni Mentor")}',
                style: const TextStyle(fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chat_bubble_outline, color: AppColors.primary, size: 20),
                    tooltip: 'Send Message',
                    onPressed: () => _openChat(p),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right, size: 20),
                    tooltip: 'View Profile',
                    onPressed: () => _openProfile(p),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildReceivedList() {
    if (_receivedRequests.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.inbox_outlined,
        title: 'No Pending Invitations',
        subtitle: 'When other members invite you to connect, their invitations will appear here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _receivedRequests.length,
        itemBuilder: (ctx, i) {
          final req = _receivedRequests[i];
          final isStudent = req.senderRole == 'student';

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: isStudent
                            ? AppColors.primary.withValues(alpha: 0.15)
                            : AppColors.secondary.withValues(alpha: 0.15),
                        child: Text(
                          req.senderName.isNotEmpty ? req.senderName[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isStudent ? AppColors.primary : AppColors.secondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(req.senderName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                            Text('${req.senderDepartment} • ${req.senderRole.toUpperCase()}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (req.message.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        '"${req.message}"',
                        style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic, color: AppColors.textPrimary),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _processingRequestIds.contains(req.id)
                            ? null
                            : () => _handleReject(req),
                        child: const Text('Decline'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _processingRequestIds.contains(req.id)
                            ? null
                            : () => _handleAccept(req),
                        child: _processingRequestIds.contains(req.id)
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                              )
                            : const Text('Accept'),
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

  Widget _buildSentList() {
    if (_sentRequests.isEmpty) {
      return _buildEmptyTab(
        icon: Icons.send_outlined,
        title: 'No Sent Invitations',
        subtitle: 'Invitations you have sent to students and alumni will be listed here.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadData,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _sentRequests.length,
        itemBuilder: (ctx, i) {
          final req = _sentRequests[i];

          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(req.receiverName.isNotEmpty ? req.receiverName[0].toUpperCase() : '?'),
              ),
              title: Text(req.receiverName, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('Sent to ${req.receiverRole.toUpperCase()} • Awaiting response'),
              trailing: TextButton(
                onPressed: _processingRequestIds.contains(req.id)
                    ? null
                    : () => _handleCancel(req),
                child: const Text('Cancel', style: TextStyle(color: AppColors.error)),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyTab({required IconData icon, required String title, required String subtitle}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 56, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 8),
            Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
