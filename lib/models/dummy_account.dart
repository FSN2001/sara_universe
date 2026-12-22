import 'directory_entry.dart';
import 'user_profile.dart';

/// In-memory and locally persisted temporary development account.
class DummyAccount {
  final String id;
  final String registerNo;
  final String role; // 'student' or 'alumni'
  final String fullName;
  final String email;
  final String department;
  final String passwordHash;
  final String salt;
  final String? avatarUrl;
  final String? bio;
  final DateTime createdAt;

  // Professional Networking fields
  final String college;
  final List<String> skills;
  final List<String> interests;
  final String? portfolioUrl;
  final String? linkedinUrl;

  // Student-specific fields
  final String? academicYear;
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
  final bool isActive;

  const DummyAccount({
    required this.id,
    required this.registerNo,
    required this.role,
    required this.fullName,
    required this.email,
    required this.department,
    required this.passwordHash,
    required this.salt,
    this.avatarUrl,
    this.bio,
    required this.createdAt,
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
    this.isActive = true,
  });

  bool get isStudent => role.toLowerCase() == 'student';
  bool get isAlumni => role.toLowerCase() == 'alumni';
  bool get isAdmin => role.toLowerCase() == 'admin';

  UserProfile toUserProfile() {
    return UserProfile(
      id: id,
      registerNo: registerNo,
      role: role.toLowerCase(),
      fullName: fullName,
      department: department,
      officialEmail: email,
      avatarUrl: avatarUrl,
      bio: bio,
      isActive: isActive,
      createdAt: createdAt,
      college: college,
      skills: skills,
      interests: interests,
      portfolioUrl: portfolioUrl,
      linkedinUrl: linkedinUrl,
      academicYear: academicYear,
      semester: semester,
      graduationYear: graduationYear,
      projects: projects,
      technicalSkills: technicalSkills,
      careerInterests: careerInterests,
      currentCompany: currentCompany,
      jobDesignation: jobDesignation,
      industry: industry,
      workExperienceYears: workExperienceYears,
      professionalAchievements: professionalAchievements,
      isAvailableForMentorship: isAvailableForMentorship,
      mentorshipTopics: mentorshipTopics,
    );
  }

  DirectoryEntry toDirectoryEntry() {
    return DirectoryEntry(
      id: id,
      role: role.toLowerCase(),
      fullName: fullName,
      department: department,
      avatarUrl: avatarUrl,
      bio: bio,
    );
  }

  factory DummyAccount.fromJson(Map<String, dynamic> json) {
    List<String> parseStringList(dynamic value) {
      if (value is List) {
        return value.map((e) => e.toString()).toList();
      }
      return const [];
    }

    return DummyAccount(
      id: json['id'] as String,
      registerNo: json['register_no'] as String? ?? '',
      role: json['role'] as String? ?? 'student',
      fullName: json['full_name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      department: json['department'] as String? ?? 'Engineering',
      passwordHash: json['password_hash'] as String? ?? '',
      salt: json['salt'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      bio: json['bio'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : DateTime.now(),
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
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'register_no': registerNo,
      'role': role,
      'full_name': fullName,
      'email': email,
      'department': department,
      'password_hash': passwordHash,
      'salt': salt,
      'avatar_url': avatarUrl,
      'bio': bio,
      'created_at': createdAt.toIso8601String(),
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
      'is_active': isActive,
    };
  }

  DummyAccount copyWith({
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
  }) {
    return DummyAccount(
      id: id,
      registerNo: registerNo,
      role: role,
      fullName: fullName ?? this.fullName,
      email: email,
      department: department ?? this.department,
      passwordHash: passwordHash,
      salt: salt,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      createdAt: createdAt,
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
      isActive: isActive ?? this.isActive,
    );
  }
}
