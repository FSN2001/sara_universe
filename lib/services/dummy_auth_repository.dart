import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/utils/password_hasher.dart';
import '../models/directory_entry.dart';
import '../models/dummy_account.dart';
import '../repositories/interfaces/i_auth_repository.dart';

/// Isolated local repository for managing temporary development accounts.
/// Guarantees that dummy accounts and mock sessions never touch production
/// Supabase Auth users, student_records, or alumni_records.
class DummyAuthRepository implements IAuthRepository {
  static const String _accountsKey = 'sara_dummy_accounts_v2';
  static const String _activeSessionKey = 'sara_dummy_active_session_id';

  static final DummyAuthRepository instance = DummyAuthRepository._internal();
  DummyAuthRepository._internal();

  SharedPreferences? _prefs;
  final Map<String, DummyAccount> _accounts = {};
  String? _activeAccountId;
  bool _isInitialized = false;

  // ignore: prefer_initializing_formals
  DummyAuthRepository({SharedPreferences? prefs}) : _prefs = prefs;

  bool get isInitialized => _isInitialized;

  DummyAccount? get cachedActiveAccount {
    if (_activeAccountId == null) return null;
    return _accounts[_activeAccountId];
  }

  DummyAccount? get currentAccount => cachedActiveAccount;

  /// Initializes local storage, restoring registered dummy accounts and active session.
  @override
  Future<void> init() async {
    _prefs ??= await SharedPreferences.getInstance();

    final rawJson = _prefs!.getString(_accountsKey);
    if (rawJson != null && rawJson.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
        _accounts.clear();
        for (final entry in decoded.entries) {
          _accounts[entry.key] = DummyAccount.fromJson(
            entry.value as Map<String, dynamic>,
          );
        }
      } catch (_) {
        _accounts.clear();
      }
    }

    // Seed rich default accounts if empty or missing required demo accounts
    if (_accounts.isEmpty ||
        !_accounts.containsKey('demo-student-001') ||
        !_accounts.containsKey('demo-alumni-001') ||
        !_accounts.containsKey('demo-admin-001')) {
      await _seedDefaultAccounts();
    }

