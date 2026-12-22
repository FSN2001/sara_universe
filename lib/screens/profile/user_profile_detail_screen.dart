import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/connection_request.dart';
import '../../models/user_profile.dart';
import '../../services/chat_service.dart';
import '../../services/networking_service.dart';
import '../chat/chat_conversation_screen.dart';

class UserProfileDetailScreen extends StatefulWidget {
  final UserProfile profile;
  final NetworkingService? networkingService;
  final ChatService? chatService;

  const UserProfileDetailScreen({
    super.key,
    required this.profile,
    this.networkingService,
    this.chatService,
  });

  @override
  State<UserProfileDetailScreen> createState() => _UserProfileDetailScreenState();
}

class _UserProfileDetailScreenState extends State<UserProfileDetailScreen> {
  late final NetworkingService _networkingService;
  late final ChatService _chatService;

  ConnectionStateStatus _connectionStatus = ConnectionStateStatus.none;
  bool _isLoadingStatus = true;
  bool _isActionLoading = false;

  @override
  void initState() {
    super.initState();
    _networkingService = widget.networkingService ?? NetworkingService();
    _chatService = widget.chatService ?? ChatService();
    _loadConnectionStatus();
  }

  Future<void> _loadConnectionStatus() async {
    setState(() => _isLoadingStatus = true);
    final status = await _networkingService.getConnectionStatus(widget.profile.id);
    if (!mounted) return;
    setState(() {
      _connectionStatus = status;
      _isLoadingStatus = false;
    });
  }

