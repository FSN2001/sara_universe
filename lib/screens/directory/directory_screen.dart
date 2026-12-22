import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/connection_request.dart';
import '../../models/user_profile.dart';
import '../../services/directory_service.dart';
import '../../services/networking_service.dart';
import '../profile/user_profile_detail_screen.dart';

class DirectoryScreen extends StatefulWidget {
  final String? initialRoleFilter;

  const DirectoryScreen({
    super.key,
    this.initialRoleFilter,
  });

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final _searchController = TextEditingController();
  final _networkingService = NetworkingService();
  final _directoryService = DirectoryService();

  String _selectedRole = 'all'; // 'all', 'alumni', 'student'
  String _selectedDept = 'All Departments';
  int? _selectedGradYear;
  String? _selectedCompany;
  String? _selectedJobTitle;
  String? _selectedSkill;

  bool _isLoading = false;
  List<UserProfile> _results = [];
  Map<String, ConnectionStateStatus> _connectionStatuses = {};

  final List<String> _departments = [
    'All Departments',
    'Computer Science and Engineering',
    'Electronics and Communication',
    'Information Technology',
    'Mechanical Engineering',
    'Civil Engineering',
  ];

  final List<int> _graduationYears = [2028, 2027, 2026, 2025, 2024, 2023, 2022, 2021, 2020, 2019, 2018];

