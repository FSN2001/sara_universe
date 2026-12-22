import 'package:flutter/foundation.dart';

/// Configuration controller for Optional Development / Dummy Authentication Mode.
///
/// Defaults to `false` so real Supabase cloud multi-user authentication is
/// always the standard user journey.
///
/// CRITICAL SAFETY GUARANTEE:
/// In production release builds (`kReleaseMode == true`), this mode is strictly
/// disabled and can NEVER be enabled.
class DevModeConfig {
  static bool _dummyAuthModeEnabled = false;

  /// Returns true only if the app is NOT in release mode AND dummy mode is active.
  static bool get isDummyAuthMode {
    if (kReleaseMode) {
      return false;
    }
    return _dummyAuthModeEnabled;
  }

  /// Toggles dummy auth mode for local development/testing.
  /// Has no effect in release builds.
  static void setDummyAuthMode(bool enabled) {
    if (!kReleaseMode) {
      _dummyAuthModeEnabled = enabled;
    }
  }

  /// Human-readable mode description.
  static String get modeLabel {
    return isDummyAuthMode
        ? 'DEVELOPMENT / DUMMY AUTH MODE'
        : 'PRODUCTION VERIFICATION MODE';
  }
}
