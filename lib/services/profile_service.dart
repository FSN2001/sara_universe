import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/user_profile.dart';
import '../repositories/interfaces/i_profile_repository.dart';
import 'dummy_auth_repository.dart';

class ProfileService implements IProfileRepository {
  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;

  ProfileService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;
  DummyAuthRepository get dummy => _dummy;

  /// Fetches the authenticated user's own private profile.
  @override
  Future<UserProfile?> getCurrentUserProfile() async {
    if (DevModeConfig.isDummyAuthMode) {
      final account = await _dummy.getActiveAccount();
      return account?.toUserProfile();
    }

    final user = _client.auth.currentUser;
    if (user == null) return null;

    final data = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromJson(data);
  }

  /// Fetches a user's safe public profile (respecting privacy flags & blocks).
  @override
  Future<UserProfile?> getUserProfileById(String userId) async {
    if (DevModeConfig.isDummyAuthMode) {
      final account = await _dummy.getAccountById(userId);
      return account?.toUserProfile();
    }

    try {
      final res = await _client.rpc(
        'get_profile_public',
        params: {'p_user_id': userId},
      );
      if (res is List && res.isNotEmpty) {
        return UserProfile.fromJson(Map<String, dynamic>.from(res.first as Map));
      }
      if (res is Map) {
        return UserProfile.fromJson(Map<String, dynamic>.from(res));
      }
    } catch (_) {
      // Fallback for own profile or pre-migration environments
    }

    final data = await _client
        .from('profiles')
        .select()
        .eq('id', userId)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromJson(data);
  }

  /// Uploads an avatar image into Supabase Storage (`avatars/<uid>/...`)
  /// and saves its public URL onto the current user's profile.
  Future<String> uploadAvatarBytes(
    Uint8List bytes, {
    String extension = 'jpg',
    String contentType = 'image/jpeg',
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated.');

    final filePath =
        '${user.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$extension';

    await _client.storage.from('avatars').uploadBinary(
          filePath,
          bytes,
          fileOptions: FileOptions(contentType: contentType, upsert: true),
        );

    final publicUrl = _client.storage.from('avatars').getPublicUrl(filePath);
    await updateProfile(avatarUrl: publicUrl);
    return publicUrl;
  }

  /// Updates the current user's profile fields in Supabase (or local dummy repo in dev mode).
  @override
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
    bool? hideRegisterNo,
    bool? isEmailPublic,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      final account = await _dummy.getActiveAccount();
      if (account == null) throw Exception('User not authenticated');
      await _dummy.updateProfile(
        fullName: fullName,
        department: department,
        avatarUrl: avatarUrl,
        bio: bio,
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
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not authenticated');

    final updates = <String, dynamic>{};
    if (fullName != null && fullName.trim().isNotEmpty) {
      updates['full_name'] = fullName.trim();
    }
    if (department != null && department.trim().isNotEmpty) {
      updates['department'] = department.trim();
    }
    if (avatarUrl != null) updates['avatar_url'] = avatarUrl.trim();
    if (bio != null) updates['bio'] = bio.trim();
    if (college != null && college.trim().isNotEmpty) {
      updates['college'] = college.trim();
    }
    if (skills != null) updates['skills'] = skills;
    if (interests != null) updates['interests'] = interests;
    if (portfolioUrl != null) updates['portfolio_url'] = portfolioUrl.trim();
    if (linkedinUrl != null) updates['linkedin_url'] = linkedinUrl.trim();
    if (academicYear != null) updates['academic_year'] = academicYear.trim();
    if (semester != null) updates['semester'] = semester;
    if (graduationYear != null) updates['graduation_year'] = graduationYear;
    if (projects != null) updates['projects'] = projects;
    if (technicalSkills != null) updates['technical_skills'] = technicalSkills;
    if (careerInterests != null) updates['career_interests'] = careerInterests;
    if (currentCompany != null) updates['current_company'] = currentCompany.trim();
    if (jobDesignation != null) updates['job_designation'] = jobDesignation.trim();
    if (industry != null) updates['industry'] = industry.trim();
    if (workExperienceYears != null) {
      updates['work_experience_years'] = workExperienceYears;
    }
    if (professionalAchievements != null) {
      updates['professional_achievements'] = professionalAchievements;
    }
    if (isAvailableForMentorship != null) {
      updates['is_available_for_mentorship'] = isAvailableForMentorship;
    }
    if (mentorshipTopics != null) {
      updates['mentorship_topics'] = mentorshipTopics;
    }
    if (hideRegisterNo != null) updates['hide_register_no'] = hideRegisterNo;
    if (isEmailPublic != null) updates['is_email_public'] = isEmailPublic;

    if (updates.isEmpty) return;

    await _client.from('profiles').update(updates).eq('id', user.id);
  }
}
