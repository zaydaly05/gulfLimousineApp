import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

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

/// The filled look of the "add user" and "add car" forms.
InputDecoration darkFilledDecoration({String? label}) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white70),
    errorStyle: darkErrorStyle,
    filled: true,
    fillColor: Colors.grey.shade800,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    focusedBorder: const OutlineInputBorder(
      borderSide: BorderSide(color: Colors.orange),
    ),
  );
}

/// White-text form field. Without a [validator] it refuses empty input
/// unless [required] is false, and checks emails and phone numbers.
class DarkTextFormField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final TextInputType type;
  final bool required;
  final FormFieldValidator<String>? validator;

  /// [darkFilledDecoration] instead of [darkInputDecoration].
  final bool filled;

  const DarkTextFormField(
    this.controller,
    this.label, {
    super.key,
    this.type = TextInputType.text,
    this.required = true,
    this.validator,
    this.filled = false,
  });

  bool get _isPhone => type == TextInputType.phone;
  bool get _isEmail => type == TextInputType.emailAddress;
  bool get _isText => type == TextInputType.text;

  String? _validate(String? value) {
    if (_isEmail) return validateEmail(value, required: required);
    if (_isPhone) return validatePhone(value, required: required);
    return required && (value ?? '').trim().isEmpty ? tr('required') : null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextFormField(
        controller: controller,
        keyboardType: type,
        // Phone numbers and emails read left to right in Arabic too.
        textDirection: _isPhone || _isEmail ? TextDirection.ltr : null,
        style: const TextStyle(color: Colors.white),
        inputFormatters: _isText || _isEmail
            ? null
            : const [WesternDigitsFormatter()],
        autovalidateMode: AutovalidateMode.onUserInteraction,
        validator: validator ?? _validate,
        decoration: filled
            ? darkFilledDecoration(label: label)
            : darkInputDecoration(label),
      ),
    );
  }
}

/// White-text dropdown. [options] maps each value to what is shown for it;
/// a [value] that is not one of them shows the [hint] instead.
class DarkDropdownField extends StatelessWidget {
  const DarkDropdownField({
    super.key,
    required this.value,
    required this.options,
    required this.onChanged,
    required this.decoration,
    this.hint,
    this.validator,
  });

  final String? value;
  final Map<String, String> options;
  final ValueChanged<String> onChanged;
  final InputDecoration decoration;
  final String? hint;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    final hint = this.hint;
    return DropdownButtonFormField<String>(
      initialValue: options.containsKey(value) ? value : null,
      // Long labels and large text wrap inside the field.
      isExpanded: true,
      dropdownColor: Colors.grey.shade900,
      style: const TextStyle(color: Colors.white),
      decoration: decoration,
      hint: hint == null
          ? null
          : Text(hint, style: const TextStyle(color: Colors.white70)),
      items: [
        for (final MapEntry(:key, value: label) in options.entries)
          DropdownMenuItem(value: key, child: Text(label)),
      ],
      validator: validator,
      onChanged: (picked) {
        if (picked != null) onChanged(picked);
      },
    );
  }
}

/// Full-width outlined button with an orange leading icon, used for date
/// and location pickers.
class PickerButton extends StatelessWidget {
  const PickerButton({
    super.key,
    required this.icon,
    required this.text,
    required this.onTap,
  });

  /// Shows [label] until a [date] is picked, then the date.
  PickerButton.date({
    super.key,
    required String label,
    required DateTime? date,
    required this.onTap,
  }) : icon = Icons.calendar_today,
       text = date == null ? label : DateFormat('dd MMM yyyy').format(date);

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade700),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
        onPressed: onTap,
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.orange),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    );
  }
}

/// The orange button that sends a form; a spinner replaces its label, and
/// it cannot be pressed again, while [busy].
class DarkSubmitButton extends StatelessWidget {
  const DarkSubmitButton({
    super.key,
    required this.label,
    required this.busy,
    required this.onPressed,
    this.labelColor,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;
  final Color? labelColor;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        padding: const EdgeInsets.all(14),
      ),
      onPressed: busy ? null : onPressed,
      child: busy
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.black,
              ),
            )
          : Text(label, style: TextStyle(color: labelColor)),
    );
  }
}
