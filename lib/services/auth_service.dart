import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/dev_mode_config.dart';
import '../models/dummy_account.dart';
import '../models/signup_session.dart';
import 'dummy_auth_repository.dart';

/// Service handling the SaraLink authentication flow and interaction with
/// the existing Edge Functions ('verify-signup', 'verify-otp', 'complete-signup').
class AuthService {
  final SupabaseClient? _supabase;
  final DummyAuthRepository? _dummyRepo;

  AuthService({
    SupabaseClient? client,
    DummyAuthRepository? dummyRepo,
  })  : _supabase = client,
        // ignore: prefer_initializing_formals
        _dummyRepo = dummyRepo;

  SupabaseClient get _client => _supabase ?? Supabase.instance.client;
  DummyAuthRepository get _dummy => _dummyRepo ?? DummyAuthRepository.instance;

  User? get currentUser {
    if (DevModeConfig.isDummyAuthMode) {
      final active = _dummy.cachedActiveAccount;
      if (active != null) {
        return User(
          id: active.id,
          appMetadata: {'role': active.role, 'is_admin': active.isAdmin},
          userMetadata: {'full_name': active.fullName},
          aud: 'authenticated',
          email: active.email,
          createdAt: active.createdAt.toIso8601String(),
        );
      }
      return null;
    }
    return _client.auth.currentUser;
  }

  Session? get currentSession {
    if (DevModeConfig.isDummyAuthMode) {
      final active = _dummy.cachedActiveAccount;
      if (active != null) {
        return Session(
          accessToken: 'dummy-token-${active.id}',
          tokenType: 'bearer',
          user: currentUser!,
        );
      }
      return null;
    }
    return _client.auth.currentSession;
  }

  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;

  bool get isAdmin {
    final user = currentUser;
    if (user == null) return false;
    final meta = user.appMetadata;
    return meta['is_admin'] == true;
  }

  bool get isAuthenticated => currentUser != null;

  /// Exact Android deep-link URL for email confirmation callbacks.
  /// Must match AndroidManifest.xml `<data android:scheme="io.supabase.saralink" android:host="auth-callback" />`
  /// and Supabase Dashboard -> Authentication -> URL Configuration -> Redirect URLs.
  static const String defaultEmailConfirmRedirectUrl =
      'io.supabase.saralink://auth-callback';

  static bool _awaitingEmailConfirmation = false;

  static void markAwaitingEmailConfirmation() {
    _awaitingEmailConfirmation = true;
  }

  static bool consumeAwaitingEmailConfirmation() {
    final wasWaiting = _awaitingEmailConfirmation;
    _awaitingEmailConfirmation = false;
    return wasWaiting;
  }

  /// Parses an incoming auth callback deep link (both query & fragment params)
  /// into a structured result without throwing.
  static AuthCallbackResult parseAuthCallbackUri(Uri uri) {
    final params = <String, String>{...uri.queryParameters};
    if (uri.fragment.isNotEmpty) {
      try {
        params.addAll(Uri.splitQueryString(uri.fragment));
      } catch (_) {
        // Ignore malformed fragments
      }
    }

    final error = params['error'];
    final errorCode = params['error_code'];
    final errorDescription = params['error_description'];
    final isResetPassword = uri.host == 'reset-password' || params['type'] == 'recovery';

    if (error != null || errorCode != null) {
      final combined = '${errorCode ?? ''} ${error ?? ''} ${errorDescription ?? ''}'.toLowerCase();
      final kind = (combined.contains('expired') || combined.contains('otp_expired'))
          ? AuthCallbackKind.expired
          : (combined.contains('already') || combined.contains('used') || combined.contains('confirmed'))
              ? AuthCallbackKind.alreadyUsed
              : AuthCallbackKind.invalid;
      return AuthCallbackResult(
        kind: kind,
        isPasswordRecovery: isResetPassword,
        errorMessage: mapAuthCallbackError(
          errorDescription ?? errorCode ?? error ?? 'Invalid confirmation link.',
        ),
      );
    }

    if (isResetPassword) {
      return const AuthCallbackResult(
        kind: AuthCallbackKind.success,
        isPasswordRecovery: true,
      );
    }

    final hasCode = (params['code']?.isNotEmpty ?? false);
    final hasToken = (params['access_token']?.isNotEmpty ?? false);
    if (uri.scheme == 'io.supabase.saralink' &&
        uri.host == 'auth-callback' &&
        (hasCode || hasToken)) {
      return const AuthCallbackResult(
        kind: AuthCallbackKind.success,
        isPasswordRecovery: false,
      );
    }

    if (uri.scheme == 'io.supabase.saralink' && uri.host == 'auth-callback') {
      return const AuthCallbackResult(
        kind: AuthCallbackKind.invalid,
        errorMessage:
            'This confirmation link is incomplete or invalid. Please request a new confirmation email.',
      );
    }

    return const AuthCallbackResult(kind: AuthCallbackKind.ignored);
  }

