import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gulflimousine_travel/core/utils/validators.dart';
import 'package:gulflimousine_travel/features/payments/utils/payment_validation.dart';

void main() {
  void check(
    String? Function(String?) validate, {
    required List<String> good,
    required List<String> bad,
  }) {
    for (final v in good) {
      expect(validate(v), isNull, reason: 'accepts "$v"');
    }
    for (final v in bad) {
      expect(validate(v), isNotNull, reason: 'rejects "$v"');
    }
  }

  test('names', () {
    check(
      validateName,
      good: ['Sara Ahmed', 'سارة أحمد', "O'Neil", 'Anne-Marie'],
      bad: ['', '  ', 'A', '123', 'Sara 1', '٣سارة', '--'],
    );
  });

  test('emails', () {
    check(
      validateEmail,
      good: ['a@b.com', ' sara@example.com '],
      bad: ['', 'sara', 'sara@', '@b.com'],
    );
  });

  test('phones', () {
    check(
      validatePhone,
      good: ['01012345678', '010 1234 5678', '+201012345678', '+447911123456'],
      bad: ['', '0123', '01912345678', '0101234567', 'phone', '+1-abc'],
    );
  });

  test('national IDs and passports', () {
    check(
      validateNationalId,
      good: ['29901011234567', '30512311234567', 'A1234567'],
      bad: ['', '123', '19901011234567', '29913011234567', 'passport', 'A 12!'],
    );
  });

  test('optional fields may be empty but not wrong', () {
    expect(validatePhone('', required: false), isNull);
    expect(validateEmail(null, required: false), isNull);
    expect(validateEmail('x', required: false), isNotNull);
  });

  test('amounts', () {
    expect(parsePositiveAmount(' 1500.5 '), 1500.5);
    for (final v in ['', '0', '-1', 'NaN', 'Infinity', 'abc', '1,500']) {
      expect(parsePositiveAmount(v), isNull, reason: v);
    }
  });

  test('InstaPay addresses', () {
    expect(isValidInstapayAddress('gulf.limo@instapay'), isTrue);
    expect(isValidInstapayAddress('gulf limo'), isFalse);
  });

  test('Arabic digits are typed as 0-9', () {
    final typed = const WesternDigitsFormatter().formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: '٠١٠۹',
        selection: TextSelection.collapsed(offset: 4),
      ),
    );
    expect(typed.text, '0109');
    expect(typed.selection.baseOffset, 4);
  });
}