  @override
  void initState() {
    super.initState();
    if (widget.initialRoleFilter != null) {
      _selectedRole = widget.initialRoleFilter!;
    }
    _performSearch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _performSearch() async {
    setState(() => _isLoading = true);
    try {
      final profiles = await _directoryService.searchProfiles(
        query: _searchController.text.trim(),
        role: _selectedRole,
        department: _selectedDept,
        graduationYear: _selectedGradYear,
        company: _selectedCompany,
        jobTitle: _selectedJobTitle,
        skill: _selectedSkill,
      );

      final statusMap = <String, ConnectionStateStatus>{};
      for (final p in profiles) {
        final s = await _networkingService.getConnectionStatus(p.id);
        statusMap[p.id] = s;
      }

      if (!mounted) return;
      setState(() {
        _results = profiles;
        _connectionStatuses = statusMap;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleConnect(UserProfile profile) async {
    try {
      await _networkingService.sendConnectionRequest(
        receiverId: profile.id,
        message: 'Hi ${profile.fullName}, I would love to connect with you on Sara Universe!',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invitation sent to ${profile.fullName}!')),
      );
      final s = await _networkingService.getConnectionStatus(profile.id);
      setState(() => _connectionStatuses[profile.id] = s);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  void _openProfile(UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => UserProfileDetailScreen(
          profile: profile,
          networkingService: _networkingService,
        ),
      ),
    ).then((_) => _performSearch());
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _selectedRole = 'all';
      _selectedDept = 'All Departments';
      _selectedGradYear = null;
      _selectedCompany = null;
      _selectedJobTitle = null;
      _selectedSkill = null;
    });
    _performSearch();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Discover & Network'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            tooltip: 'Filter Options',
            onPressed: _showFilterDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Input Bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _performSearch(),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search by name, company, skill, designation...',
                    prefixIcon: const Icon(Icons.search, color: AppColors.textMuted),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              _performSearch();
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                  ),
                ),
                const SizedBox(height: 10),

                // Role Filter Tabs
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildRoleFilterChip('All Members', 'all'),
                      const SizedBox(width: 8),
                      _buildRoleFilterChip('Alumni Mentors', 'alumni'),
                      const SizedBox(width: 8),
                      _buildRoleFilterChip('Students', 'student'),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Active filter tags or search history
          if (_hasActiveFilters)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Row(
                children: [
                  const Text('Active Filters: ', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          if (_selectedDept != 'All Departments')
                            _buildTag(_selectedDept, () {
                              setState(() => _selectedDept = 'All Departments');
                              _performSearch();
                            }),
                          if (_selectedGradYear != null)
                            _buildTag('Class of $_selectedGradYear', () {
                              setState(() => _selectedGradYear = null);
                              _performSearch();
                            }),
                          if (_selectedCompany != null)
                            _buildTag(_selectedCompany!, () {
                              setState(() => _selectedCompany = null);
                              _performSearch();
                            }),
                          if (_selectedJobTitle != null)
                            _buildTag(_selectedJobTitle!, () {
                              setState(() => _selectedJobTitle = null);
                              _performSearch();
                            }),
                          if (_selectedSkill != null)
                            _buildTag(_selectedSkill!, () {
                              setState(() => _selectedSkill = null);
                              _performSearch();
                            }),
                          TextButton(
                            onPressed: _clearFilters,
                            child: const Text('Clear All', style: TextStyle(fontSize: 11)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Search Results
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? _buildEmptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _results.length,
                        itemBuilder: (ctx, i) {
                          final item = _results[i];
                          final status = _connectionStatuses[item.id] ?? ConnectionStateStatus.none;
                          return _buildProfileCard(item, status);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  bool get _hasActiveFilters =>
      _selectedDept != 'All Departments' ||
      _selectedGradYear != null ||
      _selectedCompany != null ||
      _selectedJobTitle != null ||
      _selectedSkill != null;

  Widget _buildRoleFilterChip(String label, String roleValue) {
    final isSelected = _selectedRole == roleValue;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (_) {
        setState(() => _selectedRole = roleValue);
        _performSearch();
      },
    );
  }

  Widget _buildTag(String label, VoidCallback onRemove) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Chip(
        label: Text(label, style: const TextStyle(fontSize: 11)),
        deleteIcon: const Icon(Icons.close, size: 14),
        onDeleted: onRemove,
        visualDensity: VisualDensity.compact,
        backgroundColor: AppColors.primary.withValues(alpha: 0.08),
      ),
    );
  }

  Widget _buildProfileCard(UserProfile account, ConnectionStateStatus status) {
    final isStudent = account.isStudent;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      elevation: 0.5,
      child: InkWell(
        onTap: () => _openProfile(account),
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: isStudent
                        ? AppColors.primary.withValues(alpha: 0.15)
                        : AppColors.secondary.withValues(alpha: 0.15),
                    child: Text(
                      account.fullName.isNotEmpty ? account.fullName[0].toUpperCase() : '?',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: isStudent ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                account.fullName,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: isStudent
                                    ? AppColors.primary.withValues(alpha: 0.1)
                                    : AppColors.secondary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                isStudent ? 'STUDENT' : 'ALUMNI',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isStudent ? AppColors.primary : AppColors.secondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          account.department,
                          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                        ),
                        if (!isStudent && account.currentCompany != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${account.jobDesignation ?? "Alumnus"} at ${account.currentCompany}',
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                          ),
                        ] else if (isStudent && account.graduationYear != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${account.academicYear ?? "Student"} • Class of ${account.graduationYear}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textPrimary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              if (account.skills.isNotEmpty) ...[
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: account.skills.take(4).map((s) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(s, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                    );
                  }).toList(),
                ),
              ],

              const Divider(height: 20),

              // Action Buttons Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: () => _openProfile(account),
                    icon: const Icon(Icons.person_outline, size: 16),
                    label: const Text('View Profile', style: TextStyle(fontSize: 13)),
                  ),
                  if (status == ConnectionStateStatus.accepted)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.secondary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle, size: 14, color: AppColors.secondary),
                          SizedBox(width: 4),
                          Text('Connected', style: TextStyle(fontSize: 12, color: AppColors.secondary, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    )
                  else if (status == ConnectionStateStatus.pending ||
                      status == ConnectionStateStatus.pendingSent ||
                      status == ConnectionStateStatus.pendingReceived)
                    OutlinedButton.icon(
                      onPressed: status == ConnectionStateStatus.pendingReceived
                          ? () => _openProfile(account)
                          : null,
                      icon: const Icon(Icons.hourglass_empty, size: 14),
                      label: Text(
                        status == ConnectionStateStatus.pendingReceived
                            ? 'Respond'
                            : 'Pending',
                        style: const TextStyle(fontSize: 12),
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: () => _handleConnect(account),
                      icon: const Icon(Icons.person_add, size: 14),
                      label: const Text('Connect', style: TextStyle(fontSize: 12)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 64, color: AppColors.textMuted.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            const Text(
              'No Members Found',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            const Text(
              'No matching students or alumni found for your search criteria. Try modifying your filters or search keywords.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _clearFilters,
              child: const Text('Reset All Filters'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Filter Members', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.of(ctx).pop()),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text('Department', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedDept,
                      items: _departments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 13)))).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() => _selectedDept = val);
                        }
                      },
                      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    ),
                    const SizedBox(height: 16),
                    const Text('Graduation Year', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<int?>(
                      initialValue: _selectedGradYear,
                      hint: const Text('Any Year', style: TextStyle(fontSize: 13)),
                      items: [
                        const DropdownMenuItem<int?>(value: null, child: Text('Any Year', style: TextStyle(fontSize: 13))),
                        ..._graduationYears.map((y) => DropdownMenuItem(value: y, child: Text('$y', style: const TextStyle(fontSize: 13)))),
                      ],
                      onChanged: (val) => setModalState(() => _selectedGradYear = val),
                      decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: _selectedCompany ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Company',
                        hintText: 'e.g. Google, Microsoft',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => _selectedCompany = val.trim().isEmpty ? null : val.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: _selectedJobTitle ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Job Title / Designation',
                        hintText: 'e.g. Software Engineer',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => _selectedJobTitle = val.trim().isEmpty ? null : val.trim(),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      initialValue: _selectedSkill ?? '',
                      decoration: const InputDecoration(
                        labelText: 'Skill',
                        hintText: 'e.g. Flutter, Python, AWS',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (val) => _selectedSkill = val.trim().isEmpty ? null : val.trim(),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        _performSearch();
                      },
                      child: const Text('Apply Filters'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
