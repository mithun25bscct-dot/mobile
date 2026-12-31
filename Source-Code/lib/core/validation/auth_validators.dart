/// Pure-Dart input validators for offline & online authentication forms.
abstract final class AuthValidators {
  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );
  static final RegExp _usernameRegex = RegExp(r'^[a-zA-Z0-9._-]{3,24}$');
  static final RegExp _hasLetterRegex = RegExp(r'[a-zA-Z]');
  static final RegExp _hasDigitRegex = RegExp(r'[0-9]');
  static final RegExp _phoneRegex = RegExp(r'^\+?[0-9\s-]{7,15}$');

  static bool isValidEmail(String value) => _emailRegex.hasMatch(value.trim());

  static bool isValidUsername(String value) => _usernameRegex.hasMatch(value.trim());

  static String? validateName(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Full name is required';
    if (trimmed.length < 2) return 'Enter at least 2 characters';
    if (trimmed.length > 50) return 'Maximum 50 characters allowed';
    return null;
  }

  static String? validateEmail(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Email is required';
    if (!isValidEmail(trimmed)) return 'Enter a valid email address';
    return null;
  }

  static String? validateUsername(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Username is required';
    if (!isValidUsername(trimmed)) {
      return '3–24 chars: letters, numbers, dot, _ or -';
    }
    return null;
  }

  static String? validateEmailOrUsername(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return 'Enter your email or username';
    if (isValidEmail(trimmed) || isValidUsername(trimmed)) {
      return null;
    }
    return 'Enter a valid email or username (3–24 chars)';
  }

  static String? validatePassword(String? value) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Password is required';
    if (raw.length < 8) return 'Password must be at least 8 characters';
    if (!_hasLetterRegex.hasMatch(raw) || !_hasDigitRegex.hasMatch(raw)) {
      return 'Include at least 1 letter and 1 number';
    }
    return null;
  }

  static String? validateConfirmPassword(String? value, String password) {
    final raw = value ?? '';
    if (raw.isEmpty) return 'Please confirm your password';
    if (raw != password) return 'Passwords do not match';
    return null;
  }

  static String? validatePhone(String? value) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) return null; // optional
    if (!_phoneRegex.hasMatch(trimmed)) return 'Enter a valid phone number';
    return null;
  }
}
