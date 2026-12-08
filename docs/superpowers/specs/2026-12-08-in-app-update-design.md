# In-app "Update" button — design

## Intent
Testers (customers and admins) get the app through Firebase App Distribution
invites. They want one button inside the app that installs the newest build,
and a new build should exist automatically whenever `main` on GitHub changes,
without anyone building by hand.

## Goals
- An **Update** control for customers and admins that, when tapped:
  - says "You're on the latest version" when nothing newer exists, or
  - downloads the newer build and shows Android's "Install update?" screen.
- Every push to `main` builds a signed APK and sends it to the tester group,
  with a build number that always goes up.
- Updates install over the existing app (same signing key), so testers keep
  their data and never have to uninstall.

## Non-goals
- No automatic "update available" pop-up on launch (button only, as asked).
- No iOS / web support: the button is hidden there (no signed iOS builds exist).
- No Galaxy Store / Play support. The App Distribution SDK must be removed
  (or put behind a build flavor) before any store release.

## Anti-goals
- A tap that silently does nothing, or spins forever.
- An update that Android rejects because it was signed with a different key.
- Tester emails committed to this public repo.

## Approaches considered
- **A. Firebase App Distribution in-app update SDK — chosen.** It's the official
  Android SDK (`updateIfNewReleaseAvailable()`). It handles the version check,
  tester sign-in, download and install prompt itself. No hosting is needed, and
  only invited testers ever see builds.
  - Cost: a small Kotlin bridge, because there's no FlutterFire plugin.
  - Cost: a one-time Google sign-in per tester on their first tap.
- B. Our own check plus an APK host. Rejected: it's more code, needs the
  "install unknown apps" permission, and the download link would leak to
  anyone who found it.
- C. The button opens the App Tester page. Rejected: it doesn't actually
  update when tapped.

## Design

### Android side
- Add `com.google.firebase:firebase-appdistribution` to `android/app/build.gradle.kts`.
- `MainActivity.kt` exposes a `MethodChannel("gulf/app_update")` with:
  - `check()`, which calls `updateIfNewReleaseAvailable()`. It reports `started`
    when a newer release begins downloading/installing, `upToDate` when there's
    none, and an error code otherwise (`notTester`, `network`, `cancelled`,
    `unknown`).
  - `currentVersion()`, which returns the versionName and versionCode.

### Dart side
- `lib/services/app_update_service.dart` wraps the channel behind a typed
  result. It's injectable for tests.
- `isSupported` is true only on Android.

### UI
- **Customer:** a "Check for updates" tile on the Profile screen, near Logout,
  showing the current version as its subtitle.
- **Admin:** a system-update icon in the admin dashboard app bar, next to
  Logout, with a tooltip.
- While checking, the control shows a spinner and ignores taps.
- Results show as a snackbar:
  - latest → "You're on the latest version (1.0.6 · 108)";
  - not a tester → "This device isn't signed in as a tester";
  - error → "Couldn't check for updates. Try again."
- All strings are in English and Arabic.
- Haptics and motion use the existing motion kit.

### CI (`.github/workflows/distribute-android.yml`)
- Add a `push: branches: [main]` trigger and keep the manual run.
- On push, send to the Firebase tester group(s) named in the repo variable
  `FIREBASE_TESTER_GROUPS` (`--groups`). Manual runs may still pass emails.
- Build number: `--build-number=$((GITHUB_RUN_NUMBER * 100 + GITHUB_RUN_ATTEMPT))`, so it is always
  higher than today's 8.
- Release notes: the merged commit's subject line.
- Signing is now required: the workflow fails if the keystore secrets are
  missing, instead of falling back to a debug key, because a different key
  means updates won't install.

### Signing key (my call)
- Builds sent so far were signed with this build machine's key. It's
  temporary and will disappear when this session ends.
- I'll save that same key as the `ANDROID_KEYSTORE_*` GitHub secrets. Builds
  from CI will then install over the app testers already have, and Google
  sign-in keeps working, because that key's SHA-1/SHA-256 are already
  registered in Firebase.
- It's a development-grade key. Before any store release, make a proper one.

## One-time setup (owner, in consoles)
1. GitHub repo secrets: `FIREBASE_DEPLOY_SERVICE_ACCOUNT` (a service-account
   JSON with the "Firebase App Distribution Admin" role), plus the four
   `ANDROID_KEYSTORE_*` values I provide.
2. Firebase console → App Distribution → Testers & Groups: create a group
   (e.g. `testers`) and add everyone. Set the repo variable
   `FIREBASE_TESTER_GROUPS=testers`.
3. Google Cloud: enable the "Firebase App Testers API" for the project.

## Tests
- Widget tests with a fake update service cover each outcome:
  - spinner, and double-tap ignored;
  - latest, not a tester, error, and started messages;
  - hidden when unsupported;
  - shown in both the Profile screen and the admin app bar.
- The Kotlin bridge is verified by a real device run on the first CI build.

## Left to the builder
- Exact icon choice, tile placement order, and snackbar styling, all within
  the existing theme.
