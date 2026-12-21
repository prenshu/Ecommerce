class Validators {
  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? requiredField(String? value, String label) {
    if (value == null || value.trim().isEmpty) {
      return '$label is required';
    }
    return null;
  }

  static String? fullName(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Full name is required';
    if (v.length < 2) return 'Enter at least 2 characters';
    if (!RegExp(r"[A-Za-z]").hasMatch(v)) {
      return 'Name must contain letters';
    }
    return null;
  }

  static String? email(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'Email address is required';
    if (!_emailRegex.hasMatch(v)) return 'Enter a valid email address';
    return null;
  }

  static String? phone(String? value, {bool required = false}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) {
      return required ? 'Phone number is required' : null;
    }
    if (!RegExp(r'^\+?[\d\s\-\(\)]+$').hasMatch(v)) {
      return 'Only digits, spaces, +, -, and () are allowed';
    }
    final hasCountryPlus = v.startsWith('+');
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 15) {
      return 'Enter a valid 10–15 digit phone number';
    }
    if (digits.startsWith('00') || (hasCountryPlus && digits.startsWith('0'))) {
      return 'Enter a valid phone number';
    }
    if (RegExp(r'^(\d)\1+$').hasMatch(digits)) {
      return 'Enter a valid active phone number';
    }
    final last10 = digits.substring(digits.length - 10);
    if (last10 == '1234567890' ||
        last10 == '0123456789' ||
        last10 == '0987654321' ||
        last10 == '9876543210') {
      return 'Enter a valid active phone number';
    }
    return null;
  }

  static String? loginPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? strongPassword(String? value) {
    final v = value ?? '';
    if (v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) {
      return 'Include at least 1 uppercase letter';
    }
    if (!RegExp(r'[a-z]').hasMatch(v)) {
      return 'Include at least 1 lowercase letter';
    }
    if (!RegExp(r'\d').hasMatch(v)) {
      return 'Include at least 1 number';
    }
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]').hasMatch(v)) {
      return 'Include at least 1 special character';
    }
    return null;
  }

  static double passwordStrength(String value) {
    if (value.isEmpty) return 0;
    double score = 0;
    if (value.length >= 8) score += 0.25;
    if (RegExp(r'[A-Z]').hasMatch(value)) score += 0.2;
    if (RegExp(r'[a-z]').hasMatch(value)) score += 0.15;
    if (RegExp(r'\d').hasMatch(value)) score += 0.2;
    if (RegExp(r'[!@#$%^&*(),.?":{}|<>_\-]').hasMatch(value)) score += 0.2;
    return score.clamp(0.0, 1.0);
  }

  static String passwordStrengthLabel(double strength) {
    if (strength <= 0.0) return '';
    if (strength < 0.45) return 'Weak';
    if (strength < 0.75) return 'Fair';
    if (strength < 0.95) return 'Good';
    return 'Strong';
  }

  static String? confirmPassword(String? value, String password) {
    if (value == null || value.isEmpty) return 'Please confirm your password';
    if (value != password) return 'Passwords do not match';
    return null;
  }

  static String? positivePrice(String? value, {String label = 'Price'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label is required';
    final parsed = double.tryParse(v);
    if (parsed == null || parsed <= 0) {
      return '$label must be greater than 0';
    }
    return null;
  }

  static String? optionalPrice(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return null;
    final parsed = double.tryParse(v);
    if (parsed == null || parsed <= 0) {
      return 'Must be a valid positive number';
    }
    return null;
  }

  static String? nonNegativeInt(String? value, {String label = 'Stock'}) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return '$label is required';
    final parsed = int.tryParse(v);
    if (parsed == null || parsed < 0) {
      return '$label must be 0 or higher';
    }
    return null;
  }

  static String? cardNumber(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'\s+'), '');
    if (digits.isEmpty) return 'Card number is required';
    if (!RegExp(r'^\d{13,19}$').hasMatch(digits)) {
      return 'Enter a valid 13–19 digit card number';
    }
    // Luhn check
    int sum = 0;
    bool alt = false;
    for (int i = digits.length - 1; i >= 0; i--) {
      int n = int.parse(digits[i]);
      if (alt) {
        n *= 2;
        if (n > 9) n -= 9;
      }
      sum += n;
      alt = !alt;
    }
    if (sum % 10 != 0) return 'Invalid card number';
    return null;
  }

  static String? cardExpiry(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Expiry required';
    final match = RegExp(r'^(\d{2})/(\d{2})$').firstMatch(v);
    if (match == null) return 'Use MM/YY';
    final month = int.parse(match.group(1)!);
    final year = 2000 + int.parse(match.group(2)!);
    if (month < 1 || month > 12) return 'Invalid month';
    final now = DateTime.now();
    final expDate = DateTime(year, month + 1, 0);
    if (expDate.isBefore(DateTime(now.year, now.month, 1))) {
      return 'Card expired';
    }
    return null;
  }

  static String? cvv(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^\d{3,4}$').hasMatch(v)) return '3–4 digits';
    return null;
  }

  static String? zipCode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Postal code is required';
    if (v.length < 4 || v.length > 10) return 'Enter a valid postal code';
    return null;
  }

  static String? adminInviteCode(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Admin invite code is required';
    if (v.length < 6) return 'Enter a valid admin invite code';
    return null;
  }
}
