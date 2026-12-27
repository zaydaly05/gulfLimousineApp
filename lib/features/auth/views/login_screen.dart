import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/utils/email.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../../home/views/dashboard_screen.dart';
import '../services/auth_navigation.dart';
import '../services/login_service.dart';
import '../view_models/login_view_model.dart';
import '../widgets/login_widgets.dart';
import 'forgot_password.dart';

class LoginScreen extends StatefulWidget {
  /// False when the user just chose "Use password instead", so the screen
  /// doesn't immediately reopen the fingerprint prompt they backed out of.
  final bool autoPromptBiometrics;

  const LoginScreen({super.key, this.autoPromptBiometrics = true});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  /// Rejected attempts so far; each one shakes the fields.
  int _rejections = 0;

  final _vm = LoginViewModel(initialLabel: tr('fingerprint'));

  @override
  void initState() {
    super.initState();
    unawaited(LoginService.initGoogle());
    unawaited(_prepareBiometricLogin());
  }

  Future<void> _prepareBiometricLogin() async {
    final canDirect = await _vm.prepare();
    if (canDirect && widget.autoPromptBiometrics && mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) await _loginWithBiometrics();
    }
  }

  Future<void> _login() async {
    final email = _emailController.text.trim();
    final typedPassword = _passwordController.text;
    if (email.isEmpty || typedPassword.trim().isEmpty) {
      _showError(tr('enterEmailPassword'));
      return;
    }
    if (!isValidEmail(email)) {
      _showError(tr('errInvalidEmail'));
      return;
    }
    try {
      final password = await _vm.signInWithPassword(email, typedPassword);
      if (password == null) return;
      // Credentials are saved by the opt-in prompt if biometric login
      // isn't on yet.
      await _handleUserNavigation(email: email, password: password);
    } catch (e) {
      _showError(e);
    }
  }

  Future<void> _loginWithGoogle() async {
    try {
      if (await _vm.signInWithGoogle() == true) await _handleUserNavigation();
    } catch (e) {
      if (kDebugMode) debugPrint('Google sign-in error: $e');
      if (!LoginService.isCancellation(e)) {
        _showError(e, title: tr('googleSignInFailed'));
      }
    }
  }

  Future<void> _loginWithBiometrics() async {
    final method = {'method': _vm.biometricLabel};
    try {
      final outcome = await _vm.biometricLogin(
        _emailController.text.trim(),
        _passwordController.text,
        saveReason: tr('authToSaveLogin', args: method),
        loginReason: tr('authForLogin', args: method),
      );
      if (!mounted) return;
      switch (outcome) {
        case BiometricOutcome.loggedIn:
          await _handleUserNavigation(offerBiometrics: false);
        case BiometricOutcome.failed:
          _showError(tr('authFailedCancelled', args: method));
        case BiometricOutcome.verifiedOnly:
          ScaffoldMessenger.of(context)
              .showSuccess(context.t('setupBiometrics', args: method));
        case BiometricOutcome.cancelled || null:
          break;
      }
    } catch (e) {
      _showError(e);
    }
  }

  /// 🚀 Navigate Based on Role
  Future<void> _handleUserNavigation({
    bool offerBiometrics = true,
    String? email,
    String? password,
  }) async {
    try {
      if (!mounted) return;
      if (offerBiometrics) {
        await BiometricService.maybeOfferEnable(
          context,
          email: email,
          password: password,
        );
        if (!mounted) return;
      }
      await AuthNavigation.goToRoleHome(context);
    } catch (e) {
      debugPrint('Navigation error: $e');

      if (mounted) {
        Navigator.pushReplacement(
          context,
          fadeThroughRoute((_) => const DashboardScreen()),
        );
      }
    }
  }

  /// [error] is a message or any error (shown as a clear message).
  void _showError(Object error, {String? title}) {
    if (!mounted) return;
    setState(() => _rejections++);
    showError(context, error, title: title);
  }

  @override
  void dispose() {
    _vm.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Opaque: the old translucent white24 showed the OS window colour
      // through, so the page was white or dark grey depending on dark mode.
      backgroundColor: Colors.white,
      body: ListenableBuilder(
        listenable: _vm,
        builder: (context, _) => SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 24).withSafeBottom(context),
          // At least a full screen, so the form is centred; taller when it
          // needs to be, so small phones scroll instead of overflowing.
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: MediaQuery.sizeOf(context).height,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _enter(
                      'language',
                      0,
                      const Align(
                        alignment: AlignmentDirectional.topEnd,
                        child: LanguageToggleButton(),
                      ),
                    ),

                    const SizedBox(height: 10),

                    _enter(
                      'title',
                      1,
                      Column(
                        children: [
                          PulseHalo(
                            color: Colors.orange,
                            radius: 20,
                            pulses: 2,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/icon/app_icon.png',
                                width: 84,
                                height: 84,
                                fit: BoxFit.cover,
                                cacheWidth: 252,
                                excludeFromSemantics: true,
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            context.t('appNameFull'),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    if (_vm.biometricsAvailable) ...[
                      _enter(
                        'biometric',
                        2,
                        BiometricLoginButton(
                          method: _vm.biometricLabel,
                          onPressed: _vm.isBusy ? null : _loginWithBiometrics,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _enter(
                        'or-email',
                        2,
                        Text(
                          context.t('orUseEmail'),
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    _enter(
                      'email',
                      3,
                      ShakeOnError(
                        trigger: _rejections,
                        child: TextField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textDirection: TextDirection.ltr,
                          autofillHints: const [AutofillHints.email],
                          decoration: loginFieldDecoration(
                            context.t('email'),
                            Icons.email,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    _enter(
                      'password',
                      3,
                      ShakeOnError(
                        trigger: _rejections,
                        child: TextField(
                          controller: _passwordController,
                          obscureText: true,
                          autofillHints: const [AutofillHints.password],
                          onSubmitted: (_) {
                            if (!_vm.isBusy) unawaited(_login());
                          },
                          decoration: loginFieldDecoration(
                            context.t('password'),
                            Icons.lock,
                            suffixIcon: _vm.biometricsAvailable
                                ? IconButton(
                                    icon: const Icon(
                                      Icons.fingerprint,
                                      color: Colors.orange,
                                      size: 26,
                                    ),
                                    tooltip: context.t(
                                      'loginWithBiometrics',
                                      args: {'method': _vm.biometricLabel},
                                    ),
                                    onPressed: _vm.isBusy
                                        ? null
                                        : _loginWithBiometrics,
                                  )
                                : null,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    _enter(
                      'forgot',
                      3,
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: TextButton(
                          // Small side padding so the link lines up with the
                          // fields' edge instead of sitting 12px inside it.
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ForgotPasswordScreen(
                                  initialEmail: _emailController.text.trim(),
                                ),
                              ),
                            );
                          },
                          child: Text(
                            context.t('forgotPassword'),
                            style: const TextStyle(color: Colors.orange),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    _enter(
                      'login',
                      4,
                      LoginSubmitButton(
                        loading: _vm.isBusy,
                        onPressed: _vm.isBusy ? null : _login,
                      ),
                    ),

                    const SizedBox(height: 16),

                    _enter(
                      'google',
                      5,
                      GoogleLoginButton(
                        onPressed: _vm.isBusy ? null : _loginWithGoogle,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Wraps rather than overflowing at large text sizes.
                    _enter('sign-up', 5, const SignUpPrompt()),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// One step of the entrance cascade. Keyed, so the biometric row
  /// appearing later doesn't make the steps below it replay; six steps
  /// (0-5) of 40 ms over 300 ms finish within 500 ms.
  Widget _enter(String id, int index, Widget child) => FadeSlideIn(
    key: ValueKey('login-$id'),
    index: index,
    duration: MotionTokens.medium,
    child: child,
  );
}
