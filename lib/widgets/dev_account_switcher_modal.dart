import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/dummy_account.dart';
import '../models/user_profile.dart';
import '../screens/admin/admin_dashboard.dart';
import '../screens/alumni/alumni_dashboard.dart';
import '../screens/student/student_dashboard.dart';
import '../services/dummy_auth_repository.dart';

class DevAccountSwitcherModal extends StatefulWidget {
  const DevAccountSwitcherModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const DevAccountSwitcherModal(),
    );
  }

  @override
  State<DevAccountSwitcherModal> createState() => _DevAccountSwitcherModalState();
}

class _DevAccountSwitcherModalState extends State<DevAccountSwitcherModal> {
  final _dummy = DummyAuthRepository.instance;
  List<DummyAccount> _accounts = [];
  DummyAccount? _current;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAccounts();
  }

  Future<void> _loadAccounts() async {
    await _dummy.init();
    final all = await _dummy.getAllAccounts();
    final active = await _dummy.getActiveAccount();
    if (!mounted) return;
    setState(() {
      _accounts = all;
      _current = active;
      _isLoading = false;
    });
  }

  Future<void> _handleSwitch(DummyAccount target) async {
    if (_current?.id == target.id) {
      Navigator.of(context).pop();
      return;
    }

    await _dummy.switchAccount(target.id);
    if (!mounted) return;

    Navigator.of(context).pop(); // dismiss modal

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Switched to ${target.fullName} (${target.role.toUpperCase()})'),
        backgroundColor: AppColors.secondary,
        duration: const Duration(seconds: 2),
      ),
    );

    final profile = target.toUserProfile();
    _routeToDashboard(profile);
  }

  void _routeToDashboard(UserProfile profile) {
    if (profile.isAdmin) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
        (route) => false,
      );
    } else if (profile.isStudent) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => StudentDashboard(profile: profile)),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => AlumniDashboard(profile: profile)),
        (route) => false,
      );
    }
  }

  void _showCreateQuickAccountDialog() {
    final nameCtrl = TextEditingController();
    final regCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    String selectedRole = 'student';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: const Text('Add Quick Demo Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Account Role'),
                  items: const [
                    DropdownMenuItem(value: 'student', child: Text('Student')),
                    DropdownMenuItem(value: 'alumni', child: Text('Alumni')),
                  ],
                  onChanged: (val) => setDlgState(() => selectedRole = val ?? 'student'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: regCtrl,
                  decoration: const InputDecoration(labelText: 'Register Number (e.g. DEMO_STU_009)'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailCtrl,
                  decoration: const InputDecoration(labelText: 'Email Address'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (regCtrl.text.trim().isEmpty || nameCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop();
                try {
                  final newAcc = await _dummy.register(
                    role: selectedRole,
                    registerNo: regCtrl.text.trim(),
                    name: nameCtrl.text.trim(),
                    fullName: nameCtrl.text.trim(),
                    email: emailCtrl.text.trim().isEmpty
                        ? '${regCtrl.text.trim().toLowerCase()}@test.com'
                        : emailCtrl.text.trim(),
                    password: 'Password123!',
                  );
                  await _loadAccounts();
                  if (mounted) _handleSwitch(newAcc);
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                  );
                }
              },
              child: const Text('Create & Switch'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Drag handle
          Container(
            margin: const EdgeInsets.only(top: 12, bottom: 8),
            width: 48,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.developer_mode_rounded, size: 14, color: AppColors.accent),
                      SizedBox(width: 4),
                      Text(
                        'DEV MULTI-ACCOUNT SWITCHER',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.accent,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.person_add_alt_1_rounded, color: AppColors.primary),
                  tooltip: 'Create Demo Account',
                  onPressed: _showCreateQuickAccountDialog,
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Accounts list
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    itemCount: _accounts.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (ctx, idx) {
                      final acc = _accounts[idx];
                      final isCurrent = _current?.id == acc.id;
                      Color roleColor = AppColors.primary;
                      if (acc.isAlumni) roleColor = AppColors.secondary;
                      if (acc.isAdmin) roleColor = AppColors.accent;

                      return Container(
                        decoration: BoxDecoration(
                          color: isCurrent ? roleColor.withValues(alpha: 0.08) : Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isCurrent ? roleColor : AppColors.border,
                            width: isCurrent ? 2 : 1,
                          ),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          leading: CircleAvatar(
                            backgroundColor: roleColor.withValues(alpha: 0.2),
                            child: Text(
                              acc.fullName.isNotEmpty ? acc.fullName[0].toUpperCase() : 'U',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: roleColor,
                              ),
                            ),
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  acc.fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: roleColor.withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  acc.role.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: roleColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 2),
                              Text(
                                '${acc.registerNo} • ${acc.email}',
                                style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                              ),
                              if (acc.currentCompany != null && acc.currentCompany!.isNotEmpty)
                                Text(
                                  '${acc.jobDesignation ?? "Alumni"} @ ${acc.currentCompany}',
                                  style: const TextStyle(fontSize: 11, color: AppColors.primary),
                                ),
                            ],
                          ),
                          trailing: isCurrent
                              ? const Chip(
                                  label: Text('ACTIVE', style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold)),
                                  backgroundColor: AppColors.success,
                                  padding: EdgeInsets.zero,
                                )
                              : ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: roleColor,
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    minimumSize: Size.zero,
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () => _handleSwitch(acc),
                                  child: const Text('Switch', style: TextStyle(color: Colors.white, fontSize: 12)),
                                ),
                          onTap: () => _handleSwitch(acc),
                        ),
                      );
                    },
                  ),
          ),

          // Demo password reminder
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.grey[100],
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.info_outline_rounded, size: 16, color: AppColors.textSecondary),
                SizedBox(width: 8),
                Text(
                  'Default demo password for seeded accounts: Password123!',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