  Future<void> _handleConnect() async {
    final messageController = TextEditingController(
      text: 'Hi ${widget.profile.fullName}, I would like to connect with you on Sara Universe!',
    );

    final shouldSend = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Connect with ${widget.profile.fullName}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Include a personal note to introduce yourself:',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Add an optional note...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Send Invitation'),
          ),
        ],
      ),
    );

    if (shouldSend != true) return;

    setState(() => _isActionLoading = true);
    try {
      await _networkingService.sendConnectionRequest(
        receiverId: widget.profile.id,
        message: messageController.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Connection request sent successfully!')),
      );
      await _loadConnectionStatus();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isActionLoading = false);
    }
  }

  Future<void> _handleOpenChat() async {
    try {
      final convId = await _chatService.getOrCreateConversation(widget.profile.id);
      if (!mounted) return;
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChatConversationScreen(
            conversationId: convId,
            peerId: widget.profile.id,
            peerName: widget.profile.fullName,
            peerRole: widget.profile.role,
            peerDepartment: widget.profile.department,
            peerAvatar: widget.profile.avatarUrl,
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

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final isStudent = p.isStudent;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(p.fullName),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Header Banner & Profile Overview
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 46,
                    backgroundColor: isStudent
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : AppColors.secondary.withValues(alpha: 0.15),
                    child: Text(
                      p.fullName.isNotEmpty ? p.fullName[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: isStudent ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    p.fullName,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  // Role Badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isStudent
                          ? AppColors.primary.withValues(alpha: 0.1)
                          : AppColors.secondary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      p.isCollegeVerified
                          ? (isStudent ? 'VERIFIED STUDENT' : 'VERIFIED ALUMNI')
                          : (isStudent ? 'STUDENT (SELF-DECLARED)' : 'ALUMNI (SELF-DECLARED)'),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: isStudent ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${p.department} • ${p.college}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  if (!isStudent && p.currentCompany != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${p.jobDesignation ?? "Professional"} at ${p.currentCompany}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                  const SizedBox(height: 18),
                  // Connect / Message Action Buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isLoadingStatus)
                        const SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else if (_connectionStatus == ConnectionStateStatus.accepted)
                        ElevatedButton.icon(
                          onPressed: _handleOpenChat,
                          icon: const Icon(Icons.chat_bubble_outline, size: 18),
                          label: const Text('Message'),
                        )
                      else if (_connectionStatus == ConnectionStateStatus.pending ||
                          _connectionStatus == ConnectionStateStatus.pendingSent ||
                          _connectionStatus == ConnectionStateStatus.pendingReceived)
                        OutlinedButton.icon(
                          onPressed: null,
                          icon: const Icon(Icons.hourglass_top_rounded, size: 18),
                          label: Text(
                            _connectionStatus == ConnectionStateStatus.pendingReceived
                                ? 'Pending Your Response'
                                : 'Request Pending',
                          ),
                        )
                      else
                        ElevatedButton.icon(
                          onPressed: _isActionLoading ? null : _handleConnect,
                          icon: const Icon(Icons.person_add_outlined, size: 18),
                          label: const Text('Connect'),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Bio / About
            if (p.bio != null && p.bio!.isNotEmpty)
              _buildSectionCard(
                title: 'About',
                child: Text(
                  p.bio!,
                  style: const TextStyle(fontSize: 14, height: 1.5, color: AppColors.textPrimary),
                ),
              ),

            // Academic & Professional Details
            _buildSectionCard(
              title: isStudent ? 'Academic Information' : 'Professional Background',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isStudent) ...[
                    if (p.academicYear != null) _buildInfoRow('Academic Year', p.academicYear!),
                    if (p.semester != null) _buildInfoRow('Semester', 'Semester ${p.semester}'),
                    if (p.graduationYear != null) _buildInfoRow('Expected Graduation', '${p.graduationYear}'),
                    if (p.careerInterests.isNotEmpty)
                      _buildInfoRow('Career Interests', p.careerInterests.join(', ')),
                  ] else ...[
                    if (p.currentCompany != null) _buildInfoRow('Current Company', p.currentCompany!),
                    if (p.jobDesignation != null) _buildInfoRow('Job Designation', p.jobDesignation!),
                    if (p.industry != null) _buildInfoRow('Industry', p.industry!),
                    if (p.workExperienceYears != null)
                      _buildInfoRow('Experience', '${p.workExperienceYears} Years'),
                    if (p.graduationYear != null) _buildInfoRow('Class of', '${p.graduationYear}'),
                    _buildInfoRow(
                      'Mentorship',
                      p.isAvailableForMentorship ? 'Available for Mentorship' : 'Not available currently',
                    ),
                  ],
                ],
              ),
            ),

            // Skills
            if (p.skills.isNotEmpty || p.technicalSkills.isNotEmpty)
              _buildSectionCard(
                title: 'Skills & Expertise',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: {
                    ...p.skills,
                    ...p.technicalSkills,
                  }.map((skill) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                      ),
                      child: Text(
                        skill,
                        style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                      ),
                    );
                  }).toList(),
                ),
              ),

            // Mentorship Topics (for Alumni)
            if (!isStudent && p.mentorshipTopics.isNotEmpty)
              _buildSectionCard(
                title: 'Mentorship Areas',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: p.mentorshipTopics.map((topic) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.check_circle_outline, size: 16, color: AppColors.secondary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(topic, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            // Projects (for Students)
            if (isStudent && p.projects.isNotEmpty)
              _buildSectionCard(
                title: 'Projects & Highlights',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: p.projects.map((proj) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(Icons.folder_open_rounded, size: 16, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(proj, style: const TextStyle(fontSize: 13, color: AppColors.textPrimary)),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),

            // Links (LinkedIn & Portfolio)
            if ((p.linkedinUrl != null && p.linkedinUrl!.isNotEmpty) ||
                (p.portfolioUrl != null && p.portfolioUrl!.isNotEmpty))
              _buildSectionCard(
                title: 'Professional Profiles',
                child: Column(
                  children: [
                    if (p.linkedinUrl != null && p.linkedinUrl!.isNotEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.link, color: AppColors.primary),
                        title: const Text('LinkedIn Profile'),
                        subtitle: Text(p.linkedinUrl!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                    if (p.portfolioUrl != null && p.portfolioUrl!.isNotEmpty)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.language, color: AppColors.primary),
                        title: const Text('Portfolio / GitHub'),
                        subtitle: Text(p.portfolioUrl!, maxLines: 1, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                ),
              ),

            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const Divider(height: 20),
          child,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
