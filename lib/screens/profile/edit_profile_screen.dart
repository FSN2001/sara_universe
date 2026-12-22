import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/profile_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';

class EditProfileScreen extends StatefulWidget {
  final UserProfile profile;
  final ProfileService? profileService;

  const EditProfileScreen({
    super.key,
    required this.profile,
    this.profileService,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final ProfileService _profileService;

  late final TextEditingController _nameController;
  late final TextEditingController _departmentController;
  late final TextEditingController _bioController;
  late final TextEditingController _skillsController;
  late final TextEditingController _interestsController;
  late final TextEditingController _linkedinController;
  late final TextEditingController _portfolioController;

  // Student specific
  late final TextEditingController _academicYearController;
  late final TextEditingController _semesterController;
  late final TextEditingController _gradYearController;
  late final TextEditingController _projectsController;
  late final TextEditingController _careerInterestsController;

  // Alumni specific
  late final TextEditingController _companyController;
  late final TextEditingController _designationController;
  late final TextEditingController _industryController;
  late final TextEditingController _experienceController;
  late final TextEditingController _achievementsController;
  late final TextEditingController _mentorshipTopicsController;
  late bool _isAvailableForMentorship;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _profileService = widget.profileService ?? ProfileService();
    final p = widget.profile;

    _nameController = TextEditingController(text: p.fullName);
    _departmentController = TextEditingController(text: p.department);
    _bioController = TextEditingController(text: p.bio ?? '');
    _skillsController = TextEditingController(text: p.skills.join(', '));
    _interestsController = TextEditingController(text: p.interests.join(', '));
    _linkedinController = TextEditingController(text: p.linkedinUrl ?? '');
    _portfolioController = TextEditingController(text: p.portfolioUrl ?? '');

    _academicYearController = TextEditingController(text: p.academicYear ?? '');
    _semesterController = TextEditingController(text: p.semester?.toString() ?? '');
    _gradYearController = TextEditingController(text: p.graduationYear?.toString() ?? '');
    _projectsController = TextEditingController(text: p.projects.join(', '));
    _careerInterestsController = TextEditingController(text: p.careerInterests.join(', '));

    _companyController = TextEditingController(text: p.currentCompany ?? '');
    _designationController = TextEditingController(text: p.jobDesignation ?? '');
    _industryController = TextEditingController(text: p.industry ?? '');
    _experienceController = TextEditingController(text: p.workExperienceYears?.toString() ?? '');
    _achievementsController = TextEditingController(text: p.professionalAchievements.join(', '));
    _mentorshipTopicsController = TextEditingController(text: p.mentorshipTopics.join(', '));
    _isAvailableForMentorship = p.isAvailableForMentorship;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _departmentController.dispose();
    _bioController.dispose();
    _skillsController.dispose();
    _interestsController.dispose();
    _linkedinController.dispose();
    _portfolioController.dispose();

    _academicYearController.dispose();
    _semesterController.dispose();
    _gradYearController.dispose();
    _projectsController.dispose();
    _careerInterestsController.dispose();

    _companyController.dispose();
    _designationController.dispose();
    _industryController.dispose();
    _experienceController.dispose();
    _achievementsController.dispose();
    _mentorshipTopicsController.dispose();
    super.dispose();
  }

  List<String> _parseCsv(String input) {
    if (input.trim().isEmpty) return [];
    return input
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      final isStudent = widget.profile.isStudent;

      await _profileService.updateProfile(
        fullName: _nameController.text.trim(),
        department: _departmentController.text.trim(),
        bio: _bioController.text.trim(),
        skills: _parseCsv(_skillsController.text),
        interests: _parseCsv(_interestsController.text),
        linkedinUrl: _linkedinController.text.trim(),
        portfolioUrl: _portfolioController.text.trim(),
        academicYear: isStudent ? _academicYearController.text.trim() : null,
        semester: isStudent ? int.tryParse(_semesterController.text.trim()) : null,
        graduationYear: int.tryParse(_gradYearController.text.trim()),
        projects: isStudent ? _parseCsv(_projectsController.text) : null,
        careerInterests: isStudent ? _parseCsv(_careerInterestsController.text) : null,
        currentCompany: !isStudent ? _companyController.text.trim() : null,
        jobDesignation: !isStudent ? _designationController.text.trim() : null,
        industry: !isStudent ? _industryController.text.trim() : null,
        workExperienceYears: !isStudent ? int.tryParse(_experienceController.text.trim()) : null,
        professionalAchievements: !isStudent ? _parseCsv(_achievementsController.text) : null,
        isAvailableForMentorship: !isStudent ? _isAvailableForMentorship : null,
        mentorshipTopics: !isStudent ? _parseCsv(_mentorshipTopicsController.text) : null,
      );

      final updatedProfile = await _profileService.getCurrentUserProfile();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated successfully!')),
      );
      Navigator.of(context).pop(updatedProfile);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.profile.isStudent;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Edit Profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Basic Information',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _nameController,
                  label: 'Full Name',
                  hint: 'Your official name',
                  validator: (v) => v == null || v.trim().length < 2 ? 'Please enter a valid name' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _departmentController,
                  label: 'Department',
                  hint: 'e.g. Computer Science and Engineering',
                  validator: (v) => v == null || v.trim().isEmpty ? 'Department is required' : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _bioController,
                  label: 'About / Bio',
                  hint: 'Brief summary of your background, passions & goals',
                  maxLines: 3,
                ),
                const SizedBox(height: 24),

