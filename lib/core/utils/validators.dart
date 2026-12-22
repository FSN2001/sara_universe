class Validators {
  static String? validateRegisterNo(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Register number is required.';
    }
    if (value.trim().length < 3) {
      return 'Register number must be at least 3 characters.';
    }
    return null;
  }

  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Full name is required.';
    }
    if (value.trim().length < 2) {
      return 'Full name must be at least 2 characters.';
    }
    return null;
  }

  static String? validateOtp(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Verification code is required.';
    }
    final trimmed = value.trim();
    if (trimmed.length != 6 || !RegExp(r'^[0-9]{6}$').hasMatch(trimmed)) {
      return 'Code must be exactly 6 numeric digits.';
    }
    return null;
  }

  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }
    if (value.length < 8) {
      return 'Password must be at least 8 characters long.';
    }
    return null;
  }

  static String? validateEmail(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Official email is required.';
    }
    final trimmed = value.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(trimmed)) {
      return 'Enter a valid email address.';
    }
    return null;
  }
}
