import 'package:flutter/material.dart';
import '../../core/config/dev_mode_config.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_conversation.dart';
import '../../models/connection_request.dart';
import '../../models/mentorship_request.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/directory_service.dart';
import '../../services/mentorship_service.dart';
import '../../services/networking_service.dart';
import '../../services/notification_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/dev_account_switcher_modal.dart';
import '../../widgets/dev_mode_banner.dart';
import '../admin/admin_dashboard.dart';
import '../chat/chat_conversation_screen.dart';
import '../chat/chat_list_screen.dart';
import '../connections/connections_screen.dart';
import '../directory/directory_screen.dart';
import '../hub/hub_screen.dart';
import '../notifications/notifications_screen.dart';
import '../profile/edit_profile_screen.dart';
import '../profile/my_profile_screen.dart';
import '../profile/user_profile_detail_screen.dart';
import '../settings/settings_screen.dart';

class AlumniDashboard extends StatefulWidget {
  final UserProfile profile;
  final AuthService? authService;

  const AlumniDashboard({
    super.key,
    required this.profile,
    this.authService,
  });

  @override
  State<AlumniDashboard> createState() => _AlumniDashboardState();
}

class _AlumniDashboardState extends State<AlumniDashboard> {
  int _currentIndex = 0;
  late final AuthService _authService;
  late final DirectoryService _directoryService;
  late final NetworkingService _networkingService;
  late final MentorshipService _mentorshipService;
  late final ChatService _chatService;
  late final NotificationService _notificationService;
  late final ProfileService _profileService;

  late UserProfile _currentProfile;
  List<UserProfile> _recommendedPeers = [];
  List<ConnectionRequest> _pendingRequests = [];
  List<MentorshipRequest> _mentorshipInquiries = [];
  List<ChatConversation> _recentConversations = [];
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _directoryService = DirectoryService();
    _networkingService = NetworkingService();
    _mentorshipService = MentorshipService();
    _chatService = ChatService();
    _notificationService = NotificationService();
    _profileService = ProfileService();
    _currentProfile = widget.profile;
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final updatedProfile = await _profileService.getCurrentUserProfile();
      final peers = await _directoryService.searchProfiles(role: 'alumni');
      final reqs = await _networkingService.getReceivedPendingRequests();
      final mentorReqs = await _mentorshipService.getMyMentorshipRequests();
      final convs = await _chatService.getConversations();
      final unreadCount = await _notificationService.getUnreadCount();