                Text(
                  isStudent ? 'Academic Details' : 'Professional Experience',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),

                if (isStudent) ...[
                  CustomTextField(
                    controller: _academicYearController,
                    label: 'Academic Year',
                    hint: 'e.g. 3rd Year',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _semesterController,
                          label: 'Semester',
                          hint: 'e.g. 6',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: CustomTextField(
                          controller: _gradYearController,
                          label: 'Graduation Year',
                          hint: 'e.g. 2027',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _careerInterestsController,
                    label: 'Career Interests (comma separated)',
                    hint: 'e.g. Cloud Architecture, Cybersecurity, AI',
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _projectsController,
                    label: 'Highlighted Projects (comma separated)',
                    hint: 'e.g. Sara Universe App, Smart IoT Grid',
                  ),
                ] else ...[
                  CustomTextField(
                    controller: _companyController,
                    label: 'Current Company',
                    hint: 'e.g. Google, Microsoft, Startup',
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _designationController,
                    label: 'Job Designation / Title',
                    hint: 'e.g. Staff Software Engineer, Founder',
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: _industryController,
                          label: 'Industry',
                          hint: 'e.g. Cloud / AI',
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: CustomTextField(
                          controller: _experienceController,
                          label: 'Experience (Years)',
                          hint: 'e.g. 5',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _gradYearController,
                    label: 'Graduation Year',
                    hint: 'e.g. 2021',
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 16),
                  CustomTextField(
                    controller: _achievementsController,
                    label: 'Key Achievements (comma separated)',
                    hint: 'e.g. 2 Patents, Tech Speaker, Published Author',
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Available for Student Mentorship'),
                    subtitle: const Text('Allow verified students to reach out for career guidance'),
                    value: _isAvailableForMentorship,
                    activeTrackColor: AppColors.secondary,
                    onChanged: (val) => setState(() => _isAvailableForMentorship = val),
                  ),
                  if (_isAvailableForMentorship) ...[
                    const SizedBox(height: 8),
                    CustomTextField(
                      controller: _mentorshipTopicsController,
                      label: 'Mentorship Topics (comma separated)',
                      hint: 'e.g. Resume Review, Mock Interviews, System Design',
                    ),
                  ],
                ],

                const SizedBox(height: 24),
                const Text(
                  'Skills & Professional Links',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _skillsController,
                  label: 'Skills (comma separated)',
                  hint: 'e.g. Flutter, Python, AWS, Docker',
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _interestsController,
                  label: 'Interests (comma separated)',
                  hint: 'e.g. Open Source, Hackathons, Cloud Native',
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _linkedinController,
                  label: 'LinkedIn Profile URL',
                  hint: 'https://linkedin.com/in/username',
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _portfolioController,
                  label: 'Portfolio / GitHub URL',
                  hint: 'https://github.com/username',
                  keyboardType: TextInputType.url,
                ),
                const SizedBox(height: 32),

                PrimaryButton(
                  label: 'Save Changes',
                  isLoading: _isLoading,
                  icon: Icons.check_circle_outline,
                  onPressed: _handleSave,
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
