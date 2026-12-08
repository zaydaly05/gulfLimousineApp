# Architecture

This guide says where code lives and how the layers depend on each other,
so a new feature has an obvious home.

## Layers

```
lib/
  screens/   UI: one file per screen. Shows data, handles taps.
  widgets/   UI building blocks shared by several screens.
  motion/    Animation kit (durations, curves, transitions).
  theme/     Colours and text styles.
  l10n/      English/Arabic strings: context.t('key').

  services/  Business rules: booking, payments, notifications, updates.
  data/      Repositories: the only code that talks to Firestore/Auth.
  models/    Plain data classes.
  utils/     Small pure helpers (dates, validation, formatting).
  config/    Keys and app constants.
```

Dependencies point one way:

```
screens / widgets  ─▶  services  ─▶  data  ─▶  Firebase
        └──────────────────────────▶  data
```

- **Screens and widgets never call Firebase directly.** No
  `FirebaseFirestore.instance`, `FirebaseAuth.instance` or `.collection(`
  in `lib/screens` or `lib/widgets`. The test
  `test/architecture/ui_data_boundary_test.dart` fails the build if one
  appears.
- **Repositories (`lib/data`) only read and write.** They hold no business
  rules. One repository per collection, for example `CarRepository` or
  `BookingRepository`. Collection names live in `Collections`.
- **Services hold the rules** that span collections or call outside
  systems, such as pricing a booking, paying, or sending a notification.

## Repositories

```dart
class CarRepository extends FirestoreRepository {
  CarRepository([super.db]);               // inject a fake in tests
  static CarRepository instance = CarRepository(); // app-wide default

  QueryStream watchAll() => db.collection(Collections.cars).snapshots();
}
```

- **Screens use `CarRepository.instance`.**
- **Tests build `CarRepository(FakeFirebaseFirestore())`.** See
  `test/data/repositories_test.dart`.
- **Stream fields are created once,** as `late final` fields, not in `build()`.
  A new stream on every rebuild resets the `StreamBuilder` and flashes a
  spinner.

## Adding a feature

1. **Data:** add a query or write method to the right repository. Add a new
   repository only for a new collection, and add a test with
   `FakeFirebaseFirestore`.
2. **Rules:** if the feature has logic beyond "read this, show that", put it
   in a service, so it can be tested without a widget.
3. **UI:** a screen in `lib/screens`. Pieces reused elsewhere go in
   `lib/widgets`. Keep screens small: if a file passes roughly 400 lines,
   split its sections into private widgets or their own files.
4. **Text:** every string goes in `lib/l10n/translations.dart`, in both
   `en` and `ar`.
5. **Checks before a PR:** `flutter analyze --fatal-infos`,
   `dart format --set-exit-if-changed lib test`, `flutter test`.

## Conventions

- **Naming:** files use `snake_case`. Screens end in `_screen.dart`.
  Repositories end in `_repository.dart`, services in `_service.dart`.
- **Errors:** show them with `ScaffoldMessenger.of(context).showError(e)`
  (`widgets/app_feedback.dart`), which turns any error into a friendly
  message.
- **Async in widgets:** check `mounted` after every `await` before using
  `context` or `setState`.
- **Comments:** explain *why*, not *what*.
