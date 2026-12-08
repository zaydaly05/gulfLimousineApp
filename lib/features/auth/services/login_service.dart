import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/config/api_keys.dart';
import '../../../data/auth_repository.dart';
import '../../profile/services/user_profile_service.dart';

/// Email/password and Google sign-in, kept out of the login screen so the
/// screen only deals with input, loading state and navigation.
abstract final class LoginService {
  static final _google = GoogleSignIn.instance;

  /// Prepares Google sign-in; call once before [signInWithGoogle].
  static Future<void> initGoogle() async {
    try {
      await _google.initialize(serverClientId: ApiKeys.googleServerClientId);
    } catch (e) {
      debugPrint('Google Sign-In initialization failed: $e');
    }
  }

  /// Signs in with [password] (see [withTrimRetry]). Returns the user and
  /// the password that worked, for biometric login to remember.
  static Future<(User, String)> signInWithPassword(
    String email,
    String password,
  ) async {
    final (credential, used) = await withTrimRetry(
      password,
      (p) => AuthRepository.instance.signIn(email, p),
    );
    return (credential.user!, used);
  }

  /// Tries [password] exactly as typed, which is how sign-up saves it,
  /// then (if that is refused as wrong) trimmed, as earlier app versions
  /// sent it. Trimming alone locked out anyone whose password starts or
  /// ends with a space.
  @visibleForTesting
  static Future<(T, String)> withTrimRetry<T>(
    String password,
    Future<T> Function(String password) attempt,
  ) async {
    final trimmed = password.trim();
    try {
      return (await attempt(password), password);
    } on FirebaseAuthException catch (e) {
      const wrongPassword = {
        'wrong-password',
        'invalid-credential',
        'INVALID_LOGIN_CREDENTIALS',
      };
      if (trimmed == password || !wrongPassword.contains(e.code)) rethrow;
    }
    return (await attempt(trimmed), trimmed);
  }

  /// Shows the Google account picker (always, so the user can switch
  /// accounts), signs in and makes sure a profile exists.
  static Future<User> signInWithGoogle() async {
    await _google.signOut();
    final account = await _google.authenticate();
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    final result = await AuthRepository.instance.signInWithCredential(
      credential,
    );
    await UserProfileService.ensureGoogleUser(result.user!);
    return result.user!;
  }

  /// True for the error Google sign-in throws when the user closes the
  /// picker, which should not be shown as a failure.
  static bool isCancellation(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('canceled') || text.contains('cancelled');
  }
}