      if (!mounted) return;
      setState(() {
        if (updatedProfile != null) _currentProfile = updatedProfile;
        _recommendedPeers = peers.where((p) => p.id != _currentProfile.id).take(4).toList();
        _pendingRequests = reqs;
        _mentorshipInquiries = mentorReqs;
        _recentConversations = convs.take(2).toList();
        _unreadNotifications = unreadCount;
      });
    } catch (_) {
      // Ignored
    }
  }

  void _openTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = _authService.isAdmin;

    final pages = [
      _buildHomeTab(context),
      const DirectoryScreen(initialRoleFilter: 'all'),
      HubScreen(currentProfile: _currentProfile, initialTab: 1),
      const ChatListScreen(),
      MyProfileScreen(profile: _currentProfile),
      if (isAdmin) const AdminDashboard(),
      SettingsScreen(profile: _currentProfile),
    ];

    return Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) => setState(() => _currentIndex = idx),
        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          const NavigationDestination(
            icon: Icon(Icons.people_outline),
            selectedIcon: Icon(Icons.people_rounded),
            label: 'Network',
          ),
          const NavigationDestination(
            icon: Icon(Icons.hub_outlined),
            selectedIcon: Icon(Icons.hub_rounded),
            label: 'Hub',
          ),
          const NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            selectedIcon: Icon(Icons.chat_bubble_rounded),
            label: 'Messages',
          ),
          const NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHomeTab(BuildContext context) {
    final p = _currentProfile;
    final completion = p.profileCompletionPercentage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Sara Universe'),
        actions: [
          if (DevModeConfig.isDummyAuthMode)
            IconButton(
              icon: const Icon(Icons.swap_horiz_rounded),
              tooltip: 'Switch Demo Account',
              onPressed: () => DevAccountSwitcherModal.show(context),
            ),
          IconButton(
            icon: const Icon(Icons.group_outlined),
            tooltip: 'Connections',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConnectionsScreen()),
              ).then((_) => _loadDashboardData());
            },
          ),
          Stack(
            children: [
              IconButton(
                icon: const Icon(Icons.notifications_outlined),
                tooltip: 'Notifications',
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const NotificationsScreen()),
                  ).then((_) => _loadDashboardData());
                },
              ),
              if (_unreadNotifications > 0)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                    child: Text(
                      '$_unreadNotifications',
                      style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const DevModeBanner(showSubtitle: false),
              const SizedBox(height: 12),

              // Welcome Card (Phase 1)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondary, Color(0xFF0F766E)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondary.withValues(alpha: 0.25),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Welcome back, Alumni Mentor', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('ALUMNI', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      p.fullName,
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${p.jobDesignation ?? "Professional"} • ${p.currentCompany ?? p.department}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Mentorship Status Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: p.isAvailableForMentorship ? AppColors.secondary.withValues(alpha: 0.12) : AppColors.background,
                      child: Icon(Icons.school_rounded, color: p.isAvailableForMentorship ? AppColors.secondary : AppColors.textMuted),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.isAvailableForMentorship ? 'Mentorship Active' : 'Mentorship Paused',
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          Text(
                            p.isAvailableForMentorship
                                ? 'Students can request career guidance & mock technical reviews.'
                                : 'You are currently not accepting new mentorship requests.',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: p.isAvailableForMentorship,
                      activeTrackColor: AppColors.secondary,
                      onChanged: (val) async {
                        await _profileService.updateProfile(isAvailableForMentorship: val);
                        await _loadDashboardData();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Pending Requests Alert (Phase 1 & 4)
              if (_pendingRequests.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.secondary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_add_rounded, color: AppColors.secondary),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'You have ${_pendingRequests.length} pending connection invitation(s).',
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ConnectionsScreen()),
                          ).then((_) => _loadDashboardData());
                        },
                        child: const Text('View'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Profile Strength Bar
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Profile Strength', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        Text('$completion%', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.secondary)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: completion / 100,
                        minHeight: 8,
                        backgroundColor: AppColors.background,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.secondary),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text('Keep your company and achievements updated to inspire graduating students.', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => EditProfileScreen(profile: p)),
                            ).then((_) => _loadDashboardData());
                          },
                          child: const Text('Edit Profile'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Quick Actions
              Row(
                children: [
                  _buildQuickActionCard(
                    icon: Icons.post_add_rounded,
                    label: 'Post Job / Referral',
                    color: AppColors.secondary,
                    onTap: () => _openTab(2),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionCard(
                    icon: Icons.school_rounded,
                    label: 'Student Mentorship',
                    color: AppColors.primary,
                    onTap: () => _openTab(2),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionCard(
                    icon: Icons.people_alt_rounded,
                    label: 'Alumni Network',
                    color: const Color(0xFF2563EB),
                    onTap: () => _openTab(1),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Mentorship Requests Section (Phase 7)
              if (_mentorshipInquiries.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Student Mentorship Requests', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    TextButton(onPressed: () => _openTab(2), child: const Text('Manage')),
                  ],
                ),
                ..._mentorshipInquiries.map((req) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                        child: Text(req.studentName[0], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary)),
                      ),
                      title: Text(req.studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text('Topic: ${req.topic}\n"${req.note}"', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                      isThreeLine: true,
                      trailing: Text(req.status.toUpperCase(), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.secondary)),
                    ),
                  );
                }),
                const SizedBox(height: 20),
              ],

              // Recent Conversations Preview (Phase 1 & 5)
              if (_recentConversations.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recent Conversations', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    TextButton(onPressed: () => _openTab(3), child: const Text('Open Messages')),
                  ],
                ),
                ..._recentConversations.map((conv) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: conv.peerRole == 'student' ? AppColors.primary.withValues(alpha: 0.15) : AppColors.secondary.withValues(alpha: 0.15),
                        child: Text(conv.peerName[0]),
                      ),
                      title: Text(conv.peerName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text(conv.lastMessage ?? 'No messages', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
                      trailing: conv.unreadCount > 0
                          ? CircleAvatar(
                              radius: 9,
                              backgroundColor: AppColors.primary,
                              child: Text('${conv.unreadCount}', style: const TextStyle(color: Colors.white, fontSize: 10)),
                            )
                          : const Icon(Icons.chevron_right, size: 18),
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => ChatConversationScreen(
                              conversationId: conv.id,
                              peerId: conv.peerId,
                              peerName: conv.peerName,
                              peerRole: conv.peerRole,
                              peerDepartment: conv.peerDepartment,
                              peerAvatar: conv.peerAvatar,
                            ),
                          ),
                        ).then((_) => _loadDashboardData());
                      },
                    ),
                  );
                }),
                const SizedBox(height: 20),
              ],

              // Alumni Peers Carousel
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Fellow Alumni', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  TextButton(onPressed: () => _openTab(1), child: const Text('Explore all')),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 160,
                child: _recommendedPeers.isEmpty
                    ? const Center(child: Text('No peers available'))
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _recommendedPeers.length,
                        itemBuilder: (ctx, i) {
                          final a = _recommendedPeers[i];
                          return Container(
                            width: 180,
                            margin: const EdgeInsets.only(right: 12),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                                  child: Text(a.fullName[0], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary)),
                                ),
                                const SizedBox(height: 8),
                                Text(a.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                Text(a.currentCompany ?? a.department, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                const Spacer(),
                                SizedBox(
                                  width: double.infinity,
                                  height: 30,
                                  child: OutlinedButton(
                                    style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => UserProfileDetailScreen(profile: a)),
                                      ).then((_) => _loadDashboardData());
                                    },
                                    child: const Text('View Profile', style: TextStyle(fontSize: 11)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickActionCard({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
