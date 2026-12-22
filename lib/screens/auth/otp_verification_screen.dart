import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/utils/validators.dart';
import '../../models/signup_session.dart';
import '../../services/auth_service.dart';
import '../../widgets/custom_text_field.dart';
import '../../widgets/primary_button.dart';
import 'set_password_screen.dart';

class OtpVerificationScreen extends StatefulWidget {
  final SignupSession session;
  final AuthService? authService;

  const OtpVerificationScreen({
    super.key,
    required this.session,
    this.authService,
  });

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  late final AuthService _authService;
  late SignupSession _currentSession;
  late String _activeSessionToken;

  bool _isLoading = false;
  bool _isResending = false;
  String? _errorMessage;

  // Resend cooldown timer (60s)
  int _resendCooldown = 60;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _currentSession = widget.session;
    _activeSessionToken = widget.session.sessionToken;
    _authService = widget.authService ?? AuthService();
    _startCooldownTimer();
  }

  void _startCooldownTimer() {
    _timer?.cancel();
    if (!mounted) return;
    setState(() => _resendCooldown = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown > 0) {
        setState(() => _resendCooldown--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _handleVerifyOtp() async {
    if (_isLoading || _isResending) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final enrollmentToken = await _authService.verifyOtp(
        sessionToken: _activeSessionToken,
        otp: _otpController.text,
      );

      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => SetPasswordScreen(
            enrollmentToken: enrollmentToken,
            session: _currentSession,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleResendOtp() async {
    if (_isLoading || _isResending || _resendCooldown > 0) return;

    setState(() {
      _isResending = true;
      _errorMessage = null;
    });

    try {
      final res = await _authService.verifySignup(
        role: _currentSession.role,
        registerNo: _currentSession.registerNo,
        name: _currentSession.submittedName,
      );

      final status = res['status'] as String?;
      final newSession = res['session'] as SignupSession?;

      if (status != 'otp_ready' || newSession == null) {
        throw Exception(
          res['message']?.toString() ?? 'Unable to resend verification code.',
        );
      }

      if (!mounted) return;

      setState(() {
        _currentSession = newSession;
        _activeSessionToken = newSession.sessionToken;
      });

      _startCooldownTimer();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new verification code has been dispatched.'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isResending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Enter Code'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                const Text(
                  'Verify Your Email',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'We sent a 6-digit verification code to your registered institutional address:\n${_currentSession.maskedEmail}',
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 28),

                if (_errorMessage != null) ...[
                  Container(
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
                  ),
                  const SizedBox(height: 20),
                ],

                CustomTextField(
                  controller: _otpController,
                  label: '6-Digit Verification Code',
                  hint: '123456',
                  keyboardType: TextInputType.number,
                  prefixIcon: const Icon(Icons.pin_outlined, color: AppColors.textMuted),
                  validator: Validators.validateOtp,
                ),
                const SizedBox(height: 28),

                PrimaryButton(
                  label: 'Verify Code',
                  isLoading: _isLoading,
                  onPressed: (_isLoading || _isResending) ? null : _handleVerifyOtp,
                ),
                const SizedBox(height: 20),

                Center(
                  child: TextButton(
                    onPressed: (_resendCooldown == 0 && !_isLoading && !_isResending)
                        ? _handleResendOtp
                        : null,
                    child: _isResending
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            _resendCooldown > 0
                                ? 'Resend Code in ${_resendCooldown}s'
                                : 'Resend Verification Code',
                            style: TextStyle(
                              color: (_resendCooldown > 0 || _isLoading)
                                  ? AppColors.textMuted
                                  : AppColors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
