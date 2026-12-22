import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/dummy_account.dart';
import '../../models/job_opportunity.dart';
import '../../models/pending_request.dart';
import '../../models/project_item.dart';
import '../../models/user_report.dart';
import '../../services/admin_service.dart';
import '../../services/auth_service.dart';
import '../../services/career_service.dart';
import '../../services/project_service.dart';
import '../../widgets/dev_account_switcher_modal.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/primary_button.dart';
import '../../widgets/stat_card.dart';
import '../onboarding/welcome_screen.dart';

class AdminDashboard extends StatefulWidget {
  final AdminService? adminService;

  const AdminDashboard({super.key, this.adminService});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final AdminService _adminService;
  final _authService = AuthService();
  final _projectService = ProjectService();
  final _careerService = CareerService();

  // State data
  Map<String, dynamic> _stats = {};
  List<DummyAccount> _users = [];
  List<UserReport> _reports = [];
  List<PendingRequest> _pendingRequests = [];
  List<ProjectItem> _projects = [];
  List<JobOpportunity> _jobs = [];

  bool _isLoading = true;
  String _userSearchQuery = '';
  String _selectedRoleFilter = 'all';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 5, vsync: this);
    _adminService = widget.adminService ?? AdminService();
    _loadAllAdminData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadAllAdminData() async {
    setState(() => _isLoading = true);
    try {
      final stats = await _adminService.getPlatformStatistics();
      final users = await _adminService.getAllUsers(role: _selectedRoleFilter, query: _userSearchQuery);
      final reports = await _adminService.getReportedUsers();
      final pending = await _adminService.getPendingRequests();
      final projects = await _projectService.getProjects();
      final jobs = await _careerService.getJobOpportunities();

      if (!mounted) return;
      setState(() {
        _stats = stats;
        _users = users;
        _reports = reports;
        _pendingRequests = pending;
        _projects = projects;
        _jobs = jobs;
        _isLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleToggleUserStatus(DummyAccount user) async {
    final newStatus = !user.isActive;
    await _adminService.toggleUserStatus(user.id, newStatus);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${user.fullName} is now ${newStatus ? "Active" : "Deactivated"}'),
        backgroundColor: newStatus ? AppColors.success : AppColors.error,
      ),
    );
    _loadAllAdminData();
  }

  Future<void> _handleResolveReport(UserReport report, String action) async {
    await _adminService.resolveReport(report.id, action);
    if (action == 'resolved') {
      // Deactivate reported user
      await _adminService.toggleUserStatus(report.reportedUserId, false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Report ${action == "resolved" ? "actioned and user deactivated" : "dismissed"}.'),
      ),
    );
    _loadAllAdminData();
  }

  Future<void> _handleApprovePending(PendingRequest req) async {
    final res = await _adminService.approvePendingSignup(requestId: req.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(res['message'] ?? 'Signup request approved.'),
        backgroundColor: AppColors.success,
      ),
    );
    _loadAllAdminData();
  }

  Future<void> _handleRemoveProject(ProjectItem project) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Project?'),
        content: Text('Are you sure you want to remove "${project.title}" from the platform?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _adminService.removeModeratedProject(project.id);
      if (!mounted) return;
      _loadAllAdminData();
    }
  }

  Future<void> _handleRemoveJob(JobOpportunity job) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Job Listing?'),
        content: Text('Are you sure you want to remove "${job.title}" at ${job.company}?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _adminService.removeModeratedJob(job.id);
      if (!mounted) return;
      _loadAllAdminData();
    }
  }

  void _showUserDetailsModal(DummyAccount user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                  child: Text(user.fullName[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.fullName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      Text('${user.role.toUpperCase()} • ${user.department}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text('Register Number: ${user.registerNo}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            Text('Official Email: ${user.email}', style: const TextStyle(fontSize: 14)),
            const SizedBox(height: 6),
            Text('Account Status: ${user.isActive ? "ACTIVE" : "SUSPENDED"}',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: user.isActive ? AppColors.success : AppColors.error)),
            if (user.currentCompany != null) ...[
              const SizedBox(height: 6),
              Text('Company: ${user.currentCompany} (${user.jobDesignation ?? "Alumni"})', style: const TextStyle(fontSize: 14)),
            ],
            if (user.bio != null) ...[
              const SizedBox(height: 12),
              Text('Biography:\n${user.bio}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              label: user.isActive ? 'Deactivate Account' : 'Activate Account',
              onPressed: () {
                Navigator.of(ctx).pop();
                _handleToggleUserStatus(user);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Console'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.swap_horiz_rounded),
            tooltip: 'Switch Demo Account',
            onPressed: () => DevAccountSwitcherModal.show(context),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadAllAdminData,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              await _authService.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                (route) => false,
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: [
            const Tab(text: 'Overview'),
            Tab(text: 'Users (${_users.length})'),
            Tab(text: 'Reports (${_reports.where((r) => r.status == "pending").length})'),
            const Tab(text: 'Content Moderation'),
            Tab(text: 'Verifications (${_pendingRequests.length})'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(),
                _buildUsersTab(),
                _buildReportsTab(),
                _buildContentModerationTab(),
                _buildVerificationsTab(),
              ],
            ),
    );
  }

  Widget _buildOverviewTab() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [AppColors.primary, AppColors.primary.withValues(alpha: 0.85)],
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Institutional Oversight & Moderation',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 18),
                ),
                SizedBox(height: 6),
                Text(
                  'Platform audit metrics, member account controls, and campus safety moderation.',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Stat cards grid
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              StatCard(
                title: 'Enrolled Students',
                value: '${_stats["total_students"] ?? 0}',
                icon: Icons.school_rounded,
                color: AppColors.primary,
              ),
              StatCard(
                title: 'Alumni Network',
                value: '${_stats["total_alumni"] ?? 0}',
                icon: Icons.workspace_premium_rounded,
                color: AppColors.secondary,
              ),
              StatCard(
                title: 'Campus Projects',
                value: '${_stats["total_projects"] ?? 0}',
                icon: Icons.rocket_launch_rounded,
                color: Colors.indigo,
              ),
              StatCard(
                title: 'Career Postings',
                value: '${_stats["total_jobs"] ?? 0}',
                icon: Icons.work_outline_rounded,
                color: Colors.teal,
              ),
              StatCard(
                title: 'Pending Reports',
                value: '${_stats["pending_reports"] ?? 0}',
                icon: Icons.report_problem_outlined,
                color: AppColors.error,
              ),
              StatCard(
                title: 'Verifications',
                value: '${_stats["pending_verifications"] ?? 0}',
                icon: Icons.verified_user_outlined,
                color: AppColors.accent,
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Quick actions
          const Text('Administrative Actions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
            leading: const Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
            title: const Text('Switch Demo Account', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Test workflows as Student or Alumni directly'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => DevAccountSwitcherModal.show(context),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
            leading: const Icon(Icons.people_outline_rounded, color: AppColors.secondary),
            title: const Text('Manage User Accounts', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Search, inspect, and toggle active user accounts'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => _tabController.animateTo(1),
          ),
        ],
      ),
    );
  }

  Widget _buildUsersTab() {
    return Column(
      children: [
        // Search and filter bar
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                decoration: InputDecoration(
                  hintText: 'Search by name, reg no, dept, company...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _userSearchQuery.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: () {
                            setState(() => _userSearchQuery = '');
                            _loadAllAdminData();
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: const BorderSide(color: AppColors.border)),
                ),
                onChanged: (val) {
                  setState(() => _userSearchQuery = val);
                  _loadAllAdminData();
                },
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: const Text('All Roles'),
                      selected: _selectedRoleFilter == 'all',
                      onSelected: (_) {
                        setState(() => _selectedRoleFilter = 'all');
                        _loadAllAdminData();
                      },
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: const Text('Students'),
                      selected: _selectedRoleFilter == 'student',
                      onSelected: (_) {
                        setState(() => _selectedRoleFilter = 'student');
                        _loadAllAdminData();
                      },
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: const Text('Alumni'),
                      selected: _selectedRoleFilter == 'alumni',
                      onSelected: (_) {
                        setState(() => _selectedRoleFilter = 'alumni');
                        _loadAllAdminData();
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Users list
        Expanded(
          child: _users.isEmpty
              ? const EmptyStateView(
                  icon: Icons.person_off_rounded,
                  title: 'No Members Found',
                  message: 'No users matching your search filters.',
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  itemCount: _users.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (ctx, idx) {
                    final u = _users[idx];
                    final color = u.isStudent ? AppColors.primary : (u.isAlumni ? AppColors.secondary : AppColors.accent);

                    return Card(
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: color.withValues(alpha: 0.15),
                          child: Text(u.fullName.isNotEmpty ? u.fullName[0].toUpperCase() : 'U', style: TextStyle(color: color, fontWeight: FontWeight.bold)),
                        ),
                        title: Row(
                          children: [
                            Expanded(child: Text(u.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: u.isActive ? AppColors.success.withValues(alpha: 0.1) : AppColors.error.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                u.isActive ? 'ACTIVE' : 'DEACTIVATED',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: u.isActive ? AppColors.success : AppColors.error),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text('${u.registerNo} • ${u.role.toUpperCase()} • ${u.department}', style: const TextStyle(fontSize: 12)),
                        trailing: IconButton(
                          icon: Icon(u.isActive ? Icons.block_rounded : Icons.check_circle_outline_rounded,
                              color: u.isActive ? AppColors.error : AppColors.success),
                          tooltip: u.isActive ? 'Deactivate' : 'Activate',
                          onPressed: () => _handleToggleUserStatus(u),
                        ),
                        onTap: () => _showUserDetailsModal(u),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildReportsTab() {
    if (_reports.isEmpty) {
      return const EmptyStateView(
        icon: Icons.check_circle_outline_rounded,
        title: 'Safety Queue Clear',
        message: 'No active reports submitted by students or alumni.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _reports.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (ctx, idx) {
        final r = _reports[idx];
        final isPending = r.status == 'pending';

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.report_problem_rounded, color: AppColors.error, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text('Report on ${r.reportedUserName} (${r.reportedUserRole.toUpperCase()})',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isPending ? AppColors.accent.withValues(alpha: 0.2) : Colors.grey.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(r.status.toUpperCase(), style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isPending ? AppColors.accent : Colors.grey)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text('Reported By: ${r.reporterName}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.grey[50], borderRadius: BorderRadius.circular(8)),
                child: Text('Reason: "${r.reason}"', style: const TextStyle(fontSize: 13, fontStyle: FontStyle.italic)),
              ),
              if (isPending) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => _handleResolveReport(r, 'dismissed'),
                      child: const Text('Dismiss Report'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                      onPressed: () => _handleResolveReport(r, 'resolved'),
                      child: const Text('Deactivate Member', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildContentModerationTab() {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: Colors.white,
            child: const TabBar(
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              tabs: [
                Tab(text: 'Campus Projects'),
                Tab(text: 'Career Postings'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Projects moderation
                _projects.isEmpty
                    ? const EmptyStateView(icon: Icons.rocket_rounded, title: 'No Projects', message: 'No campus projects.')
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _projects.length,
                        itemBuilder: (ctx, idx) {
                          final p = _projects[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
                            child: ListTile(
                              title: Text(p.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Owner: ${p.ownerName} (${p.ownerRole}) • ${p.category}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                tooltip: 'Remove Inappropriate Project',
                                onPressed: () => _handleRemoveProject(p),
                              ),
                            ),
                          );
                        },
                      ),

                // Jobs moderation
                _jobs.isEmpty
                    ? const EmptyStateView(icon: Icons.work_off_rounded, title: 'No Jobs', message: 'No career postings.')
                    : ListView.builder(
                        padding: const EdgeInsets.all(14),
                        itemCount: _jobs.length,
                        itemBuilder: (ctx, idx) {
                          final j = _jobs[idx];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: AppColors.border)),
                            child: ListTile(
                              title: Text(j.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              subtitle: Text('Posted by: ${j.postedByName} • ${j.company}'),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                tooltip: 'Remove Inappropriate Listing',
                                onPressed: () => _handleRemoveJob(j),
                              ),
                            ),
                          );
                        },
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationsTab() {
    if (_pendingRequests.isEmpty) {
      return const EmptyStateView(
        icon: Icons.check_circle_outline_rounded,
        title: 'Review Queue Clear',
        message: 'No pending student or alumni signup verification requests.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _pendingRequests.length,
      itemBuilder: (ctx, idx) {
        final req = _pendingRequests[idx];
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: AppColors.border)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(req.submittedName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: req.role == 'student' ? AppColors.primary.withValues(alpha: 0.1) : AppColors.secondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(req.role.toUpperCase(),
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: req.role == 'student' ? AppColors.primary : AppColors.secondary)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text('Register Number: ${req.registerNo}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 12),
                PrimaryButton(
                  label: 'Verify & Approve Record',
                  icon: Icons.verified_user_outlined,
                  onPressed: () => _handleApprovePending(req),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
