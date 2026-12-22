import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/theme/app_theme.dart';
import 'services/auth_service.dart';
import 'screens/auth/email_confirmed_screen.dart';
import 'screens/auth/reset_password_screen.dart';
import 'screens/splash/splash_screen.dart';

class SaraLinkApp extends StatefulWidget {
  final AuthService? authService;

  const SaraLinkApp({super.key, this.authService});

  @override
  State<SaraLinkApp> createState() => _SaraLinkAppState();
}

class _SaraLinkAppState extends State<SaraLinkApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  StreamSubscription<AuthState>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _listenToAuthChanges();
  }

  void _listenToAuthChanges() {
    try {
      _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen(
        (data) {
          final AuthChangeEvent event = data.event;
          if (event == AuthChangeEvent.passwordRecovery) {
            _navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => const ResetPasswordScreen(),
              ),
            );
            return;
          }

          if (event == AuthChangeEvent.signedIn &&
              data.session != null &&
              AuthService.consumeAwaitingEmailConfirmation()) {
            _navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(
                builder: (_) => EmailConfirmedScreen(
                  authService: widget.authService,
                ),
              ),
              (route) => false,
            );
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          // Handle expired, invalid, or already-used email confirmation links
          AuthService.consumeAwaitingEmailConfirmation();
          final message = AuthService.mapAuthCallbackError(error);
          _navigatorKey.currentState?.push(
            MaterialPageRoute(
              builder: (_) => EmailConfirmedScreen(
                initialError: message,
                authService: widget.authService,
              ),
            ),
          );
        },
      );
    } catch (_) {
      // Gracefully ignore in unit testing environments where Supabase is not initialized
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      title: 'Sara Universe',
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}
