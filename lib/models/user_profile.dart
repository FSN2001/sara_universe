class UserProfile {
  final String id;
  final String registerNo;
  final String role; // 'student' or 'alumni'
  final String fullName;
  final String department;
  final String officialEmail;
  final String? officialMobile;
  final String? avatarUrl;
  final String? bio;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  // Professional Networking & Common Fields
  final String college;
  final List<String> skills;
  final List<String> interests;
  final String? portfolioUrl;
  final String? linkedinUrl;

  // Student-specific fields
  final String? academicYear; // e.g. "3rd Year"
  final int? semester;
  final int? graduationYear;
  final List<String> projects;
  final List<String> technicalSkills;
  final List<String> careerInterests;

  // Alumni-specific fields
  final String? currentCompany;
  final String? jobDesignation;
  final String? industry;
  final int? workExperienceYears;
  final List<String> professionalAchievements;
  final bool isAvailableForMentorship;
  final List<String> mentorshipTopics;

  // Verification & privacy flags
  final String verificationStatus; // 'verified' or 'self_declared'
  final bool hideRegisterNo;
  final bool isEmailPublic;

  const UserProfile({
    required this.id,
    required this.registerNo,
    required this.role,
    required this.fullName,
    required this.department,
    required this.officialEmail,
    this.officialMobile,
    this.avatarUrl,
    this.bio,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.college = 'Sara College of Engineering & Technology',
    this.skills = const [],
    this.interests = const [],
    this.portfolioUrl,
    this.linkedinUrl,
    this.academicYear,
    this.semester,
    this.graduationYear,
    this.projects = const [],
    this.technicalSkills = const [],
    this.careerInterests = const [],
    this.currentCompany,
    this.jobDesignation,
    this.industry,
    this.workExperienceYears,
    this.professionalAchievements = const [],
    this.isAvailableForMentorship = true,
    this.mentorshipTopics = const [],
    this.verificationStatus = 'self_declared',
    this.hideRegisterNo = true,
    this.isEmailPublic = false,
  });

  bool get isStudent => role.toLowerCase() == 'student';
  bool get isAlumni => role.toLowerCase() == 'alumni';
  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isCollegeVerified => verificationStatus == 'verified';
  bool get isSelfDeclared => verificationStatus != 'verified';

  /// Calculates profile completion percentage (0 - 100).
  int get profileCompletionPercentage {
    int score = 25; // baseline identity created
    if (bio != null && bio!.trim().isNotEmpty) score += 15;
    if (avatarUrl != null && avatarUrl!.trim().isNotEmpty) score += 10;
    if (skills.isNotEmpty) score += 15;
    if (interests.isNotEmpty) score += 10;
    if (linkedinUrl != null && linkedinUrl!.trim().isNotEmpty) score += 10;
    if (isStudent) {
      if (graduationYear != null) score += 5;
      if (careerInterests.isNotEmpty) score += 10;
    } else {
      if (currentCompany != null && currentCompany!.trim().isNotEmpty) score += 10;
      if (jobDesignation != null && jobDesignation!.trim().isNotEmpty) score += 5;
    }
    return score.clamp(0, 100);
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic value) {
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return UserProfile(
      id: json['id'] as String,
      registerNo: json['register_no'] as String? ?? '',
      role: json['role'] as String? ?? 'student',
      fullName: json['full_name'] as String? ?? '',
      department: json['department'] as String? ?? '',
      officialEmail: json['official_email'] as String? ?? '',
      officialMobile: json['official_mobile'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null ? DateTime.tryParse(json['created_at'] as String) : null,
      updatedAt: json['updated_at'] != null ? DateTime.tryParse(json['updated_at'] as String) : null,
      college: json['college'] as String? ?? 'Sara College of Engineering & Technology',
      skills: parseStringList(json['skills']),
      interests: parseStringList(json['interests']),
      portfolioUrl: json['portfolio_url'] as String?,
      linkedinUrl: json['linkedin_url'] as String?,
      academicYear: json['academic_year'] as String?,
      semester: json['semester'] as int?,
      graduationYear: json['graduation_year'] as int?,
      projects: parseStringList(json['projects']),
      technicalSkills: parseStringList(json['technical_skills']),
      careerInterests: parseStringList(json['career_interests']),
      currentCompany: json['current_company'] as String?,
      jobDesignation: json['job_designation'] as String?,
      industry: json['industry'] as String?,
      workExperienceYears: json['work_experience_years'] as int?,
      professionalAchievements: parseStringList(json['professional_achievements']),
      isAvailableForMentorship: json['is_available_for_mentorship'] as bool? ?? true,
      mentorshipTopics: parseStringList(json['mentorship_topics']),
      verificationStatus: json['verification_status'] as String? ?? 'self_declared',
      hideRegisterNo: json['hide_register_no'] as bool? ?? true,
      isEmailPublic: json['is_email_public'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'register_no': registerNo,
      'role': role,
      'full_name': fullName,
      'department': department,
      'official_email': officialEmail,
      'official_mobile': officialMobile,
      'avatar_url': avatarUrl,
      'bio': bio,
      'is_active': isActive,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'college': college,
      'skills': skills,
      'interests': interests,
      'portfolio_url': portfolioUrl,
      'linkedin_url': linkedinUrl,
      'academic_year': academicYear,
      'semester': semester,
      'graduation_year': graduationYear,
      'projects': projects,
      'technical_skills': technicalSkills,
      'career_interests': careerInterests,
      'current_company': currentCompany,
      'job_designation': jobDesignation,
      'industry': industry,
      'work_experience_years': workExperienceYears,
      'professional_achievements': professionalAchievements,
      'is_available_for_mentorship': isAvailableForMentorship,
      'mentorship_topics': mentorshipTopics,
      'verification_status': verificationStatus,
      'hide_register_no': hideRegisterNo,
      'is_email_public': isEmailPublic,
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? department,
    String? avatarUrl,
    String? bio,
    String? college,
    List<String>? skills,
    List<String>? interests,
    String? portfolioUrl,
    String? linkedinUrl,
    String? academicYear,
    int? semester,
    int? graduationYear,
    List<String>? projects,
    List<String>? technicalSkills,
    List<String>? careerInterests,
    String? currentCompany,
    String? jobDesignation,
    String? industry,
    int? workExperienceYears,
    List<String>? professionalAchievements,
    bool? isAvailableForMentorship,
    List<String>? mentorshipTopics,
    bool? isActive,
    String? verificationStatus,
    bool? hideRegisterNo,
    bool? isEmailPublic,
  }) {
    return UserProfile(
      id: id,
      registerNo: registerNo,
      role: role,
      fullName: fullName ?? this.fullName,
      department: department ?? this.department,
      officialEmail: officialEmail,
      officialMobile: officialMobile,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
      college: college ?? this.college,
      skills: skills ?? this.skills,
      interests: interests ?? this.interests,
      portfolioUrl: portfolioUrl ?? this.portfolioUrl,
      linkedinUrl: linkedinUrl ?? this.linkedinUrl,
      academicYear: academicYear ?? this.academicYear,
      semester: semester ?? this.semester,
      graduationYear: graduationYear ?? this.graduationYear,
      projects: projects ?? this.projects,
      technicalSkills: technicalSkills ?? this.technicalSkills,
      careerInterests: careerInterests ?? this.careerInterests,
      currentCompany: currentCompany ?? this.currentCompany,
      jobDesignation: jobDesignation ?? this.jobDesignation,
      industry: industry ?? this.industry,
      workExperienceYears: workExperienceYears ?? this.workExperienceYears,
      professionalAchievements: professionalAchievements ?? this.professionalAchievements,
      isAvailableForMentorship: isAvailableForMentorship ?? this.isAvailableForMentorship,
      mentorshipTopics: mentorshipTopics ?? this.mentorshipTopics,
      verificationStatus: verificationStatus ?? this.verificationStatus,
      hideRegisterNo: hideRegisterNo ?? this.hideRegisterNo,
      isEmailPublic: isEmailPublic ?? this.isEmailPublic,
    );
  }
}
