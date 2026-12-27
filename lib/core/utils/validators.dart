import 'package:flutter/services.dart';

import '../l10n/locale_service.dart';
import 'email.dart';

// Checks shared by the app's forms. Each returns the message to show under
// the field, or null when the text is fine. Fields that may be left empty
// pass `required: false`; anything typed is still checked.

String? _empty(bool required) => required ? tr('required') : null;

/// A person's name: at least two characters, with letters and no digits.
String? validateName(String? value, {bool required = true}) {
  final name = (value ?? '').trim();
  if (name.isEmpty) return _empty(required);
  final hasLetters = RegExp(r'\p{L}', unicode: true).hasMatch(name);
  final hasDigits = RegExp(r'\p{N}', unicode: true).hasMatch(name);
  return name.length < 2 || !hasLetters || hasDigits
      ? tr('enterValidName')
      : null;
}

String? validateEmail(String? value, {bool required = true}) {
  final email = (value ?? '').trim();
  if (email.isEmpty) return _empty(required);
  return isValidEmail(email) ? null : tr('errInvalidEmail');
}

/// A phone number people can be called on. Egyptian mobiles must be
/// complete (01XXXXXXXXX); visitors' foreign numbers are accepted too.
String? validatePhone(String? value, {bool required = true}) {
  final phone = (value ?? '').trim();
  if (phone.isEmpty) return _empty(required);
  final digits = phone.replaceAll(RegExp(r'[\s\-()]'), '');
  final ok = digits.startsWith('01')
      ? RegExp(r'^01[0125]\d{8}$').hasMatch(digits)
      : RegExp(r'^\+?\d{8,15}$').hasMatch(digits);
  return ok ? null : tr('enterValidPhone');
}

/// An ID number. An Egyptian national ID has 14 digits: a century digit
/// (2 or 3), then the birth date as YYMMDD. Visitors' ID and passport
/// numbers vary, so other lengths only need to look like an ID.
String? validateNationalId(String? value, {bool required = true}) {
  final id = (value ?? '').trim();
  if (id.isEmpty) return _empty(required);
  final ok = RegExp(r'^\d{14}$').hasMatch(id)
      ? RegExp(r'^[23]\d{2}(0[1-9]|1[0-2])(0[1-9]|[12]\d|3[01])').hasMatch(id)
      : RegExp(r'^(?=.*\d)[A-Za-z0-9]{6,20}$').hasMatch(id);
  return ok ? null : tr('enterValidNationalId');
}

/// A positive amount. `double.tryParse` also reads "NaN" and "Infinity",
/// which are not prices.
double? parsePositiveAmount(String? value) {
  final n = double.tryParse((value ?? '').trim());
  return n != null && n.isFinite && n > 0 ? n : null;
}

/// Turns the digits of an Arabic keyboard (٠-٩, ۰-۹) into 0-9 as they are
/// typed, so numbers are checked and saved the same way in both languages.
class WesternDigitsFormatter extends TextInputFormatter {
  const WesternDigitsFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
      final code = m[0]!.codeUnitAt(0);
      return '${code - (code >= 0x06F0 ? 0x06F0 : 0x0660)}';
    });
    // Same length, so the cursor stays where it is.
    return text == newValue.text ? newValue : newValue.copyWith(text: text);
  }
}
