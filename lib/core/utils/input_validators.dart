/// Clinical input validation and age calculation helpers.
class InputValidators {
  const InputValidators._();

  static final RegExp _emailRegex = RegExp(
    r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
  );

  static String? validateRequiredText(
    String? value, {
    required String fieldName,
    int minLength = 2,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldName is required.';
    }
    if (trimmed.length < minLength) {
      return '$fieldName must be at least $minLength characters.';
    }
    return null;
  }

  static String? validatePhoneNumber(
    String? value, {
    String fieldName = 'Mobile number',
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '$fieldName is required.';
    }
    final digitsOnly = trimmed.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length < 10 || digitsOnly.length > 15) {
      return 'Enter a valid $fieldName (10–15 digits).';
    }
    return null;
  }

  static String? validateOptionalEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Enter a valid email address or leave blank.';
    }
    return null;
  }

  static String? validateDateOfBirth(DateTime? dob, {DateTime? now}) {
    if (dob == null) {
      return 'Date of birth is required.';
    }
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final normalizedDob = DateTime(dob.year, dob.month, dob.day);
    if (normalizedDob.isAfter(today)) {
      return 'Date of birth cannot be in the future.';
    }
    final age = calculateAge(normalizedDob, now: current);
    if (age > 130) {
      return 'Enter a valid date of birth within the last 130 years.';
    }
    return null;
  }

  static int calculateAge(DateTime dob, {DateTime? now}) {
    final current = now ?? DateTime.now();
    var age = current.year - dob.year;
    final hasNotHadBirthday =
        current.month < dob.month ||
        (current.month == dob.month && current.day < dob.day);
    if (hasNotHadBirthday) {
      age--;
    }
    return age < 0 ? 0 : age;
  }
}
