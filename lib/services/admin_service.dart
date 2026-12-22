import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/dummy_account.dart';
import '../models/pending_request.dart';
import '../models/user_report.dart';
import '../repositories/interfaces/i_admin_repository.dart';
import 'career_service.dart';
import 'dummy_auth_repository.dart';
import 'project_service.dart';

class AdminService implements IAdminRepository {
  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  static const String _userReportsKey = 'sara_dummy_user_reports_v1';
  static const String _pendingRequestsKey = 'sara_dummy_pending_requests_v1';
  SharedPreferences? _prefs;

  AdminService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  Future<void> _initLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
  }

  /// Retrieves platform statistics for admin dashboard.
  @override
  Future<Map<String, dynamic>> getPlatformStatistics() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final accounts = await _dummy.getAllAccounts();
      final studentsCount = accounts.where((a) => a.isStudent).length;
      final alumniCount = accounts.where((a) => a.isAlumni).length;
      final projects = await ProjectService().getProjects();
      final jobs = await CareerService().getJobOpportunities();
      final reports = await getReportedUsers();

      return {
        'total_students': studentsCount,
        'total_alumni': alumniCount,
        'total_users': accounts.length,
        'total_projects': projects.length,
        'total_jobs': jobs.length,
        'pending_reports': reports.where((r) => r.status == 'pending').length,
        'pending_verifications': 1,
      };
    }

    final res = await _client.rpc('admin_get_stats');
    if (res is Map) {
      return Map<String, dynamic>.from(res);
    }
    return {
      'total_students': 0,
      'total_alumni': 0,
      'total_users': 0,
      'total_projects': 0,
      'total_jobs': 0,
      'pending_reports': 0,
      'pending_verifications': 0,
    };
  }

  /// Retrieves all users with filtering by role and search query.
  @override
  Future<List<DummyAccount>> getAllUsers({String? role, String? query}) async {
    if (DevModeConfig.isDummyAuthMode) {
      final all = await _dummy.getAllAccounts();
      var filtered = all;
      if (role != null && role.isNotEmpty && role != 'all') {
        filtered = filtered.where((u) => u.role.toLowerCase() == role.toLowerCase()).toList();
      }
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        filtered = filtered.where((u) {
          return u.fullName.toLowerCase().contains(q) ||
              u.registerNo.toLowerCase().contains(q) ||
              u.email.toLowerCase().contains(q) ||
              u.department.toLowerCase().contains(q);
        }).toList();
      }
      return filtered;
    }

    var q = _client.from('profiles').select();
    if (role != null && role.isNotEmpty && role != 'all') {
      q = q.eq('role', role.toLowerCase());
    }
    final res = await q.order('created_at', ascending: false);
    final list = (res as List).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return DummyAccount(
        id: m['id'] as String,
        role: m['role'] as String? ?? 'student',
        registerNo: m['register_no'] as String? ?? '',
        fullName: m['full_name'] as String? ?? '',
        email: m['official_email'] as String? ?? '',
        passwordHash: '',
        salt: '',
        department: m['department'] as String? ?? '',
        isActive: m['is_active'] as bool? ?? true,
        createdAt: m['created_at'] != null
            ? DateTime.parse(m['created_at'] as String)
            : DateTime.now(),
      );
    }).toList();

    if (query != null && query.trim().isNotEmpty) {
      final s = query.trim().toLowerCase();
      return list.where((u) {
        return u.fullName.toLowerCase().contains(s) ||
            u.registerNo.toLowerCase().contains(s) ||
            u.email.toLowerCase().contains(s) ||
            u.department.toLowerCase().contains(s);
      }).toList();
    }
    return list;
  }

  /// Toggles active status of an account.
  @override
  Future<void> toggleUserStatus(String userId, bool isActive) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _dummy.toggleUserStatus(userId, isActive);
      return;
    }
    final res = await _client.rpc(
      'admin_toggle_user_active',
      params: {
        'p_user_id': userId,
        'p_is_active': isActive,
      },
    );
    if (res is Map && res['success'] == false) {
      throw Exception(res['error']?.toString() ?? 'Failed to update user status.');
    }
  }

  /// Retrieves user reports for moderation.
  @override
  Future<List<UserReport>> getReportedUsers() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final json = _prefs!.getString(_userReportsKey);
      final List<UserReport> reports = [];
      if (json != null && json.isNotEmpty) {
        try {
          final list = jsonDecode(json) as List;
          reports.addAll(list.map((e) => UserReport.fromJson(e as Map<String, dynamic>)));
        } catch (_) {}
      }

      if (reports.isEmpty) {
        // Seed realistic sample report for demonstration
        reports.add(
          UserReport(
            id: 'report-demo-001',
            reporterId: 'dummy-student-001',
            reporterName: 'Arun Kumar',
            reportedUserId: 'dummy-student-002',
            reportedUserName: 'Sneha Rao',
            reportedUserRole: 'student',
            reason: 'Spamming repetitive test messages in group collaboration forum.',
            status: 'pending',
            createdAt: DateTime.now().subtract(const Duration(hours: 6)),
          ),
        );
        await _prefs!.setString(_userReportsKey, jsonEncode(reports.map((r) => r.toJson()).toList()));
      }

      return reports;
    }

    final res = await _client.rpc('admin_get_reports');
    if (res is List) {
      return res
          .map((e) => UserReport.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Resolves or dismisses a report.
  @override
  Future<void> resolveReport(String reportId, String action) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final reports = await getReportedUsers();
      final idx = reports.indexWhere((r) => r.id == reportId);
      if (idx != -1) {
        reports[idx] = reports[idx].copyWith(status: action);
        await _prefs!.setString(_userReportsKey, jsonEncode(reports.map((r) => r.toJson()).toList()));
      }
      return;
    }
    await _client.from('user_reports').update({'status': action}).eq('id', reportId);
  }

  /// Fetches pending signup review requests.
  @override
  Future<List<PendingRequest>> getPendingRequests() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final json = _prefs!.getString(_pendingRequestsKey);
      if (json != null && json.isNotEmpty) {
        try {
          final list = jsonDecode(json) as List;
          return list.map((e) => PendingRequest.fromJson(e as Map<String, dynamic>)).toList();
        } catch (_) {}
      }

      final seeded = [
        PendingRequest(
          id: 'pending-req-001',
          role: 'student',
          registerNo: 'STU99881',
          submittedName: 'Deepak Chandran',
          status: 'pending',
          createdAt: DateTime.now().subtract(const Duration(hours: 18)),
        ),
      ];
      await _prefs!.setString(_pendingRequestsKey, jsonEncode(seeded.map((e) => e.toJson()).toList()));
      return seeded;
    }

    final data = await _client
        .from('pending_signup_requests')
        .select()
        .eq('status', 'pending')
        .order('created_at', ascending: false);

    return (data as List)
        .map((item) => PendingRequest.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  /// Approves a pending signup request.
  @override
  Future<Map<String, dynamic>> approvePendingSignup({
    required String requestId,
    String? adminNotes,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final requests = await getPendingRequests();
      requests.removeWhere((r) => r.id == requestId);
      await _prefs!.setString(_pendingRequestsKey, jsonEncode(requests.map((r) => r.toJson()).toList()));
      return {
        'success': true,
        'message': 'Signup request approved and official record verified.',
      };
    }

    final res = await _client.rpc(
      'approve_pending_signup',
      params: {
        'p_request_id': requestId,
        'p_admin_notes': adminNotes,
      },
    );

    return res as Map<String, dynamic>;
  }

  /// Removes a project during content moderation.
  @override
  Future<void> removeModeratedProject(String projectId) async {
    await ProjectService().deleteProject(projectId);
  }

  /// Removes a job listing during content moderation.
  @override
  Future<void> removeModeratedJob(String jobId) async {
    await CareerService().deleteJob(jobId);
  }
}
