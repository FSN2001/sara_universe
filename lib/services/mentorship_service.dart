import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/mentorship_request.dart';
import '../models/user_profile.dart';
import '../repositories/interfaces/i_mentorship_repository.dart';
import 'dummy_auth_repository.dart';

class MentorshipService implements IMentorshipRepository {
  static const String _storageKey = 'sara_dummy_mentorship_requests_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<MentorshipRequest> _dummyRequests = [];
  bool _isInitialized = false;

  MentorshipService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  Future<void> _initLocal() async {
    if (_isInitialized) return;
    _prefs ??= await SharedPreferences.getInstance();

    final rawJson = _prefs!.getString(_storageKey);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final list = jsonDecode(rawJson) as List;
        _dummyRequests.clear();
        for (final item in list) {
          _dummyRequests.add(MentorshipRequest.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyRequests.clear();
      }
    }

    if (_dummyRequests.isEmpty) {
      _seedDefaultRequests();
    }

    _isInitialized = true;
  }

  void _seedDefaultRequests() {
    _dummyRequests.addAll([
      MentorshipRequest(
        id: 'mentor-req-001',
        studentId: 'dummy-student-001',
        studentName: 'Arun Kumar',
        studentDepartment: 'Computer Science and Engineering',
        alumniId: 'dummy-alumni-001',
        alumniName: 'Priya Sharma (Microsoft)',
        topic: 'Cloud Architecture & Systems Design',
        note:
            'Hello Priya ma\'am, I am preparing for cloud infrastructure roles and would greatly appreciate guidance on designing distributed systems.',
        status: 'accepted',
        createdAt: DateTime.now().subtract(const Duration(days: 4)),
      ),
      MentorshipRequest(
        id: 'mentor-req-002',
        studentId: 'dummy-student-001',
        studentName: 'Arun Kumar',
        studentDepartment: 'Computer Science and Engineering',
        alumniId: 'dummy-alumni-002',
        alumniName: 'Rajesh Nambiar (Google)',
        topic: 'AI/ML Engineering & Interview Preparation',
        note:
            'Hi Rajesh sir, I am eager to learn how foundation models are deployed at scale and how to structure ML coding interviews.',
        status: 'pending',
        createdAt: DateTime.now().subtract(const Duration(days: 1)),
      ),
    ]);

    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final list = _dummyRequests.map((r) => r.toJson()).toList();
    await _prefs!.setString(_storageKey, jsonEncode(list));
  }

  /// Retrieves available alumni mentors.
  @override
  Future<List<UserProfile>> getAvailableMentors() async {
    if (DevModeConfig.isDummyAuthMode) {
      final list = await _dummy.searchAccounts(role: 'alumni');
      return list
          .where((a) => a.isAvailableForMentorship)
          .map((a) => a.toUserProfile())
          .toList();
    }

    final res = await _client.rpc(
      'search_public_profiles',
      params: {
        'p_role': 'alumni',
        'p_only_mentors': true,
        'p_limit': 50,
        'p_offset': 0,
      },
    );
    if (res is List) {
      return res
          .map((e) => UserProfile.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Submits a mentorship request from student to alumni.
  @override
  Future<MentorshipRequest> requestMentorship({
    required String alumniId,
    required String topic,
    required String note,
  }) async {
    if (topic.trim().isEmpty) throw Exception('Please select or specify a mentorship topic.');

    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not logged in.');

      final mentor = await _dummy.getAccountById(alumniId);
      if (mentor == null) throw Exception('Alumni mentor profile not found.');

      // Check if duplicate pending exists
      final existing = _dummyRequests.where(
        (r) => r.studentId == current.id && r.alumniId == alumniId && r.isPending,
      );
      if (existing.isNotEmpty) {
        throw Exception('You already have a pending mentorship request with this mentor.');
      }

      final req = MentorshipRequest(
        id: 'mentor-req-${DateTime.now().millisecondsSinceEpoch}',
        studentId: current.id,
        studentName: current.fullName,
        studentDepartment: current.department,
        alumniId: alumniId,
        alumniName: '${mentor.fullName} (${mentor.currentCompany ?? "Alumni"})',
        topic: topic.trim(),
        note: note.trim(),
        status: 'pending',
        createdAt: DateTime.now(),
      );

      _dummyRequests.insert(0, req);
      await _saveLocal();
      return req;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final res = await _client.from('mentorship_requests').insert({
      'student_id': user.id,
      'alumni_id': alumniId,
      'topic': topic.trim(),
      'note': note.trim(),
      'status': 'pending',
    }).select().single();

    return MentorshipRequest.fromJson(res);
  }

  /// Retrieves mentorship requests for current user (student view or alumni view).
  @override
  Future<List<MentorshipRequest>> getMyMentorshipRequests() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return [];

      return _dummyRequests.where((r) {
        return r.studentId == current.id || r.alumniId == current.id;
      }).toList();
    }

    final user = _client.auth.currentUser;
    if (user == null) return [];

    final res = await _client.rpc('get_my_mentorship_requests');
    if (res is List) {
      return res
          .map((e) => MentorshipRequest.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Updates mentorship request status (accept, reject, complete).
  @override
  Future<void> updateRequestStatus(String requestId, String newStatus) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyRequests.indexWhere((r) => r.id == requestId);
      if (idx != -1) {
        final r = _dummyRequests[idx];
        _dummyRequests[idx] = MentorshipRequest(
          id: r.id,
          studentId: r.studentId,
          studentName: r.studentName,
          studentDepartment: r.studentDepartment,
          alumniId: r.alumniId,
          alumniName: r.alumniName,
          topic: r.topic,
          note: r.note,
          status: newStatus,
          createdAt: r.createdAt,
        );
        await _saveLocal();
      }
      return;
    }

    await _client.from('mentorship_requests').update({
      'status': newStatus,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', requestId);
  }
}
