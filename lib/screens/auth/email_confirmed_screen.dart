import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';
import '../admin/admin_dashboard.dart';
import '../alumni/alumni_dashboard.dart';
import '../student/student_dashboard.dart';
import 'login_screen.dart';

/// Displays the outcome of a Supabase email confirmation deep-link callback
/// (`io.supabase.saralink://auth-callback`).
///
/// Handles:
/// - Verified session refresh, profile provisioning/loading & role routing.
/// - Expired, invalid, and already-used confirmation links with resend & login actions.
class EmailConfirmedScreen extends StatefulWidget {
  final String? initialError;
  final String? initialEmail;
  final AuthService? authService;
  final ProfileService? profileService;

  const EmailConfirmedScreen({
    super.key,
    this.initialError,
    this.initialEmail,
    this.authService,
    this.profileService,
  });

  @override
  State<EmailConfirmedScreen> createState() => _EmailConfirmedScreenState();
}

class _EmailConfirmedScreenState extends State<EmailConfirmedScreen> {
  late final AuthService _authService;
  late final ProfileService _profileService;
  late final TextEditingController _emailController;
  final _resendFormKey = GlobalKey<FormState>();

  bool _isVerifying = true;
  bool _isResending = false;
  bool _resendSent = false;
  String? _errorMessage;
  String? _resendFeedback;
  UserProfile? _verifiedProfile;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _profileService = widget.profileService ?? ProfileService();
    _emailController = TextEditingController(text: widget.initialEmail ?? '');

    if (widget.initialError != null && widget.initialError!.isNotEmpty) {
      _isVerifying = false;
      _errorMessage = widget.initialError;
    } else {
      _verifyAndLoadProfile();
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _verifyAndLoadProfile() async {
    setState(() {
      _isVerifying = true;
      _errorMessage = null;
    });

    try {
      final session = await _authService.refreshAndVerifySession();
      if (!mounted) return;

      if (session == null) {
        setState(() {
          _isVerifying = false;
          _errorMessage =
              'Could not verify an active session for this confirmation link. '
              'It may be expired, invalid, or already used. Please try logging in or request a new link.';
        });
        return;
      }

      if (session.user.emailConfirmedAt == null) {
        setState(() {
          _isVerifying = false;
          _errorMessage =
              'Your email address has not been confirmed yet. Please tap the latest confirmation link in your inbox.';
        });
        return;
      }

      final profile = await _profileService.getCurrentUserProfile();
      if (!mounted) return;

      if (profile != null && !profile.isActive) {
        await _authService.signOut();
        if (!mounted) return;
        setState(() {
          _isVerifying = false;
          _errorMessage =
              'Your account has been disabled. Please contact an administrator.';
        });
        return;
      }

      setState(() {
        _isVerifying = false;
        _verifiedProfile = profile;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isVerifying = false;
        _errorMessage = AuthService.mapAuthCallbackError(e);
      });
    }
  }

  Future<void> _handleResend() async {
    if (!_resendFormKey.currentState!.validate()) return;
    setState(() {
      _isResending = true;
      _resendSent = false;
      _resendFeedback = null;
    });

    try {
      await _authService.resendConfirmationEmail(_emailController.text.trim());
      if (!mounted) return;
      setState(() {
        _resendSent = true;
        _resendFeedback =
            'A fresh confirmation link has been sent to ${_emailController.text.trim().toLowerCase()}.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resendSent = false;
        _resendFeedback = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  void _continueToDashboard() {
    if (_authService.isAdmin) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
        (route) => false,
      );
      return;
    }

    final profile = _verifiedProfile;
    if (profile == null) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
        (route) => false,
      );
      return;
    }

    if (profile.isAlumni) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => AlumniDashboard(profile: profile)),
        (route) => false,
      );
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => StudentDashboard(profile: profile)),
        (route) => false,
      );
    }
  }

  void _goToLogin() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Email Confirmation'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: _isVerifying
              ? _buildVerifyingView()
              : (_errorMessage != null ? _buildErrorView() : _buildSuccessView()),
        ),
      ),
    );
  }

  Widget _buildVerifyingView() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 80),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 20),
          Text(
            'Verifying your email confirmation...',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildSuccessView() {
    final name = _verifiedProfile?.fullName ?? 'Member';
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 36),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.secondary.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.secondary,
              size: 64,
            ),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Email Confirmed!',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          'Welcome to Sara Universe, $name. Your email has been verified and your account is ready.',
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Continue to Dashboard',
          icon: Icons.arrow_forward_rounded,
          onPressed: _continueToDashboard,
        ),
      ],
    );
  }

  Widget _buildErrorView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.link_off_rounded,
              color: AppColors.error,
              size: 60,
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Confirmation Link Issue',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          _errorMessage!,
          style: const TextStyle(
            fontSize: 14,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Go to Log In',
          onPressed: _goToLogin,
        ),
        const Divider(height: 36),
        const Text(
          'Need a new confirmation email?',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 12),
        Form(
          key: _resendFormKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CustomTextField(
                controller: _emailController,
                label: 'Email Address',
                hint: 'you@example.com',
                keyboardType: TextInputType.emailAddress,
                prefixIcon: const Icon(Icons.email_outlined, color: AppColors.textMuted),
                validator: Validators.validateEmail,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _isResending ? null : _handleResend,
                icon: _isResending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.mark_email_unread_outlined, size: 18),
                label: Text(_isResending ? 'Sending...' : 'Resend Confirmation Email'),
              ),
              if (_resendFeedback != null) ...[
                const SizedBox(height: 12),
                Text(
                  _resendFeedback!,
                  style: TextStyle(
                    fontSize: 13,
                    color: _resendSent ? AppColors.secondary : AppColors.error,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
