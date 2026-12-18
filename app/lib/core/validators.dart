/// Form checks for sign-up and log-in (AM-01, AM-03). Each returns an error message or null.
class Validators {
  static final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  static String? email(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Enter your email address.';
    if (!_email.hasMatch(v)) return 'Enter a valid email address, like name@example.com.';
    return null;
  }

  /// At least 8 characters with a letter and a number, so "123" is too weak and "Test@12345" is fine.
  static String? newPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Enter a password.';
    if (v.length < 8 || !RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) {
      return 'Password is too weak: use at least 8 characters with a letter and a number.';
    }
    return null;
  }

  static String? loginPassword(String? value) => (value ?? '').isEmpty ? 'Enter your password.' : null;
}
