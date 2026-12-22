import 'package:flutter/material.dart';
import '../../core/config/dev_mode_config.dart';
import '../../core/constants/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/chat_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/dev_account_switcher_modal.dart';
import '../onboarding/welcome_screen.dart';
import '../profile/edit_profile_screen.dart';

class SettingsScreen extends StatefulWidget {
  final UserProfile profile;
  final AuthService? authService;

  const SettingsScreen({
    super.key,
    required this.profile,
    this.authService,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final AuthService _authService;
  final _chatService = ChatService();
  final _profileService = ProfileService();

  // Privacy toggles
  late bool _hideRegisterNumber;
  late bool _hideEmail;

  // Notification toggles
  bool _notifyConnections = true;
  bool _notifyMessages = true;
  bool _notifyMentorship = true;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _hideRegisterNumber = widget.profile.hideRegisterNo;
    _hideEmail = !widget.profile.isEmailPublic;
  }

  void _showChangePasswordDialog() {
    final newPass = TextEditingController();
    final confirmPass = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter a new password for your Sara Universe account (minimum 8 characters).',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: newPass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password (min 8 chars)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: confirmPass,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm New Password'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (newPass.text.length < 8) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password must be at least 8 characters.')),
                );
                return;
              }
              if (newPass.text != confirmPass.text) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Passwords do not match.')),
                );
                return;
              }
              Navigator.of(ctx).pop();
              try {
                if (!DevModeConfig.isDummyAuthMode) {
                  await _authService.updateUserPassword(newPass.text);
                }
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Password updated successfully.')),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
                );
              }
            },
            child: const Text('Save Password'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBlockedUsersDialog() async {
    final blocked = await _chatService.getBlockedUsers();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: const Text('Blocked Users'),
            content: SizedBox(
              width: double.maxFinite,
              child: blocked.isEmpty
                  ? const Text('You have not blocked any users.')
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: blocked.length,
                      itemBuilder: (c, i) {
                        final u = blocked[i];
                        final uid = u['id'] as String;
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(u['full_name'] as String? ?? 'User'),
                          subtitle: Text((u['role'] as String? ?? 'member').toUpperCase()),
                          trailing: TextButton(
                            onPressed: () async {
                              await _chatService.unblockUser(uid);
                              setDialogState(() {
                                blocked.removeAt(i);
                              });
                            },
                            child: const Text('Unblock'),
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showReportHistoryDialog() async {
    final reports = await _chatService.getMyReports();
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('My Reports'),
        content: SizedBox(
          width: double.maxFinite,
          child: reports.isEmpty
              ? const Text('You have not submitted any reports.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: reports.length,
                  itemBuilder: (c, i) {
                    final r = reports[i];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(r.reason, maxLines: 2, overflow: TextOverflow.ellipsis),
                      subtitle: Text('Status: ${r.status.toUpperCase()}'),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  void _showReportUserSheet() {
    final userCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report User'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Report policy infractions directly to campus administration.',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: userCtrl,
              decoration: const InputDecoration(labelText: 'User ID or Name'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Reason for report'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () async {
              if (userCtrl.text.trim().isEmpty || reasonCtrl.text.trim().isEmpty) return;
              Navigator.of(ctx).pop();
              await _chatService.reportUser(userCtrl.text.trim(), reasonCtrl.text.trim());
              if (!mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Report submitted to administrator for safety review.')),
              );
            },
            child: const Text('Submit Report', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.school_rounded, color: AppColors.primary),
            SizedBox(width: 8),
            Text('About Sara Universe'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Sara Universe v1.0.0', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 6),
            Text(
              'A professional institutional student and alumni networking platform designed for engineering collaboration, verified mentorship, campus projects, and career referrals.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            SizedBox(height: 12),
            Text(
              'Current Mode: Local Development Multi-Account Environment. All demo accounts and data persist across reboots without requiring shared cloud servers.',
              style: TextStyle(fontSize: 12, color: AppColors.accent, fontStyle: FontStyle.italic),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Settings & Privacy'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Account Info Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                      child: Text(
                        widget.profile.fullName[0].toUpperCase(),
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.profile.fullName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                          Text('${widget.profile.role.toUpperCase()} • ${widget.profile.department}',
                              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                      tooltip: 'Edit Profile',
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => EditProfileScreen(profile: widget.profile)),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(),
                const SizedBox(height: 6),
                Text(
                  widget.profile.registerNo.isNotEmpty
                      ? 'Register Number: ${widget.profile.registerNo}'
                      : 'Status: ${widget.profile.isCollegeVerified ? "College Verified" : "Self-Declared"}',
                  style: const TextStyle(fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text('Email: ${widget.profile.officialEmail}', style: const TextStyle(fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Multi-Account Switcher Tile (Optional Dev Mode Only)
          if (DevModeConfig.isDummyAuthMode) ...[
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
              ),
              child: ListTile(
                leading: const Icon(Icons.swap_horiz_rounded, color: AppColors.accent),
                title: const Text('Switch Demo Account', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Test as Student, Alumni, or Admin without re-typing credentials'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => DevAccountSwitcherModal.show(context),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Privacy Settings Section
          const Text('Privacy & Visibility', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Keep Register Number Private'),
                  subtitle: const Text('Hide register number on your public profile cards'),
                  value: _hideRegisterNumber,
                  onChanged: (val) async {
                    setState(() => _hideRegisterNumber = val);
                    try {
                      await _profileService.updateProfile(hideRegisterNo: val);
                    } catch (_) {}
                  },
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Keep Email Private'),
                  subtitle: const Text('Hide your email address from other members'),
                  value: _hideEmail,
                  onChanged: (val) async {
                    setState(() => _hideEmail = val);
                    try {
                      await _profileService.updateProfile(isEmailPublic: !val);
                    } catch (_) {}
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Notification Preferences
          const Text('Notification Preferences', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Connection Requests'),
                  subtitle: const Text('In-app alerts for pending and accepted requests'),
                  value: _notifyConnections,
                  onChanged: (val) => setState(() => _notifyConnections = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Direct Messages'),
                  subtitle: const Text('Notifications when connections send you messages'),
                  value: _notifyMessages,
                  onChanged: (val) => setState(() => _notifyMessages = val),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: const Text('Mentorship Updates'),
                  subtitle: const Text('Alerts on mentorship inquiries and responses'),
                  value: _notifyMentorship,
                  onChanged: (val) => setState(() => _notifyMentorship = val),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Security & Safety
          const Text('Security & Moderation', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.lock_reset_rounded, color: AppColors.primary),
                  title: const Text('Change Password'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showChangePasswordDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.block_rounded, color: AppColors.error),
                  title: const Text('Blocked Users'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showBlockedUsersDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.history_rounded, color: AppColors.textSecondary),
                  title: const Text('My Report History'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showReportHistoryDialog,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.report_problem_outlined, color: AppColors.accent),
                  title: const Text('Report a User'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showReportUserSheet,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded, color: AppColors.textSecondary),
                  title: const Text('About Sara Universe'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _showAboutDialog,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Log Out
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout_rounded, color: AppColors.error),
              title: const Text('Log Out', style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
              subtitle: const Text('Sign out of your active demo session'),
              onTap: () async {
                final confirm = await showDialog<bool>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Log Out'),
                    content: const Text('Are you sure you want to log out? Your data will remain preserved locally.'),
                    actions: [
                      TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: const Text('Log Out', style: TextStyle(color: Colors.white)),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  await _authService.signOut();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
                    (route) => false,
                  );
                }
              },
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              DevModeConfig.isDummyAuthMode
                  ? 'Sara Universe v1.0.0 • Local Development Mode'
                  : 'Sara Universe v1.0.0 • Cloud Networking',
              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
