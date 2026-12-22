import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/directory_entry.dart';
import '../models/user_profile.dart';
import '../repositories/interfaces/i_search_repository.dart';
import 'dummy_auth_repository.dart';

class DirectoryService implements ISearchRepository {
  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;

  DirectoryService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  /// Invokes the public directory projection stored procedure `get_public_directory`.
  /// Zero raw contact details or private register numbers are disclosed.
  Future<List<DirectoryEntry>> getPublicDirectory({
    String? department,
    String? role,
    int limit = 20,
    int offset = 0,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      return await _dummy.getDummyDirectory(roleFilter: role);
    }

    final res = await _client.rpc(
      'get_public_directory',
      params: {
        'p_department': department,
        'p_role': role,
        'p_limit': limit,
        'p_offset': offset,
      },
    );

    if (res is List) {
      return res
          .map((item) => DirectoryEntry.fromJson(Map<String, dynamic>.from(item as Map)))
          .toList();
    }
    return [];
  }

  /// Searches cloud profiles with multi-attribute filtering.
  /// Automatically excludes the current logged-in user and blocked users.
  @override
  Future<List<UserProfile>> searchProfiles({
    String? query,
    String? role,
    String? department,
    int? graduationYear,
    String? company,
    String? jobTitle,
    String? skill,
    bool onlyMentors = false,
    int limit = 50,
    int offset = 0,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      final current = await _dummy.getActiveAccount();
      final accounts = await _dummy.searchAccounts(
        query: query,
        role: role,
        department: department,
        graduationYear: graduationYear,
        company: company,
        designation: jobTitle,
        skill: skill,
      );
      return accounts
          .where((a) => a.id != current?.id)
          .where((a) => !onlyMentors || a.isAvailableForMentorship)
          .map((a) => a.toUserProfile())
          .toList();
    }

    final currentUser = _client.auth.currentUser;

    try {
      final res = await _client.rpc(
        'search_public_profiles',
        params: {
          'p_query': (query != null && query.trim().isNotEmpty) ? query.trim() : null,
          'p_role': (role != null && role.isNotEmpty && role != 'all') ? role.toLowerCase() : null,
          'p_department': (department != null &&
                  department.isNotEmpty &&
                  department != 'All Departments')
              ? department
              : null,
          'p_graduation_year': graduationYear,
          'p_company': (company != null && company.trim().isNotEmpty) ? company.trim() : null,
          'p_job_title': (jobTitle != null && jobTitle.trim().isNotEmpty) ? jobTitle.trim() : null,
          'p_skill': (skill != null && skill.trim().isNotEmpty) ? skill.trim() : null,
          'p_only_mentors': onlyMentors,
          'p_limit': limit,
          'p_offset': offset,
        },
      );

      if (res is List) {
        return res
            .map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((p) => p.id != currentUser?.id)
            .toList();
      }
      return [];
    } catch (_) {
      // Safe fallback to direct directory projection if RPC isn't yet deployed
      final entries = await getPublicDirectory(
        department: (department != null && department != 'All Departments') ? department : null,
        role: (role != null && role != 'all') ? role : null,
        limit: limit,
        offset: offset,
      );
      final q = query?.trim().toLowerCase() ?? '';
      return entries
          .where((e) => e.id != currentUser?.id)
          .where((e) =>
              q.isEmpty ||
              e.fullName.toLowerCase().contains(q) ||
              e.department.toLowerCase().contains(q) ||
              (e.bio?.toLowerCase().contains(q) ?? false))
          .map(
            (e) => UserProfile(
              id: e.id,
              registerNo: '',
              role: e.role,
              fullName: e.fullName,
              department: e.department,
              officialEmail: '',
              avatarUrl: e.avatarUrl,
              bio: e.bio,
              createdAt: e.createdAt,
            ),
          )
          .toList();
    }
  }

  /// Convenience helper to discover suggested alumni mentors.
  Future<List<UserProfile>> getSuggestedAlumni({int limit = 5}) async {
    return await searchProfiles(
      role: 'alumni',
      onlyMentors: true,
      limit: limit,
    );
  }
}
