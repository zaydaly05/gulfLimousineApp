import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'core/errors/error_handlers.dart';
import 'core/l10n/locale_service.dart';
import 'core/services/biometric_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/services/auth_navigation.dart';
import 'features/auth/views/intro_screen.dart';
import 'features/auth/widgets/biometric_lock_screen.dart';
import 'features/home/views/dashboard_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // First, so nothing below (locale, Firebase) can fail unseen.
  installErrorHandlers();

  // Month and day names for English and Arabic dates.
  await initializeDateFormatting();
  await LocaleService.instance.load();
  LocaleService.instance.addListener(_rebuildForNewLanguage);

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 10));
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      debugPrint('Firebase [DEFAULT] already initialized natively.');
    } else {
      debugPrint('Firebase initialization error: ${e.code} - ${e.message}');
    }
  } catch (e) {
    debugPrint('Unexpected initialization error: $e');
  }
  _useEmulatorsIfRequested();

  runApp(
    // The app's language, shared with every screen through Provider.
    ChangeNotifierProvider<LocaleService>.value(
      value: LocaleService.instance,
      child: const GulfLimousineApp(),
    ),
  );
}

/// Screens read their text with `context.t(...)`, which does not subscribe
/// to language changes, so a screen already open (login, profile, drawer)
/// would keep its old language. Rebuild everything once after a switch.
void _rebuildForNewLanguage() {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    void mark(Element element) {
      element.markNeedsBuild();
      element.visitChildren(mark);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(mark);
  });
  WidgetsBinding.instance.scheduleFrame();
}

/// Local development only: `--dart-define=USE_FIREBASE_EMULATORS=true`
/// points Auth and Firestore at the Firebase emulators on this machine.
/// Off by default, so release builds always talk to the real project.
const _useFirebaseEmulators = bool.fromEnvironment('USE_FIREBASE_EMULATORS');

void _useEmulatorsIfRequested() {
  if (!_useFirebaseEmulators) return;
  unawaited(FirebaseAuth.instance.useAuthEmulator('localhost', 9099));
  FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);
}

class GulfLimousineApp extends StatelessWidget {
  const GulfLimousineApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<LocaleService>(
      builder: (context, language, _) {
        return MaterialApp(
          // Shown in the browser tab and the phone's recent apps.
          onGenerateTitle: (_) => tr('appName'),
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: language.locale,
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: const AuthGate(),
        );
      },
    );
  }
}

/// Restores session if already signed in; otherwise shows intro.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Future<Widget> _homeFuture;

  @override
  void initState() {
    super.initState();
    _homeFuture = _resolveHome();
  }

  Future<Widget> _resolveHome() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const IntroScreen();

    try {
      final home = await AuthNavigation.homeForCurrentUser();

      if (await BiometricService.isEnabledForCurrentUser()) {
        return BiometricLockScreen(child: home);
      }
      return home;
    } catch (e) {
      debugPrint('Home resolution error: $e');
      return const DashboardScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _homeFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return const IntroScreen(); // Fallback
        }
        return snapshot.data ?? const IntroScreen();
      },
    );
  }
}
