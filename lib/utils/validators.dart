class Validators {
  static String? requiredField(String? value, [String fieldName = 'Field']) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldName is required';
    }
    return null;
  }

  static String? positiveNumber(String? value, [String fieldName = 'Value']) {
    if (value == null || value.isEmpty) return null;
    final num = double.tryParse(value);
    if (num == null || num < 0) {
      return '$fieldName must be a positive number';
    }
    return null;
  }

  static String? greaterThanZero(String? value, [String fieldName = 'Value']) {
    if (value == null || value.isEmpty) return '$fieldName is required';
    final num = double.tryParse(value);
    if (num == null || num <= 0) {
      return '$fieldName must be greater than zero';
    }
    return null;
  }
}
