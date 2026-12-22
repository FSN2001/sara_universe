import 'package:flutter/material.dart';
import '../../core/config/dev_mode_config.dart';
import '../../core/constants/app_colors.dart';
import '../../models/chat_conversation.dart';
import '../../models/connection_request.dart';
import '../../models/job_opportunity.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/career_service.dart';
import '../../services/chat_service.dart';
import '../../services/directory_service.dart';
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

class StudentDashboard extends StatefulWidget {
  final UserProfile profile;
  final AuthService? authService;

  const StudentDashboard({
    super.key,
    required this.profile,
    this.authService,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _currentIndex = 0;
  late final AuthService _authService;
  late final DirectoryService _directoryService;
  late final NetworkingService _networkingService;
  late final CareerService _careerService;
  late final ChatService _chatService;
  late final NotificationService _notificationService;
  late final ProfileService _profileService;

  late UserProfile _currentProfile;
  List<UserProfile> _suggestedAlumni = [];
  List<UserProfile> _recommendedPeers = [];
  List<ConnectionRequest> _pendingRequests = [];
  List<JobOpportunity> _featuredJobs = [];
  List<ChatConversation> _recentConversations = [];
  int _unreadNotifications = 0;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _directoryService = DirectoryService();
    _networkingService = NetworkingService();
    _careerService = CareerService();
    _chatService = ChatService();
    _notificationService = NotificationService();
    _profileService = ProfileService();
    _currentProfile = widget.profile;
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    try {
      final updatedProfile = await _profileService.getCurrentUserProfile();
      final alumni = await _directoryService.getSuggestedAlumni(limit: 5);
      final peers = await _directoryService.searchProfiles(role: 'student');
      final reqs = await _networkingService.getReceivedPendingRequests();
      final jobs = await _careerService.getJobOpportunities(filterType: 'Internship');
      final convs = await _chatService.getConversations();
      final unreadCount = await _notificationService.getUnreadCount();

      if (!mounted) return;
      setState(() {
        if (updatedProfile != null) _currentProfile = updatedProfile;
        _suggestedAlumni = alumni;
        _recommendedPeers = peers.where((p) => p.id != _currentProfile.id).take(4).toList();
        _pendingRequests = reqs;
        _featuredJobs = jobs.take(3).toList();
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
      const DirectoryScreen(initialRoleFilter: 'alumni'),
      HubScreen(currentProfile: _currentProfile),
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
                    colors: [AppColors.primary, AppColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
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
                        const Text('Welcome back,', style: TextStyle(color: Colors.white70, fontSize: 13)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text('STUDENT', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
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
                      '${p.department} • ${p.academicYear ?? "Pre-Final Year"}',
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Profile Completion Indicator (Phase 1)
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
                        const Text(
                          'Profile Strength',
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                        Text(
                          '$completion%',
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: completion / 100,
                        minHeight: 8,
                        backgroundColor: AppColors.background,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          completion >= 80 ? AppColors.secondary : AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            completion >= 85
                                ? 'Your profile is ready for mentor and peer discovery!'
                                : 'Add your skills and career interests to connect with alumni mentors.',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(builder: (_) => EditProfileScreen(profile: p)),
                            ).then((_) => _loadDashboardData());
                          },
                          child: const Text('Complete', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                        ),
                      ],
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
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.person_add_rounded, color: AppColors.primary),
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

              // Quick Actions / Navigation
              Row(
                children: [
                  _buildQuickActionCard(
                    icon: Icons.person_search_rounded,
                    label: 'Find Mentors',
                    color: AppColors.secondary,
                    onTap: () => _openTab(1),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionCard(
                    icon: Icons.hub_rounded,
                    label: 'Campus Projects',
                    color: AppColors.primary,
                    onTap: () => _openTab(2),
                  ),
                  const SizedBox(width: 12),
                  _buildQuickActionCard(
                    icon: Icons.work_rounded,
                    label: 'Internships',
                    color: const Color(0xFFD97706),
                    onTap: () => _openTab(2),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Suggested Alumni (Phase 1)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Suggested Alumni Mentors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                  TextButton(onPressed: () => _openTab(1), child: const Text('See all')),
                ],
              ),
              const SizedBox(height: 8),

              SizedBox(
                height: 170,
                child: _suggestedAlumni.isEmpty
                    ? const Center(child: Text('No alumni available'))
                    : ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _suggestedAlumni.length,
                        itemBuilder: (ctx, i) {
                          final a = _suggestedAlumni[i];
                          return Container(
                            width: 190,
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
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                                      child: Text(a.fullName[0], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.secondary)),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(a.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                          Text(a.currentCompany ?? 'Alumnus', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  a.jobDesignation ?? 'Senior Professional',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                                ),
                                const Spacer(),
                                SizedBox(
                                  width: double.infinity,
                                  height: 32,
                                  child: ElevatedButton(
                                    style: ElevatedButton.styleFrom(
                                      padding: EdgeInsets.zero,
                                      backgroundColor: AppColors.secondary,
                                    ),
                                    onPressed: () {
                                      Navigator.of(context).push(
                                        MaterialPageRoute(builder: (_) => UserProfileDetailScreen(profile: a)),
                                      ).then((_) => _loadDashboardData());
                                    },
                                    child: const Text('View & Connect', style: TextStyle(fontSize: 11)),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
              const SizedBox(height: 24),

              // Recommended Peers (Phase 1)
              if (_recommendedPeers.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Recommended Peers', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    TextButton(onPressed: () => _openTab(1), child: const Text('See all')),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 150,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _recommendedPeers.length,
                    itemBuilder: (ctx, i) {
                      final p = _recommendedPeers[i];
                      return Container(
                        width: 170,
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
                              radius: 18,
                              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                              child: Text(p.fullName[0], style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary)),
                            ),
                            const SizedBox(height: 8),
                            Text(p.fullName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                            Text(p.department, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                            const Spacer(),
                            SizedBox(
                              width: double.infinity,
                              height: 30,
                              child: OutlinedButton(
                                style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => UserProfileDetailScreen(profile: p)),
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

              // Featured Career Opportunities (Phase 1 & 6)
              if (_featuredJobs.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Featured Internships', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    TextButton(onPressed: () => _openTab(2), child: const Text('See All Jobs')),
                  ],
                ),
                ..._featuredJobs.map((job) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFD97706).withValues(alpha: 0.15),
                        child: const Icon(Icons.work_outline, color: Color(0xFFD97706), size: 18),
                      ),
                      title: Text(job.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      subtitle: Text('${job.company} • ${job.hasAlumniReferral ? "Referral Available" : job.location}', style: const TextStyle(fontSize: 12)),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
                      onTap: () => _openTab(2),
                    ),
                  );
                }),
              ],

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