  /// Maps raw Supabase auth callback errors (expired, invalid, already used)
  /// to clear user-facing guidance.
  static String mapAuthCallbackError(Object error) {
    final raw = error
        .toString()
        .replaceFirst('AuthException(message: ', '')
        .replaceFirst('Exception: ', '')
        .replaceAll('+', ' ');
    final lower = raw.toLowerCase();

    if (lower.contains('already confirmed') ||
        lower.contains('already verified') ||
        lower.contains('already used')) {
      return 'This confirmation link has already been used. Your email may already be verified — please try logging in.';
    }
    if (lower.contains('otp_expired') ||
        lower.contains('expired') ||
        lower.contains('invalid or has expired')) {
      return 'This confirmation link is invalid, expired, or has already been used. '
          'If you already confirmed your email, log in below. Otherwise, request a new confirmation email.';
    }
    if (lower.contains('pkce') || lower.contains('code verifier')) {
      return 'This confirmation link was opened on a different device or browser than where you signed up. '
          'Try logging in with your email and password, or request a new confirmation email on this device.';
    }
    if (lower.contains('access_denied') || lower.contains('invalid')) {
      return 'This confirmation link is invalid or could not be verified. Please request a new confirmation email.';
    }
    return raw.trim().isEmpty
        ? 'Could not verify your email confirmation link. Please try logging in or request a new link.'
        : raw.trim();
  }

  /// Refreshes and verifies the active session after an email confirmation callback,
  /// and ensures the user's open-registration profile exists idempotently.
  Future<Session?> refreshAndVerifySession() async {
    Session? session = _client.auth.currentSession;
    try {
      final refreshed = await _client.auth.refreshSession();
      session = refreshed.session ?? session;
    } catch (_) {
      // Keep current session if offline right after token exchange
    }

    final user = session?.user ?? _client.auth.currentUser;
    if (user == null) {
      return null;
    }

    final meta = user.userMetadata ?? {};
    final signupSource = meta['signup_source']?.toString() ?? '';
    if (signupSource == 'open_registration') {
      final role = (meta['role']?.toString() ?? 'student').toLowerCase();
      final safeRole = (role == 'alumni') ? 'alumni' : 'student';
      final fullName = (meta['full_name']?.toString().trim().isNotEmpty == true)
          ? meta['full_name'].toString().trim()
          : (user.email?.split('@').first ?? 'Sara Member');
      final dept = (meta['department']?.toString().trim().isNotEmpty == true)
          ? meta['department'].toString().trim()
          : 'General';

      try {
        await _client.rpc('provision_own_profile', params: {
          'p_full_name': fullName,
          'p_role': safeRole,
          'p_department': dept,
        });
      } catch (_) {
        // Profile already created by DB trigger or fallback handled on dashboard load
      }
    }

    return session;
  }

  /// Resends the signup email confirmation link using the exact app deep link.
  Future<void> resendConfirmationEmail(
    String email, {
    String emailRedirectTo = defaultEmailConfirmRedirectUrl,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty || !cleanEmail.contains('@')) {
      throw Exception('Please enter a valid email address.');
    }
    try {
      await _client.auth.resend(
        type: OtpType.signup,
        email: cleanEmail,
        emailRedirectTo: emailRedirectTo,
      );
      markAwaitingEmailConfirmation();
    } on AuthException catch (e) {
      final lower = e.message.toLowerCase();
      if (lower.contains('rate limit') || lower.contains('security purposes')) {
        throw Exception('Please wait a moment before requesting another confirmation email.');
      }
      throw Exception(e.message);
    }
  }