    _activeAccountId = _prefs!.getString(_activeSessionKey);
    _isInitialized = true;
  }

  Future<void> _seedDefaultAccounts() async {
    // 1. Mandatory Section 5 Demo Accounts
    final demoStuSalt = PasswordHasher.generateSalt();
    final demoStudent = DummyAccount(
      id: 'demo-student-001',
      registerNo: 'DEMO_STU_001',
      role: 'student',
      fullName: 'Arun Kumar',
      email: 'arun.student@test.com',
      department: 'Computer Science & Engineering',
      passwordHash: PasswordHasher.hashPassword('Password123!', demoStuSalt),
      salt: demoStuSalt,
      college: 'Sara College of Engineering & Technology',
      bio: 'Pre-final year CSE student passionate about mobile engineering, cybersecurity, and campus tech.',
      academicYear: '3rd Year',
      semester: 6,
      graduationYear: 2026,
      skills: ['Flutter', 'Dart', 'Python', 'Mobile Systems', 'UI/UX'],
      technicalSkills: ['Flutter', 'Dart', 'FastAPI', 'PostgreSQL', 'Docker'],
      interests: ['Mobile Architecture', 'Campus Hackathons', 'Open Source', 'Mentorship'],
      careerInterests: ['Software Development Engineer', 'Mobile Systems Engineer'],
      projects: ['Sara Universe Mobile Platform', 'Campus IoT Smart Mesh'],
      linkedinUrl: 'https://linkedin.com/in/arunkumar-demo',
      createdAt: DateTime.now().subtract(const Duration(days: 15)),
    );

    final demoAluSalt = PasswordHasher.generateSalt();
    final demoAlumni = DummyAccount(
      id: 'demo-alumni-001',
      registerNo: 'DEMO_ALU_001',
      role: 'alumni',
      fullName: 'Karthik Raj',
      email: 'karthik.alumni@test.com',
      department: 'Computer Science & Engineering',
      passwordHash: PasswordHasher.hashPassword('Password123!', demoAluSalt),
      salt: demoAluSalt,
      college: 'Sara College of Engineering & Technology',
      bio: 'Senior Software Engineer at Google. Passionate about helping students navigate careers in tech.',
      graduationYear: 2020,
      currentCompany: 'Google',
      jobDesignation: 'Senior Software Engineer',
      industry: 'Cloud Infrastructure',
      workExperienceYears: 6,
      skills: ['Distributed Systems', 'Go', 'Kubernetes', 'Cloud Architecture', 'Mentorship'],
      interests: ['System Architecture', 'Career Coaching', 'Scalable Systems'],
      professionalAchievements: [
        'Tech Lead for Google Cloud Distributed Storage',
        'Mentored 25+ campus students into top tech roles',
      ],
      isAvailableForMentorship: true,
      mentorshipTopics: ['Career Guidance', 'System Design', 'Resume Review', 'Tech Interviews'],
      linkedinUrl: 'https://linkedin.com/in/karthikraj-google',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
    );

    final demoAdminSalt = PasswordHasher.generateSalt();
    final demoAdmin = DummyAccount(
      id: 'demo-admin-001',
      registerNo: 'DEMO_ADMIN_001',
      role: 'admin',
      fullName: 'Demo Admin',
      email: 'admin@test.com',
      department: 'Administration',
      passwordHash: PasswordHasher.hashPassword('Password123!', demoAdminSalt),
      salt: demoAdminSalt,
      college: 'Sara College of Engineering & Technology',
      bio: 'Sara Universe Platform Administrator with moderation, report verification, and user management oversight.',
      createdAt: DateTime.now().subtract(const Duration(days: 100)),
    );

    _accounts[demoStudent.id] = demoStudent;
    _accounts[demoAlumni.id] = demoAlumni;
    _accounts[demoAdmin.id] = demoAdmin;

    final salt1 = PasswordHasher.generateSalt();
    final student1 = DummyAccount(
      id: 'dummy-student-001',
      registerNo: 'SYNTH_STU_001',
      role: 'student',
      fullName: 'Arun Kumar',
      email: 'arun.k@college.edu',
      department: 'Computer Science and Engineering',
      passwordHash: PasswordHasher.hashPassword('Password123!', salt1),
      salt: salt1,
      college: 'Sara College of Engineering & Technology',
      bio: 'Pre-final year CSE student passionate about mobile engineering, cybersecurity, and open source.',
      academicYear: '3rd Year',
      semester: 6,
      graduationYear: 2027,
      skills: ['Flutter', 'Dart', 'Python', 'Supabase', 'Cybersecurity'],
      technicalSkills: ['Flutter', 'Dart', 'FastAPI', 'PostgreSQL', 'Docker'],
      interests: ['Mobile Systems', 'Cloud Native', 'Hackathons', 'Mentorship'],
      careerInterests: ['Mobile App Architect', 'Security Engineer'],
      projects: ['Sara Universe Mobile App', 'Zero-Trust Campus Auth'],
      linkedinUrl: 'https://linkedin.com/in/arunkumar-dev',
      portfolioUrl: 'https://github.com/arunkumar-dev',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    );

    final salt2 = PasswordHasher.generateSalt();
    final student2 = DummyAccount(
      id: 'dummy-student-002',
      registerNo: 'SYNTH_STU_002',
      role: 'student',
      fullName: 'Sneha Rao',
      email: 'sneha.r@college.edu',
      department: 'Electronics and Communication',
      passwordHash: PasswordHasher.hashPassword('Password123!', salt2),
      salt: salt2,
      college: 'Sara College of Engineering & Technology',
      bio: 'Robotics and embedded systems researcher looking to connect with hardware & IoT alumni.',
      academicYear: '4th Year',
      semester: 8,
      graduationYear: 2026,
      skills: ['Embedded C', 'RTOS', 'IoT', 'Robotics', 'MATLAB'],
      technicalSkills: ['STM32', 'ESP32', 'C++', 'PCB Design'],
      interests: ['Autonomous Vehicles', 'Industrial IoT', 'Hardware Startups'],
      careerInterests: ['Embedded Firmware Engineer', 'Robotics Systems Specialist'],
      projects: ['Autonomous Campus Rover', 'Smart Smart-Grid Sensor Mesh'],
      linkedinUrl: 'https://linkedin.com/in/sneharao-iot',
      createdAt: DateTime.now().subtract(const Duration(days: 20)),
    );

    final salt3 = PasswordHasher.generateSalt();
    final alumni1 = DummyAccount(
      id: 'dummy-alumni-001',
      registerNo: 'SYNTH_ALU_001',
      role: 'alumni',
      fullName: 'Priya Sharma',
      email: 'priya.s@college.edu',
      department: 'Electronics and Communication',
      passwordHash: PasswordHasher.hashPassword('Password123!', salt3),
      salt: salt3,
      college: 'Sara College of Engineering & Technology',
      bio: 'Alumni Mentor | Senior Cloud Architect at Microsoft. Excited to coach students on cloud distributed systems & careers.',
      graduationYear: 2021,
      currentCompany: 'Microsoft',
      jobDesignation: 'Senior Cloud Solutions Architect',
      industry: 'Cloud Infrastructure & Enterprise Software',
      workExperienceYears: 5,
      skills: ['Azure', 'Kubernetes', 'Distributed Systems', 'Mentorship', 'Go'],
      interests: ['Cloud Architecture', 'Mentoring Students', 'Tech Talks', 'Women in Tech'],
      professionalAchievements: [
        'Published 3 papers on Cloud Edge Computing',
        'Speaker at Azure Tech Days 2025',
        'Mentored 40+ engineering graduates'
      ],
      isAvailableForMentorship: true,
      mentorshipTopics: ['Career Transition', 'Cloud Architecture', 'Resume & Interview Prep'],
      linkedinUrl: 'https://linkedin.com/in/priyasharma-cloud',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
    );

    final salt4 = PasswordHasher.generateSalt();
    final alumni2 = DummyAccount(
      id: 'dummy-alumni-002',
      registerNo: 'SYNTH_ALU_002',
      role: 'alumni',
      fullName: 'Rajesh Nambiar',
      email: 'rajesh.n@college.edu',
      department: 'Computer Science and Engineering',
      passwordHash: PasswordHasher.hashPassword('Password123!', salt4),
      salt: salt4,
      college: 'Sara College of Engineering & Technology',
      bio: 'Staff AI Engineer at Google. Working on Generative Models and LLM inference optimization.',
      graduationYear: 2019,
      currentCompany: 'Google',
      jobDesignation: 'Staff AI/ML Engineer',
      industry: 'Artificial Intelligence & Machine Learning',
      workExperienceYears: 7,
      skills: ['Python', 'TensorFlow', 'PyTorch', 'Distributed Training', 'C++'],
      interests: ['Foundation Models', 'AI Ethics', 'Campus Innovation', 'Venture Mentorship'],
      professionalAchievements: [
        'Holds 2 US Patents in Model Quantization',
        'Author of Applied Deep Learning Patterns book',
      ],
      isAvailableForMentorship: true,
      mentorshipTopics: ['AI/ML Engineering', 'Grad School vs Industry', 'System Design'],
      linkedinUrl: 'https://linkedin.com/in/rajesh-nambiar-ai',
      createdAt: DateTime.now().subtract(const Duration(days: 120)),
    );

    final salt5 = PasswordHasher.generateSalt();
    final alumni3 = DummyAccount(
      id: 'dummy-alumni-003',
      registerNo: 'SYNTH_ALU_003',
      role: 'alumni',
      fullName: 'Ananya Deshmukh',
      email: 'ananya.d@college.edu',
      department: 'Information Technology',
      passwordHash: PasswordHasher.hashPassword('Password123!', salt5),
      salt: salt5,
      college: 'Sara College of Engineering & Technology',
      bio: 'Product Engineering Lead at Amazon AWS. Passionate about developer productivity and system resilience.',
      graduationYear: 2020,
      currentCompany: 'Amazon Web Services',
      jobDesignation: 'Software Development Manager',
      industry: 'E-commerce & Cloud Services',
      workExperienceYears: 6,
      skills: ['Java', 'AWS', 'Microservices', 'System Design', 'Leadership'],
      interests: ['Product Strategy', 'High-Scale Systems', 'Student Mentoring'],
      professionalAchievements: [
        'Built AWS Core Services used by 10M+ developers',
        'Recognized with AWS Leadership Excellence Award',
      ],
      isAvailableForMentorship: true,
      mentorshipTopics: ['Software Engineering Interviews', 'Leadership in Tech', 'AWS Certifications'],
      linkedinUrl: 'https://linkedin.com/in/ananya-deshmukh-aws',
      createdAt: DateTime.now().subtract(const Duration(days: 150)),
    );

    _accounts[student1.id] = student1;
    _accounts[student2.id] = student2;
    _accounts[alumni1.id] = alumni1;
    _accounts[alumni2.id] = alumni2;
    _accounts[alumni3.id] = alumni3;
    await _saveAccounts();
  }

  Future<void> _saveAccounts() async {
    _prefs ??= await SharedPreferences.getInstance();
    final serialized = <String, dynamic>{};
    for (final entry in _accounts.entries) {
      serialized[entry.key] = entry.value.toJson();
    }
    await _prefs!.setString(_accountsKey, jsonEncode(serialized));
  }

  Future<void> _saveActiveSession() async {
    _prefs ??= await SharedPreferences.getInstance();
    if (_activeAccountId != null) {
      await _prefs!.setString(_activeSessionKey, _activeAccountId!);
    } else {
      await _prefs!.remove(_activeSessionKey);
    }
  }

  /// Registers a new temporary Student or Alumni account without verification or OTP.
  @override
  Future<DummyAccount> register({
    required String role,
    required String registerNo,
    String? name,
    String? fullName,
    required String email,
    required String password,
    String? department,
  }) async {
    if (!_isInitialized) await init();

    final normRole = role.trim().toLowerCase();
    if (normRole != 'student' && normRole != 'alumni') {
      throw Exception("Role must be 'student' or 'alumni'.");
    }

    final normReg = registerNo.trim().toUpperCase();
    final normEmail = email.trim().toLowerCase();
    final normName = (fullName ?? name ?? '').trim();

    if (normReg.length < 3) {
      throw Exception('Register number must be at least 3 characters.');
    }
    if (normName.length < 2) {
      throw Exception('Full name must be at least 2 characters.');
    }
    if (password.length < 8) {
      throw Exception('Password must be at least 8 characters long.');
    }

    // Duplicate detection
    for (final acc in _accounts.values) {
      if (acc.registerNo.toUpperCase() == normReg) {
        throw Exception(
          'Register Number "$normReg" is already registered in dummy mode. Please log in or use a different register number.',
        );
      }
      if (acc.email.toLowerCase() == normEmail) {
        throw Exception(
          'Email address "$normEmail" is already registered in dummy mode. Please log in.',
        );
      }
    }

    final salt = PasswordHasher.generateSalt();
    final hash = PasswordHasher.hashPassword(password, salt);
    final id = 'dummy-$normRole-${DateTime.now().millisecondsSinceEpoch}';

    final account = DummyAccount(
      id: id,
      registerNo: normReg,
      role: normRole,
      fullName: normName,
      email: normEmail,
      department: department?.trim() ?? 'General Engineering',
      passwordHash: hash,
      salt: salt,
      createdAt: DateTime.now(),
      bio: normRole == 'student'
          ? 'Enthusiastic $department student at Sara College.'
          : 'Proud alumnus of $department at Sara College.',
      academicYear: normRole == 'student' ? '1st Year' : null,
      graduationYear: normRole == 'student' ? 2028 : 2023,
      isAvailableForMentorship: normRole == 'alumni',
    );

    _accounts[account.id] = account;
    _activeAccountId = account.id;
    await _saveAccounts();
    await _saveActiveSession();
    return account;
  }

  /// Logs in using Register Number OR Email Address and Password.
  @override
  Future<DummyAccount> login({
    required String identifier,
    required String password,
  }) async {
    if (!_isInitialized) await init();

    final norm = identifier.trim();
    if (norm.isEmpty) {
      throw Exception('Register Number or Email is required.');
    }

    DummyAccount? matched;
    for (final acc in _accounts.values) {
      if (acc.registerNo.equalsIgnoreCase(norm) || acc.email.equalsIgnoreCase(norm)) {
        matched = acc;
        break;
      }
    }

    if (matched == null) {
      throw Exception(
        'No dummy account found for "$norm". Please register or check your credentials.',
      );
    }

    final isValid = PasswordHasher.verifyPassword(
      password,
      matched.salt,
      matched.passwordHash,
    );

    if (!isValid) {
      throw Exception('Invalid password. Please check your credentials.');
    }

    if (!matched.isActive) {
      throw Exception('This account has been deactivated by administrator.');
    }

    _activeAccountId = matched.id;
    await _saveActiveSession();
    return matched;
  }

  /// Switches active session to target account.
  @override
  Future<void> switchAccount(String targetAccountId) async {
    if (!_isInitialized) await init();
    if (!_accounts.containsKey(targetAccountId)) {
      throw Exception('Target demo account does not exist.');
    }
    _activeAccountId = targetAccountId;
    await _saveActiveSession();
  }

  /// Retrieves all accounts.
  @override
  Future<List<DummyAccount>> getAllAccounts() async {
    if (!_isInitialized) await init();
    return _accounts.values.toList();
  }

  /// Toggles account active status (Admin function).
  Future<void> toggleUserStatus(String userId, bool isActive) async {
    if (!_isInitialized) await init();
    final acc = _accounts[userId];
    if (acc != null) {
      _accounts[userId] = acc.copyWith(isActive: isActive);
      await _saveAccounts();
    }
  }

  /// Retrieves the currently authenticated dummy account, if any.
  @override
  Future<DummyAccount?> getActiveAccount() async {
    if (!_isInitialized) await init();
    if (_activeAccountId == null) return null;
    return _accounts[_activeAccountId];
  }

  /// Retrieves an account by its unique ID.
  Future<DummyAccount?> getAccountById(String id) async {
    if (!_isInitialized) await init();
    return _accounts[id];
  }

  /// Updates editable profile fields for the active dummy user.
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
  }) async {
    if (!_isInitialized) await init();
    final current = await getActiveAccount();
    if (current == null) throw Exception('No active dummy user session.');

    final updated = current.copyWith(
      fullName: fullName?.trim(),
      department: department?.trim(),
      avatarUrl: avatarUrl?.trim(),
      bio: bio?.trim(),
      college: college?.trim(),
      skills: skills,
      interests: interests,
      portfolioUrl: portfolioUrl?.trim(),
      linkedinUrl: linkedinUrl?.trim(),
      academicYear: academicYear?.trim(),
      semester: semester,
      graduationYear: graduationYear,
      projects: projects,
      technicalSkills: technicalSkills,
      careerInterests: careerInterests,
      currentCompany: currentCompany?.trim(),
      jobDesignation: jobDesignation?.trim(),
      industry: industry?.trim(),
      workExperienceYears: workExperienceYears,
      professionalAchievements: professionalAchievements,
      isAvailableForMentorship: isAvailableForMentorship,
      mentorshipTopics: mentorshipTopics,
    );

    _accounts[current.id] = updated;
    await _saveAccounts();
  }

  /// Ends the dummy user session.
  @override
  Future<void> logout() async {
    if (!_isInitialized) await init();
    _activeAccountId = null;
    await _prefs!.remove(_activeSessionKey);
  }

  /// Returns directory entries for dummy members.
  Future<List<DirectoryEntry>> getDummyDirectory({String? roleFilter}) async {
    if (!_isInitialized) await init();
    final entries = _accounts.values.map((a) => a.toDirectoryEntry()).toList();
    if (roleFilter != null && roleFilter.isNotEmpty) {
      final normRole = roleFilter.toLowerCase();
      return entries.where((e) => e.role.toLowerCase() == normRole).toList();
    }
    return entries;
  }

  /// Search dummy accounts with rich filters.
  Future<List<DummyAccount>> searchAccounts({
    String? query,
    String? role,
    String? department,
    int? graduationYear,
    String? company,
    String? designation,
    String? skill,
    String? interest,
  }) async {
    if (!_isInitialized) await init();

    var results = _accounts.values.toList();

    if (role != null && role.isNotEmpty && role != 'all') {
      final r = role.toLowerCase();
      results = results.where((a) => a.role == r).toList();
    }

    if (department != null && department.isNotEmpty && department != 'All Departments') {
      results = results.where((a) => a.department.equalsIgnoreCase(department)).toList();
    }

    if (graduationYear != null) {
      results = results.where((a) => a.graduationYear == graduationYear).toList();
    }

    if (company != null && company.isNotEmpty) {
      results = results.where((a) => (a.currentCompany ?? '').toLowerCase().contains(company.toLowerCase())).toList();
    }

    if (designation != null && designation.isNotEmpty) {
      results = results.where((a) => (a.jobDesignation ?? '').toLowerCase().contains(designation.toLowerCase())).toList();
    }

    if (skill != null && skill.isNotEmpty) {
      final s = skill.toLowerCase();
      results = results.where((a) => a.skills.any((sk) => sk.toLowerCase().contains(s))).toList();
    }

    if (interest != null && interest.isNotEmpty) {
      final i = interest.toLowerCase();
      results = results.where((a) => a.interests.any((it) => it.toLowerCase().contains(i))).toList();
    }

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      results = results.where((a) {
        return a.fullName.toLowerCase().contains(q) ||
            a.department.toLowerCase().contains(q) ||
            (a.currentCompany ?? '').toLowerCase().contains(q) ||
            (a.jobDesignation ?? '').toLowerCase().contains(q) ||
            (a.bio ?? '').toLowerCase().contains(q) ||
            a.skills.any((s) => s.toLowerCase().contains(q)) ||
            a.interests.any((i) => i.toLowerCase().contains(q));
      }).toList();
    }

    return results;
  }

  /// Returns suggested alumni mentors for students.
  Future<List<DummyAccount>> getSuggestedAlumni({int limit = 5}) async {
    if (!_isInitialized) await init();
    final alumni = _accounts.values.where((a) => a.isAlumni).toList();
    return alumni.take(limit).toList();
  }

  /// Returns recommended peer or alumni connections for the current user.
  Future<List<DummyAccount>> getRecommendedConnections({int limit = 5}) async {
    if (!_isInitialized) await init();
    final current = await getActiveAccount();
    return _accounts.values
        .where((a) => a.id != current?.id)
        .take(limit)
        .toList();
  }

  /// Clears all dummy accounts (test utility).
  Future<void> resetAll() async {
    _prefs ??= await SharedPreferences.getInstance();
    _accounts.clear();
    _activeAccountId = null;
    await _prefs!.remove(_accountsKey);
    await _prefs!.remove(_activeSessionKey);
    _isInitialized = false;
  }
}

extension _StringCaseInsensitive on String {
  bool equalsIgnoreCase(String other) => toLowerCase() == other.toLowerCase();
}
