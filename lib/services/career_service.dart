import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/job_opportunity.dart';
import '../repositories/interfaces/i_career_repository.dart';
import 'dummy_auth_repository.dart';

class CareerService implements ICareerRepository {
  static const String _storageKey = 'sara_dummy_jobs_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<JobOpportunity> _dummyJobs = [];
  bool _isInitialized = false;

  CareerService({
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
        _dummyJobs.clear();
        for (final item in list) {
          _dummyJobs.add(JobOpportunity.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyJobs.clear();
      }
    }

    if (_dummyJobs.isEmpty) {
      _seedDefaultJobs();
    }

    _isInitialized = true;
  }

  void _seedDefaultJobs() {
    _dummyJobs.addAll([
      JobOpportunity(
        id: 'job-001',
        postedById: 'dummy-alumni-001',
        postedByName: 'Priya Sharma (Microsoft)',
        title: 'Cloud Solutions Engineering Intern - Summer 2026',
        company: 'Microsoft',
        location: 'Hyderabad / Bengaluru, India (Hybrid)',
        type: 'Internship',
        description:
            'Join the Azure Core Engineering team to design scalable cloud services, automate infrastructure pipelines, and build developer tooling.',
        skillsRequired: ['Azure', 'C#', 'Go', 'Kubernetes', 'Linux'],
        applicationUrl: 'https://careers.microsoft.com/students',
        hasAlumniReferral: true,
        postedAt: DateTime.now().subtract(const Duration(days: 3)),
      ),
      JobOpportunity(
        id: 'job-002',
        postedById: 'dummy-alumni-002',
        postedByName: 'Rajesh Nambiar (Google)',
        title: 'Software Engineer - Machine Learning Systems',
        company: 'Google',
        location: 'Bengaluru, India',
        type: 'Full-time',
        description:
            'Build large-scale AI distributed training frameworks and high-performance ML inference kernels for next-generation Gemini models.',
        skillsRequired: ['Python', 'C++', 'TensorFlow', 'Distributed Systems'],
        applicationUrl: 'https://careers.google.com/jobs',
        hasAlumniReferral: true,
        postedAt: DateTime.now().subtract(const Duration(days: 5)),
      ),
      JobOpportunity(
        id: 'job-003',
        postedById: 'dummy-alumni-003',
        postedByName: 'Ananya Deshmukh (Amazon)',
        title: 'Software Development Engineer - AWS Platforms',
        company: 'Amazon Web Services',
        location: 'Chennai / Hyderabad, India',
        type: 'Full-time',
        description:
            'Deliver high-availability cloud APIs and robust storage primitives handling millions of operations per second for global customers.',
        skillsRequired: ['Java', 'AWS', 'DynamoDB', 'Microservices'],
        applicationUrl: 'https://amazon.jobs',
        hasAlumniReferral: true,
        postedAt: DateTime.now().subtract(const Duration(days: 8)),
      ),
      JobOpportunity(
        id: 'job-004',
        postedById: 'dummy-alumni-001',
        postedByName: 'Priya Sharma (Microsoft)',
        title: 'Frontend Engineering Intern - Modern Web Platforms',
        company: 'Zoho Corporation',
        location: 'Chennai, India',
        type: 'Internship',
        description:
            'Work closely with our product teams to build fast, responsive, and accessible enterprise web and mobile user interfaces.',
        skillsRequired: ['TypeScript', 'Flutter', 'React', 'HTML/CSS'],
        applicationUrl: 'https://www.zoho.com/careers',
        hasAlumniReferral: false,
        postedAt: DateTime.now().subtract(const Duration(days: 12)),
      ),
    ]);

    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final list = _dummyJobs.map((j) => j.toJson()).toList();
    await _prefs!.setString(_storageKey, jsonEncode(list));
  }

  /// Retrieves career listings, optionally filtered by type, query, or saved status.
  @override
  Future<List<JobOpportunity>> getJobOpportunities({
    String? filterType,
    String? searchQuery,
    bool? onlySaved,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      var list = List<JobOpportunity>.from(_dummyJobs);

      if (filterType != null && filterType.isNotEmpty && filterType != 'All') {
        list = list
            .where((j) => j.type.toLowerCase() == filterType.toLowerCase())
            .toList();
      }

      if (onlySaved == true && current != null) {
        list = list.where((j) => j.savedByUserIds.contains(current.id)).toList();
      }

      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list = list.where((j) {
          return j.title.toLowerCase().contains(q) ||
              j.company.toLowerCase().contains(q) ||
              j.description.toLowerCase().contains(q) ||
              j.skillsRequired.any((s) => s.toLowerCase().contains(q));
        }).toList();
      }

      return list;
    }

    final res = await _client.rpc(
      'get_jobs_with_details',
      params: {
        'p_filter_type': (filterType != null && filterType.isNotEmpty && filterType != 'All') ? filterType : null,
        'p_search': (searchQuery != null && searchQuery.trim().isNotEmpty) ? searchQuery.trim() : null,
        'p_only_saved': onlySaved ?? false,
      },
    );
    if (res is List) {
      return res
          .map((e) => JobOpportunity.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Posts a new career opportunity (typically by alumni).
  @override
  Future<JobOpportunity> postOpportunity({
    required String title,
    required String company,
    required String location,
    required String type,
    required String description,
    required List<String> skillsRequired,
    required String applicationUrl,
    bool hasAlumniReferral = false,
    String? deadline,
    String? workType,
  }) async {
    if (title.trim().isEmpty) throw Exception('Job title is required.');
    if (company.trim().isEmpty) throw Exception('Company name is required.');

    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not logged in.');

      final job = JobOpportunity(
        id: 'job-${DateTime.now().millisecondsSinceEpoch}',
        postedById: current.id,
        postedByName: '${current.fullName} (${company.trim()})',
        title: title.trim(),
        company: company.trim(),
        location: location.trim(),
        type: type.trim(),
        description: description.trim(),
        skillsRequired: skillsRequired,
        applicationUrl: applicationUrl.trim().isEmpty ? 'https://saralink.edu' : applicationUrl.trim(),
        hasAlumniReferral: hasAlumniReferral,
        deadline: deadline ?? 'Rolling Admission',
        workType: workType ?? 'Hybrid',
        savedByUserIds: [],
        appliedByUserIds: [],
        postedAt: DateTime.now(),
      );

      _dummyJobs.insert(0, job);
      await _saveLocal();
      return job;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final res = await _client.from('job_opportunities').insert({
      'posted_by_id': user.id,
      'title': title.trim(),
      'company': company.trim(),
      'location': location.trim(),
      'type': type.trim(),
      'description': description.trim(),
      'skills_required': skillsRequired,
      'application_url': applicationUrl.trim(),
      'has_alumni_referral': hasAlumniReferral,
      if (deadline != null && deadline.trim().isNotEmpty) 'deadline': deadline.trim(),
      'work_type': workType ?? 'Hybrid',
    }).select().single();

    return JobOpportunity.fromJson(res);
  }

  /// Toggles saving a job.
  @override
  Future<void> toggleSaveJob(String jobId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return;

      final idx = _dummyJobs.indexWhere((j) => j.id == jobId);
      if (idx == -1) return;

      final j = _dummyJobs[idx];
      final saved = List<String>.from(j.savedByUserIds);
      if (saved.contains(current.id)) {
        saved.remove(current.id);
      } else {
        saved.add(current.id);
      }

      _dummyJobs[idx] = j.copyWith(savedByUserIds: saved);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    final existing = await _client
        .from('job_saves')
        .select('job_id')
        .eq('job_id', jobId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null) {
      await _client.from('job_saves').delete().eq('job_id', jobId).eq('user_id', user.id);
    } else {
      await _client.from('job_saves').insert({'job_id': jobId, 'user_id': user.id});
    }
  }

  /// Applies / registers interest for a job.
  @override
  Future<void> applyToJob(String jobId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not logged in.');

      final idx = _dummyJobs.indexWhere((j) => j.id == jobId);
      if (idx == -1) throw Exception('Job opportunity not found.');

      final j = _dummyJobs[idx];
      final applied = List<String>.from(j.appliedByUserIds);
      if (!applied.contains(current.id)) {
        applied.add(current.id);
      }

      _dummyJobs[idx] = j.copyWith(appliedByUserIds: applied);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');
    await _client.from('job_applications').upsert({
      'job_id': jobId,
      'user_id': user.id,
      'status': 'applied',
    }, onConflict: 'job_id,user_id');
  }

  /// Deletes a job listing.
  @override
  Future<void> deleteJob(String jobId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      _dummyJobs.removeWhere((j) => j.id == jobId);
      await _saveLocal();
      return;
    }

    await _client.from('job_opportunities').delete().eq('id', jobId);
  }
}
