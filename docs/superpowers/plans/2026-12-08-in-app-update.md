# In-app Update Button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A "Check for updates" control for customers and admins. Tapping it
installs the newest Firebase App Distribution build. CI publishes a build on
every push to `main`.

**Architecture:**
- **Android:** a Kotlin `MethodChannel` in `MainActivity` drives the Firebase
  App Distribution SDK: sign in tester → check for a new release → update.
- **Dart:** `AppUpdateService` wraps the channel behind a typed outcome. Two
  small widgets (a tile and an icon button) share one check routine, and are
  placed on the Profile screen and the admin app bar.
- **CI:** the distribute workflow gains a push-to-main trigger, tester groups,
  increasing build numbers and mandatory signing.

**Tech Stack:** Flutter 3.47.9, Kotlin, `com.google.firebase:firebase-appdistribution` (via BoM 34.18.0), GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-08-in-app-update-design.md`

## Global Constraints
- Channel name `gulf/app_update`. Methods:
  - `check` returns one of `started|upToDate|notTester|network|cancelled|failed`.
  - `currentVersion` returns `{name: String, code: int}`.
- The button is visible only on Android (`defaultTargetPlatform == TargetPlatform.android && !kIsWeb`).
- All new strings exist in both `en` and `ar` in `lib/l10n/translations.dart`.
- Messages go through the `AppFeedback` snackbar extension (`showInfo` / `showSuccess` / `showError`-style colours).
- Build number on CI: `100 + GITHUB_RUN_NUMBER`.
- Never commit tester emails, keystores or passwords. The repo is public.

## Review Focus
1. A double tap while a check is running starts only one check (test in Task 2).
2. The channel throws a `PlatformException` or `MissingPluginException` (e.g. an old build): the user sees "Couldn't check for updates", with no crash or endless spinner (test in Task 1).
3. The user cancels the Google sign-in: no error snackbar, and the control returns to idle (test in Task 2).
4. The widget is disposed mid-check (the user leaves Profile): no setState-after-dispose (test in Task 2).
5. A push to `main` without the signing secrets must fail loudly, not ship a debug-signed APK that won't install over the existing one (checked in Task 4 by reading the workflow).

---

### Task 1: AppUpdateService (Dart)

**Files:**
- Create: `lib/services/app_update_service.dart`
- Test: `test/app_update_service_test.dart`

**Interfaces:**
- Produces:
  - `enum UpdateOutcome { started, upToDate, notTester, network, cancelled, failed }`
  - `class AppVersion { final String name; final int code; String get label => '$name · $code'; }`
  - `class AppUpdateService`:
    - `static AppUpdateService instance` (assignable, `@visibleForTesting`);
    - `bool get isSupported`;
    - `Future<UpdateOutcome> checkAndUpdate()`;
    - `Future<AppVersion?> currentVersion()`.
  - The constructor takes an optional `MethodChannel` and `bool? supported` for tests.

- [ ] **Step 1: Write failing tests**, using `TestDefaultBinaryMessengerBinding` mock handlers:
  - `'check maps each channel answer to an outcome'`: each of the six strings maps to its enum value.
  - `'unknown answer or PlatformException gives failed'`.
  - `'MissingPluginException gives failed'`.
  - `'currentVersion reads name and code'`: `{name:'1.0.6', code:108}` gives `label == '1.0.6 · 108'`.
  - `'currentVersion is null when the channel fails'`.
- [ ] **Step 2:** Run `flutter test test/app_update_service_test.dart`. Expected: FAIL (file missing).
- [ ] **Step 3:** Implement. Catch every exception and map it to `failed` / `null`.
- [ ] **Step 4:** Run again. Expected: PASS.
- [ ] **Step 5: Commit** `feat(update): AppUpdateService over gulf/app_update channel`.

### Task 2: Update widgets, strings, and placement

**Files:**
- Create: `lib/widgets/check_for_updates.dart`
- Modify: `lib/l10n/translations.dart` (en + ar)
- Modify: `lib/screens/profile_screen.dart` (tile after Privacy Policy, ~line 307)
- Modify: `lib/screens/admin_dashboard_screen.dart` (app bar `actions`, before `LanguageToggleButton`)
- Test: `test/check_for_updates_test.dart`

**Interfaces:**
- Consumes: Task 1.
- Produces:
  - `CheckForUpdatesTile({AppUpdateService? service})`: a `ListTile` with an orange `Icons.system_update` icon, title `checkForUpdates`, and subtitle `currentVersionIs` `{version}` once known.
  - `CheckForUpdatesButton({AppUpdateService? service})`: an `IconButton` with tooltip `checkForUpdates` and an orange icon.
  - Both render `SizedBox.shrink()` when `!service.isSupported`.

**Strings:**

| Key | English | Arabic |
|---|---|---|
| `checkForUpdates` | Check for updates | البحث عن تحديثات |
| `currentVersionIs` | Version {version} | الإصدار {version} |
| `upToDate` | You're on the latest version ({version}) | لديك أحدث إصدار ({version}) |
| `updateDownloading` | Downloading the update… | جارٍ تنزيل التحديث… |
| `updateNotTester` | This device isn't signed in as an invited tester | هذا الجهاز غير مسجّل كمختبِر مدعو |
| `updateNetwork` | No connection. Check your internet and try again | لا يوجد اتصال. تحقق من الإنترنت وحاول مرة أخرى |
| `updateFailed` | Couldn't check for updates. Try again | تعذّر البحث عن تحديثات. حاول مرة أخرى |

- [ ] **Step 1: Write failing tests** with a `_FakeService` whose `checkAndUpdate` returns a `Completer` future and counts calls:
  - `'tile shows the current version'`: finds `Version 1.0.6 · 108`.
  - `'tapping shows a spinner and a second tap is ignored'`: one `CircularProgressIndicator`; calls == 1 after two taps.
  - `'up to date shows the version in a snackbar'`: finds `You're on the latest version (1.0.6 · 108)`.
  - `'started, notTester, network and failed each show their message'`: table-driven.
  - `'cancelled shows nothing and returns to idle'`: `find.byType(SnackBar)` finds nothing, and there's no spinner.
  - `'leaving the screen mid-check does not throw'`: pump the tile, tap, replace the tree with `SizedBox()`, complete the future, then `tester.takeException()` is null.
  - `'hidden when not supported'`: there's no `Icons.system_update`.
  - `'icon button has the tooltip and runs the same check'`.
