# In-app updates: one-time setup

The app has a **Check for updates** button: a row on the customer Profile
screen, and an icon in the admin dashboard's top bar. It installs the newest
build sent through Firebase App Distribution. Every push to `main` builds and
sends a new version automatically, through
`.github/workflows/distribute-android.yml`.

For that to work, the project owner does the following once.

## 1. Signing key secrets (GitHub)

Every build must be signed with the **same key**, or Android refuses to
install it over the app testers already have.

GitHub → repo → Settings → Secrets and variables → Actions → **New repository
secret**. Add these four, using the values handed over privately (never
commit them):

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | base64 of the keystore file |
| `ANDROID_KEYSTORE_PASSWORD` | keystore password |
| `ANDROID_KEY_ALIAS` | key alias |
| `ANDROID_KEY_PASSWORD` | key password |

The key's SHA-1 and SHA-256 are already registered in Firebase, so Google
sign-in keeps working.

Keep a safe copy of the keystore file, for example in a password manager.
If it's lost, every tester has to uninstall and reinstall once.

> The current key is a development key. Before publishing to a store, create
> a proper release key, register its SHA-1/SHA-256 in Firebase, and replace
> these secrets.

## 2. Firebase service account (GitHub)

1. Google Cloud console → IAM & Admin → Service accounts, project
   `gulf-limousine-travel-1d4c7`.
2. Create (or reuse) a service account.
3. Grant it the role **Firebase App Distribution Admin**.
4. Keys → Add key → JSON.
5. Paste the whole JSON as the secret `FIREBASE_DEPLOY_SERVICE_ACCOUNT`.

If you add it as an *environment* secret instead, put it in the
`firebase-production` environment.

## 3. Tester group (Firebase + GitHub)

1. Firebase console → App Distribution → **Testers & Groups**.
2. Create a group with the alias `testers`, and add every customer and admin
   email.
3. GitHub → Settings → Secrets and variables → Actions → **Variables** tab →
   New repository variable: `FIREBASE_TESTER_GROUPS` = `testers`.

New people only need to be added to the group. They get an invite email, and
from then on every build.

## 4. Tester API (Google Cloud)

Google Cloud console → APIs & Services → Library → search for **Firebase App
Testers API** → Enable, for project `gulf-limousine-travel-1d4c7`.

## What testers see

1. **First tap:** a browser page asks them to sign in with the Google account
   their invite went to. They only do this once.
2. **"You're on the latest version (1.0.6 · 108)"** if nothing is newer.
3. Otherwise **"Downloading the update…"**, then Android's
   **"Install update?"** screen.
   - The first time, Android may ask to allow installs from this app.
     That's normal for tester builds.
4. **"This device isn't signed in as an invited tester"** means the account
   isn't in the tester group.

The button is hidden on iPhone and web.

## Checking it worked

After the setup, any push to `main` (except docs-only changes) shows a green
run under Actions → **Send Android build to testers**. You can also start the
workflow by hand there.
