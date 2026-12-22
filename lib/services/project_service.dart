import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/project_item.dart';
import '../repositories/interfaces/i_project_repository.dart';
import 'dummy_auth_repository.dart';

class ProjectService implements IProjectRepository {
  static const String _storageKey = 'sara_dummy_projects_v1';

  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;
  SharedPreferences? _prefs;

  final List<ProjectItem> _dummyProjects = [];
  bool _isInitialized = false;

  ProjectService({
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
        _dummyProjects.clear();
        for (final item in list) {
          _dummyProjects.add(ProjectItem.fromJson(item as Map<String, dynamic>));
        }
      } catch (_) {
        _dummyProjects.clear();
      }
    }

    if (_dummyProjects.isEmpty) {
      _seedDefaultProjects();
    }

    _isInitialized = true;
  }

  void _seedDefaultProjects() {
    _dummyProjects.addAll([
      ProjectItem(
        id: 'proj-001',
        ownerId: 'dummy-student-001',
        ownerName: 'Arun Kumar',
        ownerRole: 'student',
        title: 'Sara Universe Institutional Networking App',
        description:
            'A secure, verified campus networking and mentorship platform designed for engineering students and alumni.',
        techStack: ['Flutter', 'Dart', 'Supabase', 'PostgreSQL', 'Docker'],
        teamMembers: ['Arun Kumar', 'Sneha Rao'],
        projectUrl: 'https://github.com/sara-org/sara-universe',
        interestedUserIds: ['dummy-student-002'],
        createdAt: DateTime.now().subtract(const Duration(days: 14)),
      ),
      ProjectItem(
        id: 'proj-002',
        ownerId: 'dummy-student-002',
        ownerName: 'Sneha Rao',
        ownerRole: 'student',
        title: 'Autonomous Campus Delivery Rover',
        description:
            'ROS2-based indoor and campus navigation robot equipped with LiDAR SLAM, computer vision, and real-time obstacle avoidance.',
        techStack: ['ROS2', 'Python', 'C++', 'LiDAR', 'OpenCV'],
        teamMembers: ['Sneha Rao', 'Vikram Seth'],
        projectUrl: 'https://github.com/sara-org/campus-rover',
        interestedUserIds: ['dummy-student-001'],
        createdAt: DateTime.now().subtract(const Duration(days: 20)),
      ),
      ProjectItem(
        id: 'proj-003',
        ownerId: 'dummy-alumni-002',
        ownerName: 'Rajesh Nambiar',
        ownerRole: 'alumni',
        title: 'EdgeLLM: Quantized Micro-Transformer Engine',
        description:
            'An open source C++ inference runtime optimizing 4-bit transformer execution on low-power ARM microcontroller clusters.',
        techStack: ['C++', 'CUDA', 'Python', 'ONNX', 'PyTorch'],
        teamMembers: ['Rajesh Nambiar', 'Arun Kumar'],
        projectUrl: 'https://github.com/sara-org/edgellm',
        interestedUserIds: [],
        createdAt: DateTime.now().subtract(const Duration(days: 35)),
      ),
    ]);

    _saveLocal();
  }

  Future<void> _saveLocal() async {
    _prefs ??= await SharedPreferences.getInstance();
    final list = _dummyProjects.map((p) => p.toJson()).toList();
    await _prefs!.setString(_storageKey, jsonEncode(list));
  }

  /// Retrieves all projects, optionally filtered by search query and category.
  @override
  Future<List<ProjectItem>> getProjects({String? searchQuery, String? category}) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      var list = List<ProjectItem>.from(_dummyProjects);
      if (category != null && category.isNotEmpty && category != 'All') {
        list = list.where((p) => p.category.toLowerCase() == category.toLowerCase()).toList();
      }
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        final q = searchQuery.trim().toLowerCase();
        list = list.where((p) {
          return p.title.toLowerCase().contains(q) ||
              p.description.toLowerCase().contains(q) ||
              p.techStack.any((t) => t.toLowerCase().contains(q));
        }).toList();
      }
      return list;
    }

    final res = await _client.rpc(
      'get_projects_with_details',
      params: {
        'p_search': (searchQuery != null && searchQuery.trim().isNotEmpty) ? searchQuery.trim() : null,
        'p_category': (category != null && category.isNotEmpty && category != 'All') ? category : null,
      },
    );
    if (res is List) {
      return res
          .map((e) => ProjectItem.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    return [];
  }

  /// Creates a new project listing.
  @override
  Future<ProjectItem> createProject({
    required String title,
    required String description,
    required List<String> techStack,
    required List<String> teamMembers,
    String? projectUrl,
    String? category,
    int? teamSize,
  }) async {
    if (title.trim().isEmpty) throw Exception('Project title is required.');
    if (description.trim().isEmpty) throw Exception('Project description is required.');

    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not logged in.');

      final project = ProjectItem(
        id: 'proj-${DateTime.now().millisecondsSinceEpoch}',
        ownerId: current.id,
        ownerName: current.fullName,
        ownerRole: current.role,
        title: title.trim(),
        description: description.trim(),
        techStack: techStack,
        teamMembers: teamMembers.isEmpty ? [current.fullName] : teamMembers,
        projectUrl: projectUrl?.trim(),
        category: category ?? 'General',
        teamSize: teamSize ?? 4,
        interestedUserIds: [],
        joinRequests: [],
        createdAt: DateTime.now(),
      );

      _dummyProjects.insert(0, project);
      await _saveLocal();
      return project;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');

    final res = await _client.from('projects').insert({
      'owner_id': user.id,
      'title': title.trim(),
      'description': description.trim(),
      'tech_stack': techStack,
      'team_members': teamMembers,
      'project_url': projectUrl?.trim(),
      'category': category ?? 'General',
      'team_size': teamSize ?? 4,
    }).select().single();

    return ProjectItem.fromJson(res);
  }

  /// Edits an existing project.
  @override
  Future<ProjectItem> editProject({
    required String projectId,
    String? title,
    String? description,
    List<String>? techStack,
    List<String>? teamMembers,
    String? projectUrl,
    String? category,
    int? teamSize,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyProjects.indexWhere((p) => p.id == projectId);
      if (idx == -1) throw Exception('Project not found.');

      final p = _dummyProjects[idx];
      final updated = p.copyWith(
        title: title?.trim(),
        description: description?.trim(),
        techStack: techStack,
        teamMembers: teamMembers,
        projectUrl: projectUrl?.trim(),
        category: category,
        teamSize: teamSize,
      );

      _dummyProjects[idx] = updated;
      await _saveLocal();
      return updated;
    }

    final res = await _client.from('projects').update({
      if (title != null) 'title': title.trim(),
      if (description != null) 'description': description.trim(),
      'tech_stack': ?techStack,
      'team_members': ?teamMembers,
      if (projectUrl != null) 'project_url': projectUrl.trim(),
      'category': ?category,
      'team_size': ?teamSize,
    }).eq('id', projectId).select().single();

    return ProjectItem.fromJson(res);
  }

  /// Deletes a project.
  @override
  Future<void> deleteProject(String projectId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      _dummyProjects.removeWhere((p) => p.id == projectId);
      await _saveLocal();
      return;
    }

    await _client.from('projects').delete().eq('id', projectId);
  }

  /// Expresses or toggles interest in joining a project.
  @override
  Future<void> toggleProjectInterest(String projectId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) return;

      final idx = _dummyProjects.indexWhere((p) => p.id == projectId);
      if (idx == -1) return;

      final p = _dummyProjects[idx];
      final interested = List<String>.from(p.interestedUserIds);
      if (interested.contains(current.id)) {
        interested.remove(current.id);
      } else {
        interested.add(current.id);
      }

      _dummyProjects[idx] = p.copyWith(interestedUserIds: interested);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) return;
    final existing = await _client
        .from('project_members')
        .select('id, status')
        .eq('project_id', projectId)
        .eq('user_id', user.id)
        .maybeSingle();

    if (existing != null && existing['status'] == 'interested') {
      await _client.from('project_members').delete().eq('id', existing['id'] as String);
    } else if (existing == null) {
      await _client.from('project_members').insert({
        'project_id': projectId,
        'user_id': user.id,
        'status': 'interested',
      });
    }
  }

  /// Sends a request to join a project.
  @override
  Future<void> requestToJoinProject(String projectId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final current = await _dummy.getActiveAccount();
      if (current == null) throw Exception('User not logged in.');

      final idx = _dummyProjects.indexWhere((p) => p.id == projectId);
      if (idx == -1) throw Exception('Project not found.');

      final p = _dummyProjects[idx];
      if (p.teamMembers.contains(current.fullName) || p.ownerId == current.id) {
        throw Exception('You are already a member of this project.');
      }
      if (p.joinRequests.contains(current.id)) {
        throw Exception('Join request already submitted.');
      }

      final requests = List<String>.from(p.joinRequests)..add(current.id);
      _dummyProjects[idx] = p.copyWith(joinRequests: requests);
      await _saveLocal();
      return;
    }

    final user = _client.auth.currentUser;
    if (user == null) throw Exception('User not logged in.');
    await _client.from('project_members').upsert({
      'project_id': projectId,
      'user_id': user.id,
      'status': 'join_requested',
    }, onConflict: 'project_id,user_id');
  }

  /// Accepts or rejects a join request.
  @override
  Future<void> manageJoinRequest({
    required String projectId,
    required String userId,
    required bool accept,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _initLocal();
      final idx = _dummyProjects.indexWhere((p) => p.id == projectId);
      if (idx == -1) return;

      final p = _dummyProjects[idx];
      final requests = List<String>.from(p.joinRequests)..remove(userId);
      final members = List<String>.from(p.teamMembers);

      if (accept) {
        final applicant = await _dummy.getAccountById(userId);
        if (applicant != null && !members.contains(applicant.fullName)) {
          members.add(applicant.fullName);
        }
      }

      _dummyProjects[idx] = p.copyWith(joinRequests: requests, teamMembers: members);
      await _saveLocal();
      return;
    }

    await _client.rpc(
      'respond_project_join_request',
      params: {
        'p_project_id': projectId,
        'p_user_id': userId,
        'p_accept': accept,
      },
    );
  }
}
