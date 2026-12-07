/// Validation helpers matching Qualiflow QMS web form rules.
class FormValidators {
  FormValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[^\s@]+@[^\s@]+\.[^\s@]+$',
  );

  /// Device / Serial / Unit identifier pattern:
  /// alphanumeric, hyphens, underscores, slashes, dots; 3-64 chars.
  static final RegExp _deviceCodeRegex = RegExp(
    r'^[A-Za-z0-9][A-Za-z0-9\-_/.]{2,63}$',
  );

  static String? requiredText(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel is required';
    }
    return null;
  }

  static String? email(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!_emailRegex.hasMatch(value.trim())) {
      return 'Enter a valid email address';
    }
    return null;
  }

  static String? password(String? value, {bool required = true}) {
    final text = value ?? '';
    if (text.isEmpty) {
      return required ? 'Password is required' : null;
    }
    if (text.length < 6) {
      return 'Password must be at least 6 characters';
    }
    return null;
  }

  /// Validates Serial / Unit Number or scanned barcode identifier
  /// using the same rules applied on the web Device Inspection & IIR forms.
  static String? deviceIdentifier(String? value, {String label = 'Serial / Unit Number'}) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$label is required';
    }
    if (!_deviceCodeRegex.hasMatch(trimmed)) {
      return '$label must be 3–64 characters (letters, digits, -, _, /, .)';
    }
    return null;
  }

  static String? positiveInt(String? value, String label) {
    final parsed = int.tryParse((value ?? '').trim());
    if (parsed == null || parsed < 1) {
      return '$label must be at least 1';
    }
    return null;
  }
}
