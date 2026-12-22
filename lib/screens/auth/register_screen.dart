import 'package:flutter/material.dart';
import '../../core/config/dev_mode_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/user_profile.dart';
import '../../services/auth_service.dart';
import '../../services/profile_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/dev_mode_banner.dart';
import '../../widgets/primary_button.dart';
import '../student/student_dashboard.dart';
import '../alumni/alumni_dashboard.dart';
import '../onboarding/welcome_screen.dart';
import 'login_screen.dart';
import 'otp_verification_screen.dart';

enum SignupStepState {
  initial,
  loading,
  pendingAdminReview,
  emailConfirmationRequired,
  error,
}

class RegisterScreen extends StatefulWidget {
  final String selectedRole; // 'student' or 'alumni'
  final bool startInVerifiedCollegeFlow;
  final AuthService? authService;
  final ProfileService? profileService;

  const RegisterScreen({
    super.key,
    required this.selectedRole,
    this.startInVerifiedCollegeFlow = false,
    this.authService,
    this.profileService,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _openFormKey = GlobalKey<FormState>();
  final _verifiedFormKey = GlobalKey<FormState>();
  final _dummyFormKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _registerNoController = TextEditingController();
  final _emailController = TextEditingController();
  final _deptController = TextEditingController(text: 'Computer Science and Engineering');
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  late final AuthService _authService;
  late final ProfileService _profileService;

  late String _selectedRole;
  late bool _useVerifiedCollegeFlow;
  SignupStepState _state = SignupStepState.initial;
  String? _errorMessage;
  String? _infoMessage;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSubmitting = false;
  bool _isResendingConfirmation = false;
  String? _resendConfirmationFeedback;

  static const List<String> _departments = [
    'Computer Science and Engineering',
    'Information Technology',
    'Electronics and Communication',
    'Electrical and Electronics',
    'Mechanical Engineering',
    'Civil Engineering',
    'Artificial Intelligence & Data Science',
    'General',
  ];

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _profileService = widget.profileService ?? ProfileService();
    _selectedRole = (widget.selectedRole == 'alumni') ? 'alumni' : 'student';
    _useVerifiedCollegeFlow = widget.startInVerifiedCollegeFlow;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _registerNoController.dispose();
    _emailController.dispose();
    _deptController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _resetToInitialState() {
    setState(() {
      _state = SignupStepState.initial;
      _errorMessage = null;
      _infoMessage = null;
    });
  }

  void _handleBackToHome() {
    _resetToInitialState();
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (route) => false,
    );
  }

  /// Primary open registration flow: real email + password + Student/Alumni role.
  /// No OTP, no college register number, no college verification required.
  Future<void> _handleOpenRegistration() async {
    if (!_openFormKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final result = await _authService.registerWithEmail(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        role: _selectedRole,
        department: _deptController.text.trim(),
      );

      if (!mounted) return;

      final sessionActive = result['session_active'] == true;
      if (!sessionActive) {
        setState(() {
          _state = SignupStepState.emailConfirmationRequired;
          _infoMessage = result['message'] as String?;
        });
        return;
      }

      UserProfile? profile = await _profileService.getCurrentUserProfile();
      profile ??= UserProfile(
        id: result['user_id'] as String,
        registerNo: '',
        role: _selectedRole,
        fullName: _nameController.text.trim(),
        department: _deptController.text.trim().isEmpty
            ? 'General'
            : _deptController.text.trim(),
        officialEmail: _emailController.text.trim().toLowerCase(),
        verificationStatus: 'self_declared',
        isActive: true,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Welcome, ${profile.fullName}! Your ${_selectedRole == 'student' ? 'Student' : 'Alumni'} status is self-declared.',
          ),
          backgroundColor: AppColors.secondary,
        ),
      );
      _navigateToDashboard(profile);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  /// Preserved isolated legacy college-verified OTP flow.
  Future<void> _handleVerifiedCollegeSignup() async {
    if (!_verifiedFormKey.currentState!.validate()) return;

    setState(() {
      _state = SignupStepState.loading;
      _errorMessage = null;
      _infoMessage = null;
    });

    try {
      final res = await _authService.verifySignup(
        role: _selectedRole,
        registerNo: _registerNoController.text.trim(),
        name: _nameController.text.trim(),
        preferredChannel: 'email',
      );

      final status = res['status'] as String;
      if (!mounted) return;

      if (status == 'otp_ready') {
        final session = res['session'];
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => OtpVerificationScreen(session: session),
          ),
        );
        setState(() => _state = SignupStepState.initial);
      } else if (status == 'pending_admin_review') {
        setState(() {
          _state = SignupStepState.pendingAdminReview;
          _infoMessage = res['message'] as String? ??
              'Your registration request has been submitted for administrator review.';
        });
      } else if (status == 'name_mismatch') {
        setState(() {
          _state = SignupStepState.error;
          _errorMessage = res['message'] as String? ??
              'The submitted name does not match official college records for this register number.';
        });
      } else if (status == 'already_registered') {
        setState(() {
          _state = SignupStepState.error;
          _errorMessage = res['message'] as String? ??
              'This Register Number is already registered. Please log in or reset your password.';
        });
      } else {
        setState(() {
          _state = SignupStepState.error;
          _errorMessage = res['message'] as String? ?? 'Unexpected verification state: $status';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = SignupStepState.error;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  /// Optional local development/testing mode only.
  Future<void> _handleDummyRegistration() async {
    if (!_dummyFormKey.currentState!.validate()) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final account = await _authService.registerDummy(
        role: _selectedRole,
        registerNo: _registerNoController.text.trim(),
        name: _nameController.text.trim(),
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
        department: _deptController.text.trim().isEmpty ? null : _deptController.text.trim(),
      );

      final profile = await _profileService.getCurrentUserProfile() ?? account.toUserProfile();
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Development Registration successful! Welcome, ${account.fullName}.'),
          backgroundColor: AppColors.secondary,
        ),
      );
      _navigateToDashboard(profile);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _navigateToDashboard(UserProfile profile) {
    if (profile.isStudent) {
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

  @override
  Widget build(BuildContext context) {
    final isStudent = _selectedRole == 'student';
    final roleTitle = isStudent ? 'Student' : 'Alumni';

    String title;
    if (DevModeConfig.isDummyAuthMode) {
      title = 'Dev $roleTitle Registration';
    } else if (_useVerifiedCollegeFlow) {
      title = 'Verified College Registration';
    } else {
      title = 'Create Account';
    }

    return PopScope(
      canPop: _state != SignupStepState.pendingAdminReview,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _state == SignupStepState.pendingAdminReview) {
          _handleBackToHome();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
          leading: _state == SignupStepState.pendingAdminReview
              ? IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: _handleBackToHome,
                )
              : null,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: DevModeConfig.isDummyAuthMode
                ? _buildDummyRegistrationView(isStudent)
                : _state == SignupStepState.pendingAdminReview
                    ? _buildPendingAdminReviewView()
                    : _state == SignupStepState.emailConfirmationRequired
                        ? _buildEmailConfirmationNoticeView()
                        : _useVerifiedCollegeFlow
                            ? _buildVerifiedCollegeFormView(isStudent)
                            : _buildOpenRegistrationView(),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorBanner() {
    if (_errorMessage == null) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _errorMessage!,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Select Your Role',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _RoleOptionCard(
                label: 'Student',
                icon: Icons.school_outlined,
                selected: _selectedRole == 'student',
                color: AppColors.primary,
                onTap: () => setState(() => _selectedRole = 'student'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _RoleOptionCard(
                label: 'Alumni',
                icon: Icons.workspace_premium_outlined,
                selected: _selectedRole == 'alumni',
                color: AppColors.secondary,
                onTap: () => setState(() => _selectedRole = 'alumni'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildOpenRegistrationView() {
    return Form(
      key: _openFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Join Sara Universe',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          const Text(
            'Register with your email address to discover peers, connect with mentors, and chat in real time.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 16),

          // Clear self-declared notice required by specification
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF59E0B).withValues(alpha: 0.45)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded, color: Color(0xFFB45309), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Student / Alumni status in open registration is self-declared and not college-verified. Admin privileges cannot be selected during registration.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF92400E), height: 1.35),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _buildErrorBanner(),
          _buildRoleSelector(),
          const SizedBox(height: 18),

          CustomTextField(
            controller: _nameController,
            label: 'Full Name',
            hint: 'e.g. Arun Kumar',
            textCapitalization: TextCapitalization.words,
            prefixIcon: const Icon(Icons.person_outline, color: AppColors.textMuted),
            validator: Validators.validateName,
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'you@example.com',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined, color: AppColors.textMuted),
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 16),

          DropdownButtonFormField<String>(
            initialValue: _departments.contains(_deptController.text)
                ? _deptController.text
                : _departments.first,
            decoration: const InputDecoration(
              labelText: 'Department (optional)',
              prefixIcon: Icon(Icons.apartment_outlined, color: AppColors.textMuted),
            ),
            isExpanded: true,
            items: _departments
                .map((d) => DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis)))
                .toList(),
            onChanged: (val) {
              if (val != null) _deptController.text = val;
            },
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _passwordController,
            label: 'Password',
            hint: 'Minimum 8 characters',
            obscureText: _obscurePassword,
            prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textMuted),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.textMuted,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: Validators.validatePassword,
          ),
          const SizedBox(height: 16),

          CustomTextField(
            controller: _confirmPasswordController,
            label: 'Confirm Password',
            hint: 'Re-enter password',
            obscureText: _obscureConfirmPassword,
            prefixIcon: const Icon(Icons.lock_reset_outlined, color: AppColors.textMuted),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword ? Icons.visibility_off : Icons.visibility,
                color: AppColors.textMuted,
              ),
              onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please confirm your password.';
              if (val != _passwordController.text) return 'Passwords do not match.';
              return null;
            },
          ),
          const SizedBox(height: 26),

          PrimaryButton(
            label: _selectedRole == 'student'
                ? 'Create Student Account'
                : 'Create Alumni Account',
            isLoading: _isSubmitting,
            icon: Icons.person_add_alt_1_rounded,
            onPressed: _handleOpenRegistration,
          ),
          const SizedBox(height: 16),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('Already have an account? ', style: TextStyle(color: AppColors.textSecondary)),
              TextButton(
                onPressed: () {
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  );
                },
                child: const Text('Log in'),
              ),
            ],
          ),
          const Divider(height: 24),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _useVerifiedCollegeFlow = true;
                _errorMessage = null;
              });
            },
            icon: const Icon(Icons.verified_user_outlined, size: 18),
            label: const Text('Have a college register number? Use Verified Signup'),
          ),
        ],
      ),
    );
  }

  Widget _buildDummyRegistrationView(bool isStudent) {
    return Form(
      key: _dummyFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const DevModeBanner(),
          const SizedBox(height: 12),
          Text(
            isStudent ? 'Student Registration (Dev Mode)' : 'Alumni Registration (Dev Mode)',
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Optional local development/testing mode. Accounts created here are stored locally only.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          _buildErrorBanner(),
          CustomTextField(
            controller: _registerNoController,
            label: isStudent ? 'Register Number' : 'Alumni Register / Roll No',
            hint: isStudent ? 'e.g. STU12345' : 'e.g. ALU12345',
            textCapitalization: TextCapitalization.characters,
            prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.textMuted),
            validator: Validators.validateRegisterNo,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _nameController,
            label: 'Full Name',
            hint: 'e.g. Sara Dev',
            textCapitalization: TextCapitalization.words,
            prefixIcon: const Icon(Icons.person_outline, color: AppColors.textMuted),
            validator: Validators.validateName,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _emailController,
            label: 'Email Address',
            hint: 'e.g. student@sara.edu',
            keyboardType: TextInputType.emailAddress,
            prefixIcon: const Icon(Icons.email_outlined, color: AppColors.textMuted),
            validator: Validators.validateEmail,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _deptController,
            label: 'Department',
            hint: 'e.g. Computer Science and Engineering',
            textCapitalization: TextCapitalization.words,
            prefixIcon: const Icon(Icons.school_outlined, color: AppColors.textMuted),
            validator: (val) => val == null || val.trim().isEmpty ? 'Department is required.' : null,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _passwordController,
            label: 'Password',
            hint: 'Minimum 8 characters',
            obscureText: _obscurePassword,
            prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textMuted),
            suffixIcon: IconButton(
              icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: Validators.validatePassword,
          ),
          const SizedBox(height: 16),
          CustomTextField(
            controller: _confirmPasswordController,
            label: 'Confirm Password',
            hint: 'Re-enter password',
            obscureText: _obscureConfirmPassword,
            prefixIcon: const Icon(Icons.lock_reset_outlined, color: AppColors.textMuted),
            suffixIcon: IconButton(
              icon: Icon(_obscureConfirmPassword ? Icons.visibility_off : Icons.visibility, color: AppColors.textMuted),
              onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
            validator: (val) {
              if (val == null || val.isEmpty) return 'Please confirm your password.';
              if (val != _passwordController.text) return 'Passwords do not match.';
              return null;
            },
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: isStudent ? 'Register as Student' : 'Register as Alumni',
            isLoading: _isSubmitting,
            icon: Icons.check_circle_outline,
            onPressed: _handleDummyRegistration,
          ),
        ],
      ),
    );
  }

  /// Preserved isolated institutional OTP verification form.
  Widget _buildVerifiedCollegeFormView(bool isStudent) {
    return Form(
      key: _verifiedFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          const Text(
            'Verified College Identity',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Enter your official college records. A verification OTP will be sent to your registered institutional contact.',
            style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 24),
          _buildErrorBanner(),
          _buildRoleSelector(),
          const SizedBox(height: 18),
          CustomTextField(
            controller: _registerNoController,
            label: isStudent ? 'Register Number' : 'Alumni Register / Roll No',
            hint: isStudent ? 'e.g. SYNTH_STU_001' : 'e.g. SYNTH_ALU_001',
            textCapitalization: TextCapitalization.characters,
            prefixIcon: const Icon(Icons.badge_outlined, color: AppColors.textMuted),
            validator: Validators.validateRegisterNo,
          ),
          const SizedBox(height: 20),
          CustomTextField(
            controller: _nameController,
            label: 'Full Name (as per college records)',
            hint: 'e.g. Arun Kumar',
            textCapitalization: TextCapitalization.words,
            prefixIcon: const Icon(Icons.person_outline, color: AppColors.textMuted),
            validator: Validators.validateName,
          ),
          const SizedBox(height: 28),
          PrimaryButton(
            label: 'Request Verification Code',
            isLoading: _state == SignupStepState.loading,
            icon: Icons.send_rounded,
            onPressed: _handleVerifiedCollegeSignup,
          ),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _useVerifiedCollegeFlow = false;
                _errorMessage = null;
              });
            },
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Use Open Email Registration (No OTP)'),
          ),
        ],
      ),
    );
  }

  Future<void> _handleResendConfirmation() async {
    setState(() {
      _isResendingConfirmation = true;
      _resendConfirmationFeedback = null;
    });
    try {
      await _authService.resendConfirmationEmail(_emailController.text.trim());
      if (!mounted) return;
      setState(() {
        _resendConfirmationFeedback =
            'Confirmation email resent to ${_emailController.text.trim().toLowerCase()}. Check your inbox and spam folder.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _resendConfirmationFeedback = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isResendingConfirmation = false);
    }
  }

  Widget _buildEmailConfirmationNoticeView() {
    final registeredEmail = _emailController.text.trim().toLowerCase();
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 36),
        Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mark_email_read_outlined, color: AppColors.primary, size: 64),
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Confirm Your Email',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          _infoMessage ??
              'We sent a confirmation link to ${registeredEmail.isNotEmpty ? registeredEmail : "your email address"}. '
                  'Open the email on this device and tap the link to activate your account.',
          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        PrimaryButton(
          label: 'Go to Log In',
          onPressed: () {
            Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginScreen()),
              (route) => false,
            );
          },
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _isResendingConfirmation ? null : _handleResendConfirmation,
          icon: _isResendingConfirmation
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded, size: 18),
          label: Text(
            _isResendingConfirmation ? 'Sending...' : 'Resend Confirmation Email',
          ),
        ),
        if (_resendConfirmationFeedback != null) ...[
          const SizedBox(height: 12),
          Text(
            _resendConfirmationFeedback!,
            style: const TextStyle(fontSize: 13, color: AppColors.secondary),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  Widget _buildPendingAdminReviewView() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const SizedBox(height: 40),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.accent.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.hourglass_top_rounded, color: AppColors.accent, size: 64),
        ),
        const SizedBox(height: 24),
        const Text(
          'Pending Administrator Review',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          _infoMessage ??
              'Your register number was not found in active pre-enrolled records. Your request has been queued for verification by the college administration.',
          style: const TextStyle(fontSize: 15, color: AppColors.textSecondary, height: 1.5),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 36),
        OutlinedButton(
          onPressed: _handleBackToHome,
          child: const Text('Back to Home'),
        ),
      ],
    );
  }
}

class _RoleOptionCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _RoleOptionCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? color.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? color : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: selected ? color : AppColors.textMuted),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: selected ? color : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