  /// Open cloud email/password registration (no OTP, no college verification).
  /// Allows only 'student' or 'alumni' roles — NEVER 'admin'.
  /// Uses [defaultEmailConfirmRedirectUrl] when Supabase email confirmation is enabled.
  /// Returns a map with:
  /// - `session_active`: bool (true when signed in immediately without email confirmation)
  /// - `user_id`: String
  /// - `message`: String (user-facing notice)
  Future<Map<String, dynamic>> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    required String role,
    String department = 'General',
    String emailRedirectTo = defaultEmailConfirmRedirectUrl,
  }) async {
    final normalizedRole = role.trim().toLowerCase();
    if (normalizedRole != 'student' && normalizedRole != 'alumni') {
      throw Exception('Only Student or Alumni accounts can be registered.');
    }
    final cleanName = fullName.trim();
    if (cleanName.length < 2) {
      throw Exception('Full name must be at least 2 characters.');
    }
    if (password.length < 8) {
      throw Exception('Password must be at least 8 characters long.');
    }
    final cleanDept = department.trim().isEmpty ? 'General' : department.trim();

    final AuthResponse response;
    try {
      response = await _client.auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        emailRedirectTo: emailRedirectTo,
        data: {
          'full_name': cleanName,
          'role': normalizedRole,
          'department': cleanDept,
          'signup_source': 'open_registration',
        },
      );
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('already registered') || msg.contains('already exists')) {
        throw Exception('An account with this email already exists. Please log in instead.');
      }
      if (msg.contains('password')) {
        throw Exception('Password does not meet security requirements (minimum 8 characters).');
      }
      if (msg.contains('rate limit')) {
        throw Exception('Too many registration attempts. Please wait a moment and try again.');
      }
      throw Exception(e.message);
    }

    final user = response.user;
    if (user == null) {
      throw Exception('Registration could not be completed. Please try again.');
    }

    final hasSession = response.session != null;
    if (hasSession) {
      // Idempotent fallback if database trigger was not yet deployed on auth.users
      try {
        await _client.rpc('provision_own_profile', params: {
          'p_full_name': cleanName,
          'p_role': normalizedRole,
          'p_department': cleanDept,
        });
      } catch (_) {
        // Fallback direct insert allowed by strict self-declared RLS policy
        try {
          await _client.from('profiles').upsert({
            'id': user.id,
            'role': normalizedRole,
            'full_name': cleanName,
            'department': cleanDept,
            'official_email': email.trim().toLowerCase(),
            'verification_status': 'self_declared',
            'is_active': true,
          }, onConflict: 'id', ignoreDuplicates: true);
        } catch (_) {
          // Profile may already exist via DB trigger
        }
      }
    } else {
      markAwaitingEmailConfirmation();
    }

    return {
      'session_active': hasSession,
      'user_id': user.id,
      'role': normalizedRole,
      'email': email.trim().toLowerCase(),
      'redirect_url': emailRedirectTo,
      'message': hasSession
          ? 'Account created! Your $normalizedRole status is self-declared and not college-verified.'
          : 'We sent a confirmation link to ${email.trim().toLowerCase()}. Open the email on this device and tap the link to activate your account.',
    };
  }

  /// Registers a temporary Student or Alumni account without verification or OTP.
  Future<DummyAccount> registerDummy({
    required String role,
    required String registerNo,
    String? name,
    String? fullName,
    required String email,
    required String password,
    String? department,
  }) async {
    final effectiveName = (fullName ?? name ?? '').trim();
    return await _dummy.register(
      role: role,
      registerNo: registerNo,
      name: effectiveName,
      fullName: effectiveName,
      email: email,
      password: password,
      department: department,
    );
  }

  /// Signs in using either Register Number OR Email and Password.
  Future<AuthResponse> signInWithIdentifier({
    required String identifier,
    required String password,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      final account = await _dummy.login(
        identifier: identifier,
        password: password,
      );
      final user = User(
        id: account.id,
        appMetadata: {'role': account.role, 'is_admin': account.isAdmin},
        userMetadata: {'full_name': account.fullName},
        aud: 'authenticated',
        email: account.email,
        createdAt: account.createdAt.toIso8601String(),
      );
      final session = Session(
        accessToken: 'dummy-token-${account.id}',
        tokenType: 'bearer',
        user: user,
      );
      return AuthResponse(session: session, user: user);
    }
    return await signInWithEmail(email: identifier, password: password);
  }

  /// Switches the active development account session.
  Future<void> switchAccount(String accountId) async {
    if (DevModeConfig.isDummyAuthMode) {
      await _dummy.switchAccount(accountId);
    }
  }

  /// Returns all local development demo accounts.
  Future<List<DummyAccount>> getAllDemoAccounts() async {
    if (DevModeConfig.isDummyAuthMode) {
      return await _dummy.getAllAccounts();
    }
    return [];
  }

  /// Calls the 'verify-signup' Edge Function.
  /// Returns a map with either:
  /// - status == 'otp_ready' & session object
  /// - status == 'pending_admin_review'
  /// - status == 'name_mismatch'
  /// - status == 'already_registered'
  Future<Map<String, dynamic>> verifySignup({
    required String role,
    required String registerNo,
    required String name,
    String preferredChannel = 'email',
  }) async {
    final res = await _client.functions.invoke(
      'verify-signup',
      body: {
        'role': role,
        'register_no': registerNo.trim(),
        'name': name.trim(),
        'preferred_channel': preferredChannel,
      },
    );

    if (res.status >= 400) {
      final data = res.data;
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Verification request failed (${res.status}).';
      throw Exception(msg);
    }

    final data = res.data as Map<String, dynamic>;
    final status = data['status'] as String? ?? 'error';

    if (status == 'otp_ready') {
      final session = SignupSession.fromJson(
        role: role,
        registerNo: registerNo.trim().toUpperCase(),
        submittedName: name.trim(),
        json: data,
      );
      return {'status': status, 'session': session};
    }

    return {
      'status': status,
      'message': data['message'] ?? 'Status: $status',
    };
  }

  /// Calls the 'verify-otp' Edge Function.
  /// Returns the single-use enrollment token.
  Future<String> verifyOtp({
    required String sessionToken,
    required String otp,
  }) async {
    final res = await _client.functions.invoke(
      'verify-otp',
      body: {
        'session_token': sessionToken,
        'otp': otp.trim(),
      },
    );

    final data = res.data;
    if (res.status >= 400 || (data is Map && data['success'] != true)) {
      final errorMsg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Invalid verification code.';
      final attemptsLeft = (data is Map && data['attempts_left'] != null)
          ? data['attempts_left'] as int
          : null;
      final isLocked = (data is Map && data['is_locked'] == true);

      if (isLocked) {
        throw Exception('Maximum attempts exceeded. This session is locked.');
      }
      if (attemptsLeft != null) {
        throw Exception('$errorMsg ($attemptsLeft attempts left).');
      }
      throw Exception(errorMsg);
    }

    return (data as Map)['enrollment_token'] as String;
  }

  /// Calls the 'complete-signup' Edge Function.
  /// Atomically provisions the user profile in PostgreSQL and creates Auth User.
  Future<Map<String, dynamic>> completeSignup({
    required String enrollmentToken,
    required String password,
  }) async {
    final res = await _client.functions.invoke(
      'complete-signup',
      body: {
        'enrollment_token': enrollmentToken,
        'password': password,
      },
    );

    if (res.status >= 400) {
      final data = res.data;
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Failed to complete registration.';
      throw Exception(msg);
    }

    return res.data as Map<String, dynamic>;
  }

  /// Signs in user with email and password (or register number in optional dev dummy mode).
  Future<AuthResponse> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (DevModeConfig.isDummyAuthMode) {
      return await signInWithIdentifier(identifier: email, password: password);
    }
    try {
      return await _client.auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on AuthException catch (e) {
      final msg = e.message.toLowerCase();
      if (msg.contains('invalid login credentials')) {
        throw Exception('Invalid email address or password.');
      }
      if (msg.contains('email not confirmed')) {
        throw Exception(
          'Your email address is not confirmed yet. Please open the confirmation email in your inbox and tap the link to activate your account.',
        );
      }
      if (msg.contains('banned') || msg.contains('disabled')) {
        throw Exception('This account has been disabled. Please contact an administrator.');
      }
      throw Exception(e.message);
    }
  }

  /// Default mobile deep-link URL for password recovery
  static const String defaultResetPasswordRedirectUrl =
      'io.supabase.saralink://reset-password';

  /// Requests a password reset link to institutional email.
  /// Configures the recovery redirect deep link for the Flutter client.
  Future<void> sendPasswordResetEmail(
    String email, {
    String redirectTo = defaultResetPasswordRedirectUrl,
  }) async {
    await _client.auth.resetPasswordForEmail(
      email.trim(),
      redirectTo: redirectTo,
    );
  }

  /// Updates the current user password following recovery session verification.
  Future<UserResponse> updateUserPassword(String newPassword) async {
    return await _client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  /// Signs out of the current session.
  Future<void> signOut() async {
    if (DevModeConfig.isDummyAuthMode) {
      await _dummy.logout();
      return;
    }
    try {
      await _client.auth.signOut();
    } catch (_) {
      // Ignored if local or no Supabase session active
    }
  }
}

enum AuthCallbackKind {
  success,
  expired,
  invalid,
  alreadyUsed,
  ignored,
}

class AuthCallbackResult {
  final AuthCallbackKind kind;
  final bool isPasswordRecovery;
  final String? errorMessage;

  const AuthCallbackResult({
    required this.kind,
    this.isPasswordRecovery = false,
    this.errorMessage,
  });

  bool get isSuccess => kind == AuthCallbackKind.success;
  bool get isError =>
      kind == AuthCallbackKind.expired ||
      kind == AuthCallbackKind.invalid ||
      kind == AuthCallbackKind.alreadyUsed;
}
