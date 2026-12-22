import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/job_opportunity.dart';
import '../../models/mentorship_request.dart';
import '../../models/project_item.dart';
import '../../models/user_profile.dart';
import '../../services/career_service.dart';
import '../../services/mentorship_service.dart';
import '../../services/project_service.dart';
import '../profile/user_profile_detail_screen.dart';

class HubScreen extends StatefulWidget {
  final UserProfile currentProfile;
  final int initialTab;

  const HubScreen({
    super.key,
    required this.currentProfile,
    this.initialTab = 0,
  });

  @override
  State<HubScreen> createState() => _HubScreenState();
}

class _HubScreenState extends State<HubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _projectService = ProjectService();
  final _careerService = CareerService();
  final _mentorshipService = MentorshipService();

  // Projects State
  List<ProjectItem> _projects = [];
  bool _isLoadingProjects = true;
  final _projectSearchController = TextEditingController();

  // Career State
  List<JobOpportunity> _jobs = [];
  bool _isLoadingJobs = true;
  String _selectedJobFilter = 'All';

  // Mentorship State
  List<UserProfile> _availableMentors = [];
  List<MentorshipRequest> _myMentorshipRequests = [];
  bool _isLoadingMentorship = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this, initialIndex: widget.initialTab);
    _loadAllHubData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _projectSearchController.dispose();
    super.dispose();
  }

  Future<void> _loadAllHubData() async {
    _loadProjects();
    _loadJobs();
    _loadMentorship();
  }

  Future<void> _loadProjects() async {
    setState(() => _isLoadingProjects = true);
    try {
      final list = await _projectService.getProjects(searchQuery: _projectSearchController.text);
      if (!mounted) return;
      setState(() {
        _projects = list;
        _isLoadingProjects = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingProjects = false);
    }
  }

  Future<void> _loadJobs() async {
    setState(() => _isLoadingJobs = true);
    try {
      final list = await _careerService.getJobOpportunities(
        filterType: _selectedJobFilter == 'Saved' ? 'All' : _selectedJobFilter,
        onlySaved: _selectedJobFilter == 'Saved',
      );
      if (!mounted) return;
      setState(() {
        _jobs = list;
        _isLoadingJobs = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingJobs = false);
    }
  }

  Future<void> _loadMentorship() async {
    setState(() => _isLoadingMentorship = true);
    try {
      final mentors = await _mentorshipService.getAvailableMentors();
      final myReqs = await _mentorshipService.getMyMentorshipRequests();
      if (!mounted) return;
      setState(() {
        _availableMentors = mentors;
        _myMentorshipRequests = myReqs;
        _isLoadingMentorship = false;
      });
    } catch (_) {
      if (mounted) setState(() => _isLoadingMentorship = false);
    }
  }

  // Projects Actions
  Future<void> _toggleProjectInterest(ProjectItem p) async {
    await _projectService.toggleProjectInterest(p.id);
    _loadProjects();
  }

  Future<void> _handleDeleteProject(ProjectItem p) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Project?'),
        content: Text('Are you sure you want to delete "${p.title}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _projectService.deleteProject(p.id);
      _loadProjects();
    }
  }

  Future<void> _handleRequestToJoinProject(ProjectItem p) async {
    try {
      await _projectService.requestToJoinProject(p.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Join request submitted to project owner!')),
      );
      _loadProjects();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  Future<void> _handleToggleSaveJob(JobOpportunity j) async {
    await _careerService.toggleSaveJob(j.id);
    _loadJobs();
  }

  Future<void> _handleApplyJob(JobOpportunity j) async {
    await _careerService.applyToJob(j.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Applied to ${j.title} at ${j.company}! Note: Development simulation.'),
        backgroundColor: AppColors.success,
      ),
    );
    _loadJobs();
  }

  Future<void> _handleMentorshipResponse(MentorshipRequest req, String status) async {
    await _mentorshipService.updateRequestStatus(req.id, status);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Mentorship request marked as ${status.toUpperCase()}.')),
    );
    _loadMentorship();
  }

  void _showCreateProjectDialog() {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final techCtrl = TextEditingController();
    final linkCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Project'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Project Title *', hintText: 'e.g. Campus Rover'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Description *', hintText: 'Project goals and architecture...'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: techCtrl,
                decoration: const InputDecoration(labelText: 'Tech Stack (comma separated)', hintText: 'Flutter, Python, ROS2'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: linkCtrl,
                decoration: const InputDecoration(labelText: 'GitHub / Demo URL', hintText: 'https://github.com/...'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleCtrl.text.trim().isEmpty || descCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop();
              final tech = techCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
              await _projectService.createProject(
                title: titleCtrl.text,
                description: descCtrl.text,
                techStack: tech,
                teamMembers: [widget.currentProfile.fullName],
                projectUrl: linkCtrl.text,
              );
              _loadProjects();
            },
            child: const Text('Post Project'),
          ),
        ],
      ),
    );
  }

  // Career Actions
  void _showPostJobDialog() {
    final titleCtrl = TextEditingController();
    final companyCtrl = TextEditingController(text: widget.currentProfile.currentCompany ?? '');
    final locationCtrl = TextEditingController(text: 'Bengaluru / Hybrid, India');
    final descCtrl = TextEditingController();
    final skillsCtrl = TextEditingController();
    final appUrlCtrl = TextEditingController();
    String type = 'Full-time';
    bool referral = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDState) => AlertDialog(
          title: const Text('Post Career Opportunity'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Role Title *', hintText: 'e.g. SDE-1')),
                const SizedBox(height: 10),
                TextField(controller: companyCtrl, decoration: const InputDecoration(labelText: 'Company *')),
                const SizedBox(height: 10),
                TextField(controller: locationCtrl, decoration: const InputDecoration(labelText: 'Location')),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: type,
                  items: ['Full-time', 'Internship'].map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
                  onChanged: (v) => setDState(() => type = v!),
                  decoration: const InputDecoration(labelText: 'Opportunity Type'),
                ),
                const SizedBox(height: 10),
                TextField(controller: descCtrl, maxLines: 3, decoration: const InputDecoration(labelText: 'Role Description')),
                const SizedBox(height: 10),
                TextField(controller: skillsCtrl, decoration: const InputDecoration(labelText: 'Skills Required (comma separated)')),
                const SizedBox(height: 10),
                TextField(controller: appUrlCtrl, decoration: const InputDecoration(labelText: 'Application Link')),
                const SizedBox(height: 10),
                CheckboxListTile(
                  title: const Text('Alumni Referral Offered', style: TextStyle(fontSize: 13)),
                  value: referral,
                  onChanged: (v) => setDState(() => referral = v ?? false),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () async {
                if (titleCtrl.text.trim().isEmpty || companyCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop();
                final skills = skillsCtrl.text.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                await _careerService.postOpportunity(
                  title: titleCtrl.text,
                  company: companyCtrl.text,
                  location: locationCtrl.text,
                  type: type,
                  description: descCtrl.text,
                  skillsRequired: skills,
                  applicationUrl: appUrlCtrl.text,
                  hasAlumniReferral: referral,
                );
                _loadJobs();
              },
              child: const Text('Post Listing'),
            ),
          ],
        ),
      ),
    );
  }

  // Mentorship Actions
  void _showRequestMentorshipDialog(UserProfile mentor) {
    final topicCtrl = TextEditingController(
      text: mentor.mentorshipTopics.isNotEmpty ? mentor.mentorshipTopics.first : 'Career & Technical Guidance',
    );
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Request Mentorship from ${mentor.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mentor: ${mentor.jobDesignation ?? "Alumnus"} at ${mentor.currentCompany ?? "Company"}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
            const SizedBox(height: 12),
            TextField(
              controller: topicCtrl,
              decoration: const InputDecoration(labelText: 'Mentorship Topic *', hintText: 'e.g. Cloud System Design, Resume Review'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Your Note / Questions', hintText: 'Introduce your background and goals...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (topicCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop();
              try {
                await _mentorshipService.requestMentorship(
                  alumniId: mentor.id,
                  topic: topicCtrl.text,
                  note: noteCtrl.text,
                );
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mentorship request sent successfully!')),
                );
                _loadMentorship();
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                );
              }
            },
            child: const Text('Submit Request'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAlumni = widget.currentProfile.isAlumni;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Opportunities & Hub'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(icon: Icon(Icons.hub_outlined, size: 20), text: 'Projects'),
            Tab(icon: Icon(Icons.work_outline, size: 20), text: 'Careers'),
            Tab(icon: Icon(Icons.school_outlined, size: 20), text: 'Mentorship'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildProjectsTab(),
          _buildCareerTab(isAlumni),
          _buildMentorshipTab(),
        ],
      ),
    );
  }

  // TAB 1: PROJECTS
  Widget _buildProjectsTab() {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _projectSearchController,
                  decoration: InputDecoration(
                    hintText: 'Search campus projects & tech stack...',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  ),
                  onSubmitted: (_) => _loadProjects(),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton.icon(
                onPressed: _showCreateProjectDialog,
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Post'),
                style: ElevatedButton.styleFrom(visualDensity: VisualDensity.compact),
              ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingProjects
              ? const Center(child: CircularProgressIndicator())
              : _projects.isEmpty
                  ? _buildEmptyState('No Projects Found', 'Post an engineering project to collaborate with peers and mentors.')
                  : RefreshIndicator(
                      onRefresh: _loadProjects,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _projects.length,
                        itemBuilder: (ctx, i) {
                          final p = _projects[i];
                          final isInterested = p.interestedUserIds.contains(widget.currentProfile.id);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(p.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                                        child: Text(p.ownerRole.toUpperCase(), style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.primary)),
                                      ),
                                      if (p.ownerId == widget.currentProfile.id) ...[
                                        const SizedBox(width: 4),
                                        IconButton(
                                          icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.error),
                                          tooltip: 'Delete Project',
                                          onPressed: () => _handleDeleteProject(p),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text('By ${p.ownerName} • ${p.category}', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                  const SizedBox(height: 10),
                                  Text(p.description, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textPrimary)),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: p.techStack.map((tech) {
                                      return Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(6), border: Border.all(color: AppColors.border)),
                                        child: Text(tech, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: AppColors.textSecondary)),
                                      );
                                    }).toList(),
                                  ),
                                  const Divider(height: 24),
                                  Row(
                                    children: [
                                      Text('${p.teamMembers.length} / ${p.teamSize} Members', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                                      const Spacer(),
                                      if (!p.teamMembers.contains(widget.currentProfile.fullName) && p.ownerId != widget.currentProfile.id) ...[
                                        TextButton.icon(
                                          onPressed: () => _handleRequestToJoinProject(p),
                                          icon: const Icon(Icons.group_add_outlined, size: 16),
                                          label: Text(
                                            p.joinRequests.contains(widget.currentProfile.id) ? 'Requested' : 'Join Team',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                      ],
                                      OutlinedButton.icon(
                                        onPressed: () => _toggleProjectInterest(p),
                                        icon: Icon(isInterested ? Icons.favorite : Icons.favorite_border, size: 16, color: isInterested ? AppColors.error : null),
                                        label: Text(
                                          isInterested ? 'Interested (${p.interestedUserIds.length})' : 'Express Interest (${p.interestedUserIds.length})',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  // TAB 2: CAREER
  Widget _buildCareerTab(bool isAlumni) {
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Wrap(
                spacing: 8,
                children: ['All', 'Internship', 'Full-time', 'Saved'].map((type) {
                  final isSelected = _selectedJobFilter == type;
                  return ChoiceChip(
                    label: Text(type),
                    selected: isSelected,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(color: isSelected ? Colors.white : AppColors.textPrimary, fontSize: 12, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal),
                    onSelected: (_) {
                      setState(() => _selectedJobFilter = type);
                      _loadJobs();
                    },
                  );
                }).toList(),
              ),
              const Spacer(),
              if (isAlumni)
                ElevatedButton.icon(
                  onPressed: _showPostJobDialog,
                  icon: const Icon(Icons.add, size: 16),
                  label: const Text('Post Job'),
                  style: ElevatedButton.styleFrom(visualDensity: VisualDensity.compact),
                ),
            ],
          ),
        ),
        Expanded(
          child: _isLoadingJobs
              ? const Center(child: CircularProgressIndicator())
              : _jobs.isEmpty
                  ? _buildEmptyState('No Career Listings', 'Check back later for new internships and alumni opportunities.')
                  : RefreshIndicator(
                      onRefresh: _loadJobs,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _jobs.length,
                        itemBuilder: (ctx, i) {
                          final job = _jobs[i];

                          return Card(
                            margin: const EdgeInsets.only(bottom: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(job.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                            const SizedBox(height: 2),
                                            Text('${job.company} • ${job.location}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                                          ],
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: job.isInternship ? AppColors.secondary.withValues(alpha: 0.12) : AppColors.primary.withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          job.type.toUpperCase(),
                                          style: TextStyle(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: job.isInternship ? AppColors.secondary : AppColors.primary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (job.hasAlumniReferral) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        const Icon(Icons.workspace_premium_rounded, size: 16, color: AppColors.secondary),
                                        const SizedBox(width: 4),
                                        Text('Alumni Referral Offered by ${job.postedByName}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.secondary)),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 10),
                                  Text(job.description, style: const TextStyle(fontSize: 13, height: 1.4, color: AppColors.textPrimary)),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    children: job.skillsRequired.map((s) {
                                      return Chip(
                                        label: Text(s, style: const TextStyle(fontSize: 11)),
                                        visualDensity: VisualDensity.compact,
                                        backgroundColor: AppColors.background,
                                      );
                                    }).toList(),
                                  ),
                                  const Divider(height: 24),
                                  Row(
                                    children: [
                                      Text('Posted ${_formatDaysAgo(job.postedAt)}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                                      const Spacer(),
                                      IconButton(
                                        icon: Icon(
                                          job.savedByUserIds.contains(widget.currentProfile.id)
                                              ? Icons.bookmark
                                              : Icons.bookmark_border,
                                          color: job.savedByUserIds.contains(widget.currentProfile.id)
                                              ? AppColors.primary
                                              : AppColors.textSecondary,
                                        ),
                                        tooltip: 'Save Job',
                                        onPressed: () => _handleToggleSaveJob(job),
                                      ),
                                      const SizedBox(width: 4),
                                      ElevatedButton(
                                        onPressed: job.appliedByUserIds.contains(widget.currentProfile.id)
                                            ? null
                                            : () => _handleApplyJob(job),
                                        child: Text(job.appliedByUserIds.contains(widget.currentProfile.id) ? 'Applied' : 'Apply Now'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }

  // TAB 3: MENTORSHIP
  Widget _buildMentorshipTab() {
    return _isLoadingMentorship
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: _loadMentorship,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_myMentorshipRequests.isNotEmpty) ...[
                  Text(
                    widget.currentProfile.isAlumni ? 'Student Mentorship Inquiries' : 'My Active Mentorship Requests',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 10),
                  ..._myMentorshipRequests.map((req) {
                    final isPending = req.isPending;
                    final isAccepted = req.isAccepted;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  backgroundColor: isAccepted ? AppColors.secondary.withValues(alpha: 0.15) : AppColors.primary.withValues(alpha: 0.15),
                                  child: Icon(isAccepted ? Icons.check : Icons.hourglass_top, color: isAccepted ? AppColors.secondary : AppColors.primary, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(req.topic, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                                      Text(
                                        widget.currentProfile.isAlumni ? 'From: ${req.studentName} (${req.studentDepartment})' : 'Mentor: ${req.alumniName}',
                                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: isAccepted ? AppColors.success.withValues(alpha: 0.1) : AppColors.accent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    req.status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: isAccepted ? AppColors.success : AppColors.accent,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (req.note.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
                                child: Text('"${req.note}"', style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic)),
                              ),
                            ],
                            if (widget.currentProfile.isAlumni && isPending) ...[
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  TextButton(
                                    onPressed: () => _handleMentorshipResponse(req, 'rejected'),
                                    child: const Text('Decline'),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.secondary),
                                    onPressed: () => _handleMentorshipResponse(req, 'accepted'),
                                    child: const Text('Accept Mentorship', style: TextStyle(color: Colors.white)),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 20),
                ],

                const Text('Available Alumni Mentors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('Connect with graduates eager to share career guidance and industry insight.', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 14),

                if (_availableMentors.isEmpty)
                  _buildEmptyState('No Mentors Available', 'Check back later as more alumni mentors open mentorship slots.')
                else
                  ..._availableMentors.map((mentor) {
                    return Card(
                      margin: const EdgeInsets.only(bottom: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 26,
                                  backgroundColor: AppColors.secondary.withValues(alpha: 0.15),
                                  child: Text(mentor.fullName[0], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: AppColors.secondary)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(mentor.fullName, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                                      Text('${mentor.jobDesignation ?? "Mentor"} at ${mentor.currentCompany ?? "Company"}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                      Text('${mentor.department} • Class of ${mentor.graduationYear ?? 2021}', style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (mentor.bio != null && mentor.bio!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(mentor.bio!, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                            ],
                            if (mentor.mentorshipTopics.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                children: mentor.mentorshipTopics.map((t) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: AppColors.secondary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(6)),
                                    child: Text(t, style: const TextStyle(fontSize: 11, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                                  );
                                }).toList(),
                              ),
                            ],
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                TextButton(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => UserProfileDetailScreen(profile: mentor)),
                                    );
                                  },
                                  child: const Text('View Profile'),
                                ),
                                ElevatedButton.icon(
                                  onPressed: () => _showRequestMentorshipDialog(mentor),
                                  icon: const Icon(Icons.school, size: 16),
                                  label: const Text('Request Mentorship'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
              ],
            ),
          );
  }

  String _formatDaysAgo(DateTime date) {
    final diff = DateTime.now().difference(date).inDays;
    return diff <= 0 ? 'today' : '$diff days ago';
  }

  Widget _buildEmptyState(String title, String subtitle) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.dashboard_outlined, size: 56, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 14),
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            const SizedBox(height: 6),
            Text(subtitle, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