- [ ] **Step 2:** Run `flutter test test/check_for_updates_test.dart`. Expected: FAIL.
- [ ] **Step 3:** Implement. Put the shared logic in a private mixin `_UpdateCheck` on `State`:
  - a busy flag;
  - the outcome → message switch;
  - `mounted` checks;
  - `Haptics.light` on tap if `lib/motion/haptics.dart` has it.
- [ ] **Step 4:** Add the strings and place the widgets in both screens.
- [ ] **Step 5:** Run `flutter test`, `flutter analyze --fatal-infos` and `dart format --set-exit-if-changed lib test`. Expected: all clean.
- [ ] **Step 6: Commit** `feat(update): Check for updates on Profile and admin app bar`.

### Task 3: Android bridge

**Files:**
- Modify: `android/app/build.gradle.kts`: add `implementation("com.google.firebase:firebase-appdistribution")`. If the BoM doesn't carry it, use the explicit latest version.
- Modify: `android/app/src/main/kotlin/com/gulflimousine/travel/MainActivity.kt`

**Interfaces:**
- Consumes: the channel contract in Global Constraints.

- [ ] **Step 1:** In `configureFlutterEngine`, register `MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "gulf/app_update")`.
  - `currentVersion`: return `PackageInfo` versionName and `longVersionCode` (API 28+, else `versionCode`).
  - `check`:
    1. `isTesterSignedIn` → if not, `signInTester()`.
    2. Then `checkForNewRelease()`. A null release replies `upToDate`.
    3. Otherwise call `updateApp()` and reply `started` immediately. Use a reply-once guard.
  - Failures map `FirebaseAppDistributionException.errorCode`:
    - `AUTHENTICATION_CANCELED` and `INSTALLATION_CANCELED` → `cancelled`;
    - `AUTHENTICATION_FAILURE` → `notTester`;
    - `NETWORK_FAILURE` and `DOWNLOAD_FAILURE` → `network`;
    - `UPDATE_NOT_AVAILABLE` → `upToDate`;
    - anything else → `failed`.
- [ ] **Step 2:** Build with `flutter build apk --release --build-number=9`. Expected: `✓ Built`. This compiles the Kotlin and resolves the dependency.
- [ ] **Step 3: Commit** `feat(update): Android bridge to Firebase App Distribution`.

### Task 4: CI on push to main, and setup guide

**Files:**
- Modify: `.github/workflows/distribute-android.yml`
- Create: `docs/in-app-updates.md` (the owner's one-time setup: secrets, tester group, API)

- [ ] **Step 1:** Workflow changes:
  - Add `push: branches: [main]`.
  - Recipients:
    - `--groups "$FIREBASE_TESTER_GROUPS"` (from `vars.FIREBASE_TESTER_GROUPS`) when it's set;
    - `--testers` when `inputs.testers` is given;
    - error if neither is set.
  - Build with `--build-number=$((100 + GITHUB_RUN_NUMBER))`.
  - Release notes: `inputs.release_notes`, or on push the head commit subject.
  - The signing step now `exit 1`s with a clear `::error::` when `ANDROID_KEYSTORE_BASE64` is missing.
  - Update the header comment.
- [ ] **Step 2:** Validate the YAML with `python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" .github/workflows/distribute-android.yml`. Expected: no error. Re-read the trigger and recipient logic against Review Focus 5.
- [ ] **Step 3:** Write `docs/in-app-updates.md`:
  1. The four `ANDROID_KEYSTORE_*` secrets (values handed over privately, never in the repo).
  2. `FIREBASE_DEPLOY_SERVICE_ACCOUNT`, with the "Firebase App Distribution Admin" role.
  3. Create the Firebase group `testers`, then set the repo variable `FIREBASE_TESTER_GROUPS=testers`.
  4. Enable "Firebase App Testers API" in Google Cloud for `gulf-limousine-travel-1d4c7`.
  5. What testers see on first tap.
- [ ] **Step 4: Commit** `ci(distribute): build and send on every push to main`.
