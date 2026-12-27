import 'package:flutter/material.dart';

import '../l10n/locale_service.dart';
import '../utils/validators.dart';

// Form inputs for the admin screens' dark (black) forms.

/// Error text on the black admin forms: the theme's dark red is hard to
/// read there.
final darkErrorStyle = TextStyle(color: Colors.red.shade300);

/// Outlined input decoration: grey border, orange when focused.
InputDecoration darkInputDecoration(String label) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    errorStyle: darkErrorStyle,
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(color: Colors.grey.shade700),
      borderRadius: BorderRadius.circular(10),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.orange),
      borderRadius: BorderRadius.circular(10),
    ),
  );
}

/// White-text form field with [darkInputDecoration]; validates non-empty
/// input unless [required] is false. Email and phone fields also check
/// what was typed.
class DarkTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType type;
  final bool required;

  const DarkTextFormField(
    this.controller,
    this.label, {
    super.key,
    this.type = TextInputType.text,
    this.required = true,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        // Phone numbers and emails read left to right in Arabic too.
        textDirection:
            type == TextInputType.phone || type == TextInputType.emailAddress
            ? TextDirection.ltr
            : null,
        style: const TextStyle(color: Colors.white),
        inputFormatters: type == TextInputType.phone
            ? const [WesternDigitsFormatter()]
            : null,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: (v) {
          if (type == TextInputType.emailAddress) {
            return validateEmail(v, required: required);
          }
          if (type == TextInputType.phone) {
            return validatePhone(v, required: required);
          }
          return required && (v ?? '').trim().isEmpty ? tr('required') : null;
        },
        decoration: darkInputDecoration(label),
      ),
    );
  }
}
