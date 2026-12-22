import '../../models/user_profile.dart';

abstract class IProfileRepository {
  Future<UserProfile?> getCurrentUserProfile();
  Future<UserProfile?> getUserProfileById(String userId);
  Future<void> updateProfile({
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
  });
}
