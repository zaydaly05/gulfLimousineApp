# Quality attributes

The non-functional requirements of the app: how each one is met, and what
proves it. Known limits are at the end.

| Attribute | How it is met | Proof |
|---|---|---|
| **Security** | Firestore rules decide who may read and write what. Online payments are priced on the server from the database, never from the request, and Paymob's callbacks must carry a valid signature. Payment secrets live only on the server. HTTPS only; security headers on the website | `firestore_tests/`, `payments_server/test/` |
| **Performance** | Long lists load page by page. Photos are requested and decoded at the size shown. The website is compressed and starts downloading the app at once | `test/core/image_decode_test.dart`, `test/core/cloudinary_url_test.dart` |
| **Reliability** | Uploads, sign-in, the assistant and payments have time limits, on the phone and on the server. Side tasks such as notifications can fail without failing the booking. A piece of a screen that breaks shows a short message and the rest stays usable | `test/core/errors/`, `payments_server/test/` |
| **Usability** | Every form explains what is wrong next to the field. Errors are in plain words, never technical text. The website shows a loading screen, and offers a retry if it can't load | `test/core/validators_test.dart`, `test/core/friendly_error_test.dart` |
| **Accessibility** | Labelled buttons, readable contrast and big enough tap areas on shared widgets. Forms fit small phones with large text. Animations respect the phone's reduced-motion setting | `test/core/accessibility_test.dart`, `test/core/widgets/large_text_test.dart`, `test/core/motion/` |
| **Localisation** | English and Arabic, with right-to-left layout and translated dates | `test/core/l10n/` |
| **Maintainability** | MVVM with one direction of dependencies (see [architecture.md](architecture.md)), checked by tests | `test/architecture/` |
| **Testability** | View models take their repositories as parameters, so they are tested without Firebase | `test/features/` |
| **Portability** | One code base for Android, iOS and the web. Android and iOS are built automatically | `.github/workflows/` |
| **Deployability** | Checks run on every change. Testers get a new Android build after each merge. The website always serves its newest version, because browsers check for a new one on each visit | `.github/workflows/`, `firebase.json` |

## Known limits

- The assistant and the odometer reading call Google's AI from the app;
  moving these calls to a server is the next security step.
- Uploaded photos and videos are opened by link, not by signing in.
- Errors on customers' phones are not reported to the developers; that needs
  a service such as Crashlytics.
- The Android build is signed for testing, not for the Play Store.
