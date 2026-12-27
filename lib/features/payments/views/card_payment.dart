import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/safe_insets.dart';

class CardPaymentScreen extends StatefulWidget {
  final double amount;

  const CardPaymentScreen({super.key, required this.amount});

  @override
  State<CardPaymentScreen> createState() => _CardPaymentScreenState();
}

class _CardPaymentScreenState extends State<CardPaymentScreen> {
  final _formKey = GlobalKey<FormState>();

  /// The card number, four digits to a box.
  final cardBoxes = List.generate(
    4,
    (_) => (controller: TextEditingController(), focus: FocusNode()),
  );
  final name = TextEditingController();
  final month = TextEditingController();
  final year = TextEditingController();
  final cvv = TextEditingController();

  final nameFocus = FocusNode();
  final monthFocus = FocusNode();
  final yearFocus = FocusNode();
  final cvvFocus = FocusNode();

  bool _loading = false;

  @override
  void dispose() {
    for (final box in cardBoxes) {
      box.controller.dispose();
      box.focus.dispose();
    }
    name.dispose();
    month.dispose();
    year.dispose();
    cvv.dispose();
    nameFocus.dispose();
    monthFocus.dispose();
    yearFocus.dispose();
    cvvFocus.dispose();
    super.dispose();
  }

  void _onDigitsChanged({
    required String value,
    required int maxLength,
    required FocusNode? nextFocus,
    required FocusNode? previousFocus,
    required TextEditingController controller,
  }) {
    final digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits != value) {
      controller.value = TextEditingValue(
        text: digits,
        selection: TextSelection.collapsed(offset: digits.length),
      );
      return;
    }

    if (digits.length >= maxLength && nextFocus != null) {
      nextFocus.requestFocus();
    } else if (digits.isEmpty && previousFocus != null) {
      previousFocus.requestFocus();
    }
  }

  static String? _validateMonth(String? value) {
    if (value == null || value.length != 2) return 'MM';
    final month = int.tryParse(value);
    return month == null || month < 1 || month > 12 ? tr('invalid') : null;
  }

  String? _validateYear(String? value) {
    if (value == null || value.length != 4) return 'YYYY';
    final cardYear = int.tryParse(value);
    final cardMonth = int.tryParse(month.text);
    final now = DateTime.now();
    if (cardYear == null || cardYear < now.year) return tr('invalid');
    // Same year: the card must not have expired.
    final expired =
        cardYear == now.year && cardMonth != null && cardMonth < now.month;
    return expired ? tr('expired') : null;
  }

  Future<void> _checkout() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('cardPayment'))),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.zero.withSafeBottom(context),
          child: Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: EntranceCascade(
                  children: [
                    Text(
                      tr('checkoutWithCreditCard'),
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Boxes share the width so the row fits small phones.
                    Row(
                      spacing: 8,
                      children: [
                        for (final (i, box) in cardBoxes.indexed)
                          _cardBox(
                            controller: box.controller,
                            focusNode: box.focus,
                            nextFocus: i + 1 < cardBoxes.length
                                ? cardBoxes[i + 1].focus
                                : nameFocus,
                            previousFocus: i > 0
                                ? cardBoxes[i - 1].focus
                                : null,
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: name,
                      focusNode: nameFocus,
                      textInputAction: TextInputAction.next,
                      onFieldSubmitted: (_) => monthFocus.requestFocus(),
                      decoration: InputDecoration(
                        labelText: tr('cardOwner'),
                        border: OutlineInputBorder(),
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? tr('required') : null,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _digitField(
                            controller: month,
                            focusNode: monthFocus,
                            label: tr('mm'),
                            maxLength: 2,
                            nextFocus: yearFocus,
                            previousFocus: nameFocus,
                            validator: _validateMonth,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _digitField(
                            controller: year,
                            focusNode: yearFocus,
                            label: tr('yyyy'),
                            maxLength: 4,
                            nextFocus: cvvFocus,
                            previousFocus: monthFocus,
                            validator: _validateYear,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _digitField(
                            controller: cvv,
                            focusNode: cvvFocus,
                            label: tr('cvv'),
                            maxLength: 3,
                            obscureText: true,
                            previousFocus: yearFocus,
                            validator: (v) =>
                                v == null || v.length != 3 ? 'CVV' : null,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // The amount moves to its own line when the text is large.
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            tr('total2'),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            egp(widget.amount),
                            style: const TextStyle(
                              color: AppTheme.accent,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 30),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _loading ? null : _checkout,
                        child: _loading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(tr('payNow2')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _cardBox({
    required TextEditingController controller,
    required FocusNode focusNode,
    FocusNode? nextFocus,
    FocusNode? previousFocus,
  }) {
    return Expanded(
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        maxLength: 4,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        onChanged: (value) => _onDigitsChanged(
          value: value,
          maxLength: 4,
          nextFocus: nextFocus,
          previousFocus: previousFocus,
          controller: controller,
        ),
        decoration: const InputDecoration(
          counterText: '',
          border: OutlineInputBorder(),
          hintText: '••••',
        ),
        validator: (v) => v == null || v.length != 4 ? '' : null,
      ),
    );
  }

  Widget _digitField({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required int maxLength,
    FocusNode? nextFocus,
    FocusNode? previousFocus,
    bool obscureText = false,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      focusNode: focusNode,
      maxLength: maxLength,
      obscureText: obscureText,
      keyboardType: TextInputType.number,
      textAlign: TextAlign.center,
      textInputAction: nextFocus != null
          ? TextInputAction.next
          : TextInputAction.done,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(maxLength),
      ],
      onChanged: (value) => _onDigitsChanged(
        value: value,
        maxLength: maxLength,
        nextFocus: nextFocus,
        previousFocus: previousFocus,
        controller: controller,
      ),
      decoration: InputDecoration(
        labelText: label,
        counterText: '',
        border: const OutlineInputBorder(),
      ),
      validator: validator,
    );
  }
}
