import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/utils/email.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/app_feedback.dart';
import '../view_models/signup_view_model.dart';
import '../widgets/auth_scaffold.dart';

/// Create an account with name, email and password.
class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key});

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _hidePassword = true;
  final _vm = SignUpViewModel();

  @override
  void dispose() {
    _vm.dispose();
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    try {
      await _vm.signUp(
        name: _name.text,
        email: _email.text,
        password: _password.text,
      );
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.pop(context);
      messenger.showSuccess(tr('accountCreated'));
    } catch (e) {
      if (mounted) showError(context, e, title: tr('signupFailed'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final visibility = IconButton(
      tooltip: tr(_hidePassword ? 'showPassword' : 'hidePassword'),
      icon: Icon(
        _hidePassword ? Icons.visibility_outlined : Icons.visibility_off,
        color: Colors.grey.shade600,
      ),
      onPressed: () => setState(() => _hidePassword = !_hidePassword),
    );

    return AuthScaffold(
      title: tr('createAccount'),
      subtitle: tr('signUpSubtitle'),
      child: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => AutofillGroup(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  decoration: authInputDecoration(
                    tr('fullName'),
                    Icons.person_outline,
                  ),
                  validator: (v) => (v ?? '').trim().isEmpty
                      ? tr('enterYourName')
                      : validateName(v),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textDirection: TextDirection.ltr,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.email],
                  decoration: authInputDecoration(
                    tr('email'),
                    Icons.email_outlined,
                  ),
                  validator: (v) => isValidEmail((v ?? '').trim())
                      ? null
                      : tr('errInvalidEmail'),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _password,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.next,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: authInputDecoration(
                    tr('password'),
                    Icons.lock_outline,
                    suffixIcon: visibility,
                    helperText: tr('passwordHint'),
                  ),
                  validator: (v) =>
                      (v ?? '').length < 6 ? tr('errWeakPassword') : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _confirm,
                  obscureText: _hidePassword,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!_vm.isBusy) unawaited(_signUp());
                  },
                  decoration: authInputDecoration(
                    tr('confirmPassword'),
                    Icons.lock_outline,
                  ),
                  validator: (v) =>
                      v != _password.text ? tr('passwordsDontMatch') : null,
                ),
                const SizedBox(height: 28),
                AuthPrimaryButton(
                  label: tr('createAccount'),
                  loading: _vm.isBusy,
                  onPressed: _signUp,
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(child: Text(tr('haveAccount'))),
                    TextButton(
                      onPressed: _vm.isBusy
                          ? null
                          : () => Navigator.maybePop(context),
                      child: Text(
                        tr('login'),
                        style: const TextStyle(
                          color: Colors.orange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
