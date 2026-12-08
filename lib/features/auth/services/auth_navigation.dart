import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/l10n/locale_service.dart';
import '../../../core/motion/page_transitions.dart';
import '../../../core/services/notification_service.dart';
import '../../admin/views/admin_dashboard_screen.dart';
import '../../home/views/dashboard_screen.dart';
import '../views/complete_profile_screen.dart';
import '../views/login_screen.dart';

class AuthNavigation {
  static Future<Widget> homeForCurrentUser() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      throw Exception(tr('notSignedIn'));
    }
    // Not awaited: notification setup (including the permission prompt)
    // must not hold up showing the home screen. initialize() handles its
    // own errors.
    unawaited(NotificationService.instance.initialize());

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get()
          .timeout(const Duration(seconds: 10));

      final data = doc.data() ?? {};
      final role = data['role']?.toString() ?? 'user';

      if (role == 'admin') return const AdminDashboard();

      // For normal users, check if profile is complete
      final profileCompleted = data['profile_completed'] == true;
      if (!profileCompleted) {
        return const CompleteProfileScreen();
      }

      return const DashboardScreen();
    } catch (e) {
      debugPrint('Error resolving home: $e');
      // If we can't verify profile completion, don't allow access to dashboard.
      // Redirect to CompleteProfileScreen which will either show the form
      // or error out if it can't load data.
      return const CompleteProfileScreen();
    }
  }

  static Future<void> goToRoleHome(BuildContext context) async {
    final home = await homeForCurrentUser();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      fadeThroughRoute((_) => home),
      (route) => false,
    );
  }

  @visibleForTesting
  static Future<void> Function() teardown = _defaultTeardown;
  @visibleForTesting
  static Future<void> Function() endSession = _defaultEndSession;
  static const signingOutKey = ValueKey('signing-out');
  static const teardownLimit = Duration(seconds: 4);

  @visibleForTesting
  static void resetForTesting() {
    teardown = _defaultTeardown;
    endSession = _defaultEndSession;
  }

  static Future<void> _defaultTeardown() async {
    // Before Firebase sign-out: removing the token needs the user's auth.
    // The two cleanups don't depend on each other, so they run together.
    await Future.wait([
      () async {
        await NotificationService.instance.unregisterDevice();
        await NotificationService.instance.stop();
      }(),
      () async {
        try {
          await GoogleSignIn.instance.signOut();
        } catch (_) {
          // Not signed in with Google, or plugin not initialized.
        }
      }(),
    ]);
  }

  static Future<void> _defaultEndSession() => FirebaseAuth.instance.signOut();

  static bool _signingOut = false;

  /// Single sign-out path for every screen: shows "Signing out…" at once,
  /// stops per-user listeners, ends the Firebase (and Google) session and
  /// returns to the login screen. A second call while one is running is
  /// ignored, and slow cleanup (e.g. a bad network) is cut off after
  /// [teardownLimit] so sign-out never hangs.
  ///
  /// The login screen doesn't pop up the fingerprint prompt afterwards:
  /// someone who just signed out shouldn't be asked to sign straight back
  /// in. [autoPromptBiometrics] true would restore that.
  static Future<void> signOut(
    BuildContext context, {
    bool autoPromptBiometrics = false,
  }) async {
    if (_signingOut) return;
    _signingOut = true;
    final navigator = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => const _SigningOutDialog(),
      ),
    );
    try {
      try {
        await teardown().timeout(teardownLimit);
      } catch (e) {
        // Cleanup is best-effort; the session still ends below.
        debugPrint('Sign-out cleanup incomplete: $e');
      }
      await endSession();
    } catch (e) {
      // The session didn't end: take the indicator down and say so.
      navigator.pop();
      rethrow;
    } finally {
      _signingOut = false;
    }
    navigator.pushAndRemoveUntil(
      fadeThroughRoute(
        (_) => LoginScreen(autoPromptBiometrics: autoPromptBiometrics),
      ),
      (route) => false,
    );
  }
}

class _SigningOutDialog extends StatelessWidget {
  const _SigningOutDialog();

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        key: AuthNavigation.signingOutKey,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
              const SizedBox(width: 16),
              Flexible(child: Text(context.t('signingOut'))),
            ],
          ),
        ),
      ),
    );
  }
}
