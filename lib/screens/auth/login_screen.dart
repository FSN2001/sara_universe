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
import '../admin/admin_dashboard.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  final AuthService? authService;
  final ProfileService? profileService;

  const LoginScreen({
    super.key,
    this.authService,
    this.profileService,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  late final AuthService _authService;
  late final ProfileService _profileService;

  bool _isLoading = false;
  bool _obscurePassword = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _authService = widget.authService ?? AuthService();
    _profileService = widget.profileService ?? ProfileService();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _authService.signInWithEmail(
        email: _emailController.text,
        password: _passwordController.text,
      );

      final profile = await _profileService.getCurrentUserProfile();
      if (!mounted) return;

      if (profile != null) {
        if (!profile.isActive) {
          await _authService.signOut();
          if (!mounted) return;
          setState(() {
            _errorMessage = 'Your account has been disabled. Please contact an administrator.';
          });
          return;
        }
        _navigateToDashboard(profile);
      } else {
        setState(() {
          _errorMessage = 'Profile record not found. Please register or contact administrator.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        final err = e.toString().replaceFirst('Exception: ', '');
        _errorMessage = err.contains('Invalid login credentials')
            ? 'Invalid email address or password.'
            : err;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToDashboard(UserProfile profile) {
    // Only trusted administrators (app_metadata.is_admin == true in cloud mode)
    // may enter the Admin Dashboard. bootstrap_admin.sql grants is_admin in
    // auth.users.raw_app_meta_data without altering profiles.role.
    if (_authService.isAdmin) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const AdminDashboard()),
        (route) => false,
      );
    } else if (profile.isAlumni) {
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

  void _quickFill(String identifier) {
    setState(() {
      _emailController.text = identifier;
      _passwordController.text = 'Password123!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Log In'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const DevModeBanner(),
                const SizedBox(height: 12),
                const Text(
                  'Welcome Back',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  DevModeConfig.isDummyAuthMode
                      ? 'Sign in using your Register Number or Email Address and Password.'
                      : 'Sign in with your email address and password.',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (DevModeConfig.isDummyAuthMode) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const Text(
                        'Quick Demo:',
                        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ActionChip(
                                label: const Text('Student: DEMO_STU_001', style: TextStyle(fontSize: 11)),
                                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                                onPressed: () => _quickFill('DEMO_STU_001'),
                              ),
                              const SizedBox(width: 6),
                              ActionChip(
                                label: const Text('Alumni: DEMO_ALU_001', style: TextStyle(fontSize: 11)),
                                backgroundColor: AppColors.secondary.withValues(alpha: 0.1),
                                onPressed: () => _quickFill('DEMO_ALU_001'),
                              ),
                              const SizedBox(width: 6),
                              ActionChip(
                                label: const Text('Admin: DEMO_ADMIN_001', style: TextStyle(fontSize: 11)),
                                backgroundColor: AppColors.accent.withValues(alpha: 0.15),
                                onPressed: () => _quickFill('DEMO_ADMIN_001'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                if (_errorMessage != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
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
                  ),
                  const SizedBox(height: 20),
                ],

                CustomTextField(
                  controller: _emailController,
                  label: DevModeConfig.isDummyAuthMode
                      ? 'Register Number or Email'
                      : 'Email Address',
                  hint: DevModeConfig.isDummyAuthMode
                      ? 'e.g. STU12345 or user@sara.edu'
                      : 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icon(
                    DevModeConfig.isDummyAuthMode
                        ? Icons.person_outline
                        : Icons.email_outlined,
                    color: AppColors.textMuted,
                  ),
                  validator: (val) {
                    if (DevModeConfig.isDummyAuthMode) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Register Number or Email is required.';
                      }
                      return null;
                    }
                    return Validators.validateEmail(val);
                  },
                ),
                const SizedBox(height: 20),

                CustomTextField(
                  controller: _passwordController,
                  label: 'Password',
                  hint: '••••••••',
                  obscureText: _obscurePassword,
                  prefixIcon: const Icon(Icons.lock_outline, color: AppColors.textMuted),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: AppColors.textMuted,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                  validator: (val) {
                    if (val == null || val.isEmpty) return 'Password is required.';
                    return null;
                  },
                ),
                const SizedBox(height: 12),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                      );
                    },
                    child: const Text('Forgot Password?'),
                  ),
                ),
                const SizedBox(height: 24),

                PrimaryButton(
                  label: 'Sign In',
                  isLoading: _isLoading,
                  onPressed: _handleLogin,
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'New to Sara Universe? ',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(selectedRole: 'student'),
                          ),
                        );
                      },
                      child: const Text('Create account'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
