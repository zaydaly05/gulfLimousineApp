import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../views/signup_screen.dart';
import '../../../core/utils/navigation.dart';

/// Orange-outlined field style used by the login form.
InputDecoration loginFieldDecoration(
  String label,
  IconData icon, {
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    prefixIcon: Icon(icon, color: Colors.orange),
    suffixIcon: suffixIcon,
    enabledBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.orange),
      borderRadius: BorderRadius.circular(12),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.orange, width: 2),
      borderRadius: BorderRadius.circular(12),
    ),
  );
}

/// Black "Log in with fingerprint" button shown when the device has it.
class BiometricLoginButton extends StatelessWidget {
  const BiometricLoginButton({
    super.key,
    required this.method,
    required this.onPressed,
  });

  /// "fingerprint", "Face ID", ... as the device names it.
  final String method;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: Colors.orange, width: 1.5),
        ),
      ),
      onPressed: onPressed,
      icon: const Icon(Icons.fingerprint, color: Colors.orange, size: 28),
      label: Text(
        context.t('loginWithBiometrics', args: {'method': method}),
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
      ),
    );
  }
}

/// The main "Log in" button; shows a spinner while [loading].
class LoginSubmitButton extends StatelessWidget {
  const LoginSubmitButton({
    super.key,
    required this.loading,
    required this.onPressed,
  });

  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.orange,
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
      child: loading
          // Sized to the label so the button doesn't jump.
          ? const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(
                color: Colors.white,
                strokeWidth: 2.5,
              ),
            )
          : Text(
              context.t('login'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
    );
  }
}

class GoogleLoginButton extends StatelessWidget {
  const GoogleLoginButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      icon: const Icon(Icons.login, color: Colors.orange),
      label: Text(
        context.t('continueGoogle'),
        style: const TextStyle(color: Colors.orange),
      ),
      style: OutlinedButton.styleFrom(
        side: const BorderSide(color: Colors.orange),
        minimumSize: const Size.fromHeight(54),
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onPressed: onPressed,
    );
  }
}

/// "No account? Sign up". Wraps rather than overflowing at large text
/// sizes.
class SignUpPrompt extends StatelessWidget {
  const SignUpPrompt({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        Text(context.t('noAccount')),
        Semantics(
          button: true,
          child: GestureDetector(
            onTap: () => openPage<void>(context, const SignUpScreen()),
            child: Text(
              context.t('signUp'),
              style: const TextStyle(
                color: Colors.orange,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
