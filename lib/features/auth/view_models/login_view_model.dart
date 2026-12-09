import '../../../core/mvvm/view_model.dart';
import '../../../core/services/biometric_service.dart';
import '../services/login_service.dart';

/// The sign-in calls the login screen makes, so they can be replaced in
/// tests. Each one forwards to [LoginService] or [BiometricService].
class LoginBackend {
  const LoginBackend();

  Future<bool> isHardwareAvailable() => BiometricService.isHardwareAvailable();
  Future<bool> canLoginWithBiometrics() =>
      BiometricService.canLoginWithBiometrics();
  Future<String> methodLabel() => BiometricService.methodLabel();

  /// The signed-in uid and the password form that worked.
  Future<(String, String)> signInWithPassword(
    String email,
    String password,
  ) async {
    final (user, used) = await LoginService.signInWithPassword(email, password);
    return (user.uid, used);
  }

  Future<bool> isEnabledForUid(String uid) =>
      BiometricService.isEnabledForUid(uid);
  Future<void> rememberEmailLogin(String email, String password) =>
      BiometricService.rememberEmailLogin(email, password);
  Future<void> setEnabledForUid(String uid, bool enabled) =>
      BiometricService.setEnabledForUid(uid, enabled);
  Future<void> signInWithGoogle() => LoginService.signInWithGoogle();
  Future<bool> hasStoredPassword() => BiometricService.hasStoredPassword();
  Future<void> loginWithBiometrics() => BiometricService.loginWithBiometrics();
  Future<bool> authenticate(String reason) =>
      BiometricService.authenticate(reason: reason);
}

enum BiometricOutcome {
  /// Signed in.
  loggedIn,

  /// The prompt to save typed details was refused.
  failed,

  /// Nothing saved or typed: the person was verified, but not signed in.
  verifiedOnly,

  /// Nothing saved or typed, and the prompt was refused.
  cancelled,
}

/// Email, Google and biometric sign-in for the login screen. The screen
/// keeps the dialogs and navigation that follow a sign-in.
class LoginViewModel extends ViewModel {
  LoginViewModel({LoginBackend? backend, required String initialLabel})
    : _backend = backend ?? const LoginBackend(),
      _label = initialLabel;

  final LoginBackend _backend;

  bool _biometricsAvailable = false;
  bool get biometricsAvailable => _biometricsAvailable;

  String _label;

  /// What this phone calls its biometrics, e.g. "Face ID".
  String get biometricLabel => _label;

  /// Reads what this phone supports. True when saved credentials allow
  /// signing in with biometrics straight away.
  Future<bool> prepare() async {
    final hardware = await _backend.isHardwareAvailable();
    final canDirect = await _backend.canLoginWithBiometrics();
    final label = await _backend.methodLabel();
    _biometricsAvailable = hardware;
    _label = label;
    notifyListeners();
    return canDirect;
  }

  /// Signs in and returns the password that worked (for the offer to turn
  /// on biometrics), or null if a sign-in was already running. Saved
  /// credentials are refreshed only once biometric login is on.
  Future<String?> signInWithPassword(String email, String password) =>
      runBusy(() async {
        final (uid, used) = await _backend.signInWithPassword(email, password);
        if (await _backend.isEnabledForUid(uid)) {
          await _backend.rememberEmailLogin(email, used);
        }
        return used;
      });

  /// True once signed in; null if a sign-in was already running.
  Future<bool?> signInWithGoogle() => runBusy(() async {
    await _backend.signInWithGoogle();
    return true;
  });

  /// Signs in with saved credentials, or saves the typed ones behind a
  /// biometric prompt. Null if a sign-in was already running.
  Future<BiometricOutcome?> biometricLogin(
    String email,
    String password, {
    String saveReason = '',
    String loginReason = '',
  }) => runBusy(() async {
    if (await _backend.hasStoredPassword()) {
      await _backend.loginWithBiometrics();
      return BiometricOutcome.loggedIn;
    }
    if (email.isNotEmpty && password.trim().isNotEmpty) {
      if (!await _backend.authenticate(saveReason)) {
        return BiometricOutcome.failed;
      }
      final (uid, used) = await _backend.signInWithPassword(email, password);
      await _backend.rememberEmailLogin(email, used);
      await _backend.setEnabledForUid(uid, true);
      return BiometricOutcome.loggedIn;
    }
    return await _backend.authenticate(loginReason)
        ? BiometricOutcome.verifiedOnly
        : BiometricOutcome.cancelled;
  });
}
