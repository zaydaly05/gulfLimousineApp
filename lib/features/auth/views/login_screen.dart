import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/motion.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/services/biometric_service.dart';
import '../../../core/utils/safe_insets.dart';
import '../../../core/widgets/app_feedback.dart';
import '../../../core/widgets/language_picker.dart';
import '../../home/views/dashboard_screen.dart';
import '../services/auth_navigation.dart';
import '../services/login_service.dart';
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

  bool _isLoading = false;
  bool _biometricHardwareAvailable = false;
  String _biometricLabel = tr('fingerprint');

  @override
  void initState() {
    super.initState();
    unawaited(LoginService.initGoogle());
    unawaited(_prepareBiometricLogin());
  }

  Future<void> _prepareBiometricLogin() async {
    final hardware = await BiometricService.isHardwareAvailable();
    final canDirect = await BiometricService.canLoginWithBiometrics();
    final label = await BiometricService.methodLabel();
    if (!mounted) return;
    setState(() {
      _biometricHardwareAvailable = hardware;
      _biometricLabel = label;
    });
    if (canDirect && widget.autoPromptBiometrics) {
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (mounted) await _loginWithBiometrics();
    }
  }

  /// 🔐 EMAIL LOGIN
  Future<void> _login(BuildContext context) async {
    final email = _emailController.text.trim();
    final typedPassword = _passwordController.text;
    if (email.isEmpty || typedPassword.trim().isEmpty) {
      _showError(tr('enterEmailPassword'));
      return;
    }

    try {
      setState(() => _isLoading = true);

      final (user, password) = await LoginService.signInWithPassword(
        email,
        typedPassword,
      );

      // Credentials are only stored once biometric login is on: refreshed
      // here if it already is (e.g. after a password change), otherwise
      // saved by the opt-in prompt in _handleUserNavigation.
      if (await BiometricService.isEnabledForUid(user.uid)) {
        await BiometricService.rememberEmailLogin(email, password);
      }
      await _handleUserNavigation(user, email: email, password: password);
    } catch (e) {
      _showError(e);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// 🔥 GOOGLE LOGIN
  Future<void> _loginWithGoogle() async {
    try {
      setState(() => _isLoading = true);

      final user = await LoginService.signInWithGoogle();
      await _handleUserNavigation(user);
    } catch (e) {
      if (kDebugMode) debugPrint('Google sign-in error: $e');

      if (mounted && !LoginService.isCancellation(e)) {
        _showError(e, title: tr('googleSignInFailed'));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _loginWithBiometrics() async {
    if (_isLoading) return;
    try {
      setState(() => _isLoading = true);
      final hasSaved = await BiometricService.hasStoredPassword();
      final emailInput = _emailController.text.trim();
      final passwordInput = _passwordController.text;

      if (hasSaved) {
        final user = await BiometricService.loginWithBiometrics();
        await _handleUserNavigation(user, offerBiometrics: false);
      } else if (emailInput.isNotEmpty && passwordInput.trim().isNotEmpty) {
        final ok = await BiometricService.authenticate(
          reason: tr('authToSaveLogin', args: {'method': _biometricLabel}),
        );
        if (!ok) {
          if (mounted) {
            _showError(
              tr('authFailedCancelled', args: {'method': _biometricLabel}),
            );
          }
          return;
        }
        final (user, password) = await LoginService.signInWithPassword(
          emailInput,
          passwordInput,
        );

        await BiometricService.rememberEmailLogin(emailInput, password);
        await BiometricService.setEnabledForUid(user.uid, true);
        await _handleUserNavigation(user, offerBiometrics: false);
      } else {
        final ok = await BiometricService.authenticate(
          reason: tr('authForLogin', args: {'method': _biometricLabel}),
        );
        if (ok && mounted) {
          ScaffoldMessenger.of(context).showSuccess(
            context.t('setupBiometrics', args: {'method': _biometricLabel}),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        _showError(e);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  /// 🚀 Navigate Based on Role
  Future<void> _handleUserNavigation(
    User user, {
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
    showError(context, error, title: title);
  }

  @override
  void dispose() {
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
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: 24).withSafeBottom(context),
        child: SizedBox(
          height: MediaQuery.of(context).size.height,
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
                    Text(
                      context.t('appNameFull'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: Colors.orange,
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  if (_biometricHardwareAvailable) ...[
                    _enter(
                      'biometric',
                      2,
                      BiometricLoginButton(
                        method: _biometricLabel,
                        onPressed: _isLoading ? null : _loginWithBiometrics,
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
                    TextField(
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

                  const SizedBox(height: 16),

                  _enter(
                    'password',
                    3,
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) {
                        if (!_isLoading) unawaited(_login(context));
                      },
                      decoration: loginFieldDecoration(
                        context.t('password'),
                        Icons.lock,
                        suffixIcon: _biometricHardwareAvailable
                            ? IconButton(
                                icon: const Icon(
                                  Icons.fingerprint,
                                  color: Colors.orange,
                                  size: 26,
                                ),
                                tooltip: context.t(
                                  'loginWithBiometrics',
                                  args: {'method': _biometricLabel},
                                ),
                                onPressed: _isLoading
                                    ? null
                                    : _loginWithBiometrics,
                              )
                            : null,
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
                      loading: _isLoading,
                      onPressed: _isLoading ? null : () => _login(context),
                    ),
                  ),

                  const SizedBox(height: 16),

                  _enter(
                    'google',
                    5,
                    GoogleLoginButton(
                      onPressed: _isLoading ? null : _loginWithGoogle,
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
