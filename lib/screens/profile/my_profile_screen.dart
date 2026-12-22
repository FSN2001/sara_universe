import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import '../onboarding/welcome_screen.dart';
import 'edit_profile_screen.dart';

class MyProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final ProfileService? profileService;
  final AuthService? authService;

  const MyProfileScreen({
    super.key,
    required this.profile,
    this.profileService,
    this.authService,
  });

  @override
  State<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends State<MyProfileScreen> {
  late final ProfileService _profileService;
  late final AuthService _authService;
  late UserProfile _currentProfile;

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    _authService = widget.authService ?? AuthService();
    _currentProfile = widget.profile;
  }

  Future<void> _refreshProfile() async {
    final updated = await _profileService.getCurrentUserProfile();
    if (updated != null && mounted) {
      setState(() => _currentProfile = updated);
    }
  }

  Future<void> _openEditProfile() async {
    final result = await Navigator.of(context).push<UserProfile?>(
      MaterialPageRoute(
        builder: (_) => EditProfileScreen(
          profile: _currentProfile,
          profileService: _profileService,
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() => _currentProfile = result);
    } else {
      await _refreshProfile();
    }
  }

  Future<void> _confirmLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log Out'),
        content: const Text('Are you sure you want to end your current session?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Log Out', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      await _authService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const WelcomeScreen()),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = _currentProfile;
    final isStudent = p.isStudent;
    final completion = p.profileCompletionPercentage;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: _openEditProfile,
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
            tooltip: 'Log Out',
            onPressed: _confirmLogout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _refreshProfile,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Profile Header Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 44,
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
                    const SizedBox(height: 12),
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
                    const SizedBox(height: 8),
                    Text(
                      '${p.department} • ${p.college}',
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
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
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _openEditProfile,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Edit Profile & Skills'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Profile Completion Indicator Card (Phase 1 & 3)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.primary.withValues(alpha: 0.08),
                      AppColors.secondary.withValues(alpha: 0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Profile Strength',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '$completion%',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: completion / 100,
                        minHeight: 8,
                        backgroundColor: Colors.black12,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          completion >= 80 ? AppColors.secondary : AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      completion >= 90
                          ? 'Outstanding! Your professional profile is fully optimized for campus networking and mentor discovery.'
                          : 'Add your skills, projects, and LinkedIn URL to increase your visibility among alumni mentors.',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // About Section
              _buildCard(
                title: 'About Me',
                child: Text(
                  p.bio != null && p.bio!.trim().isNotEmpty
                      ? p.bio!
                      : 'No bio added yet. Tap "Edit Profile" to tell peers and mentors about yourself!',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    color: p.bio != null && p.bio!.trim().isNotEmpty
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Academic / Professional Details
              _buildCard(
                title: isStudent ? 'Academic Status' : 'Career Overview',
                child: Column(
                  children: [
                    if (isStudent) ...[
                      _buildRow('Academic Year', p.academicYear ?? 'Not set'),
                      _buildRow('Semester', p.semester != null ? 'Semester ${p.semester}' : 'Not set'),
                      _buildRow('Expected Graduation', p.graduationYear != null ? '${p.graduationYear}' : 'Not set'),
                      _buildRow('Email', p.officialEmail),
                      _buildRow(
                        'Status',
                        p.isCollegeVerified
                            ? 'Verified Pre-Enrolled Student'
                            : 'Self-Declared Student (Unverified)',
                      ),
                    ] else ...[
                      _buildRow('Current Company', p.currentCompany ?? 'Not set'),
                      _buildRow('Job Title', p.jobDesignation ?? 'Not set'),
                      _buildRow('Industry', p.industry ?? 'Not set'),
                      _buildRow('Work Experience', p.workExperienceYears != null ? '${p.workExperienceYears} Years' : 'Not set'),
                      _buildRow('Graduation Year', p.graduationYear != null ? 'Class of ${p.graduationYear}' : 'Not set'),
                      _buildRow('Mentorship Availability', p.isAvailableForMentorship ? 'Open for Mentorship' : 'Unavailable'),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Skills & Expertise
              _buildCard(
                title: 'Skills & Technical Expertise',
                child: (p.skills.isEmpty && p.technicalSkills.isEmpty)
                    ? const Text(
                        'No skills added yet. Add skills to get recommended connections and projects!',
                        style: TextStyle(fontSize: 13, color: AppColors.textMuted),
                      )
                    : Wrap(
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
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 14),

              // Career / Mentorship Topics
              if (isStudent && p.careerInterests.isNotEmpty)
                _buildCard(
                  title: 'Career Interests',
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: p.careerInterests.map((interest) {
                      return Chip(
                        label: Text(interest, style: const TextStyle(fontSize: 12)),
                        backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                        side: BorderSide(color: AppColors.secondary.withValues(alpha: 0.3)),
                      );
                    }).toList(),
                  ),
                ),

              if (!isStudent && p.mentorshipTopics.isNotEmpty)
                _buildCard(
                  title: 'Offered Mentorship Areas',
                  child: Column(
                    children: p.mentorshipTopics.map((topic) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle_outline, size: 16, color: AppColors.secondary),
                            const SizedBox(width: 8),
                            Expanded(child: Text(topic, style: const TextStyle(fontSize: 13))),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 14),

              // Professional Links
              _buildCard(
                title: 'Links & Social',
                child: Column(
                  children: [
                    _buildRow(
                      'LinkedIn Profile',
                      p.linkedinUrl != null && p.linkedinUrl!.isNotEmpty ? p.linkedinUrl! : 'Not linked',
                    ),
                    _buildRow(
                      'Portfolio / GitHub',
                      p.portfolioUrl != null && p.portfolioUrl!.isNotEmpty ? p.portfolioUrl! : 'Not linked',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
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

  Widget _buildRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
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
