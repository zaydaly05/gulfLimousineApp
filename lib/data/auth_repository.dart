import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

/// Sign-in, sign-up and the signed-in user. Screens ask this instead of
/// FirebaseAuth so the auth provider stays swappable and testable.
class AuthRepository {
  AuthRepository([FirebaseAuth? auth]) : _injected = auth;

  /// The app-wide repository; tests may replace it.
  static AuthRepository instance = AuthRepository();

  static const _timeout = Duration(seconds: 15);

  final FirebaseAuth? _injected;
  FirebaseAuth get _auth => _injected ?? FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  String? get currentUid => _auth.currentUser?.uid;

  Future<UserCredential> signIn(String email, String password) => _auth
      .signInWithEmailAndPassword(email: email, password: password)
      .timeout(_timeout);

  Future<UserCredential> signInWithCredential(AuthCredential credential) =>
      _auth.signInWithCredential(credential).timeout(_timeout);

  /// Google sign-in in a browser, always offering the account picker. No
  /// timeout: the person may take a while in the pop-up.
  Future<UserCredential> signInWithGooglePopup() => _auth.signInWithPopup(
    GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}),
  );

  Future<UserCredential> signUp(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  Future<void> sendPasswordReset(String email) =>
      _auth.sendPasswordResetEmail(email: email);

  /// Creates an account for someone else (admin "Add user") without signing
  /// the admin out, and emails the new user a link to set their password.
  /// Returns the new account's uid.
  Future<String> createAccountFor(String email) async {
    // A throwaway Firebase app gets its own Auth session, so the admin's
    // session in the main app is untouched.
    final app = await Firebase.initializeApp(
      name: 'SecondaryAuth_${DateTime.now().millisecondsSinceEpoch}',
      options: DefaultFirebaseOptions.currentPlatform,
    );
    final auth = FirebaseAuth.instanceFor(app: app);
    try {
      // Nobody ever sees this password; the reset email replaces it.
      final credential = await auth.createUserWithEmailAndPassword(
        email: email,
        password: _randomPassword(),
      );
      await auth.sendPasswordResetEmail(email: email);
      return credential.user!.uid;
    } finally {
      await auth.signOut();
      await app.delete();
    }
  }

  static String _randomPassword() {
    const chars =
        'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789!@#%*-_';
    final random = Random.secure();
    return List.generate(32, (_) => chars[random.nextInt(chars.length)]).join();
  }
}
