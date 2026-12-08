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
  Each service owns one area:

  | Service | Owns |
  |---|---|
  | `BookingService` | creating, editing, cancelling bookings; manual payments; agreements |
  | `TripService` | chauffeur/status notifications, live GPS and geofence, engine kill-switch |
  | `RentalInspectionService` | odometer readings, condition videos, extra-km settlement |
  | `booking_access.dart` | `loadOwnedBooking` / `requireAdmin` guards the services share |

- **Notifications go through `InboxRepository`** (`notifyUser`,
  `notifyAdmins`). Wrap side writes that must not fail the main action in
  `bestEffort(...)` (`utils/best_effort.dart`).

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

## Where screens' pieces live

Big screens keep only layout; their sections are widgets in a folder or
file named after the screen:

| Screen | Sections |
|---|---|
| `admin_dashboard_screen.dart` | `widgets/admin_dashboard/` (stat grid, gift and ticket panels, recent bookings, drawer) |
| admin analytics | `widgets/admin_charts/` (one file per chart, shared `chart_parts.dart`) |
| `dashboard_screen.dart` (customer) | `widgets/customer_dashboard_sections.dart` |
| `my_bookings_screen.dart` | `widgets/booking_card.dart` |
| `edit_booking_screen.dart` | `widgets/edit_booking_panels.dart` |
| `complimentary_rentals_screen.dart` | `widgets/gift_totals_header.dart`, `screens/add_complimentary_rental_screen.dart` |
| `traffic_violations_screen.dart` | `widgets/traffic_violations/`; filter rules in `services/traffic_violation_filter.dart` |
| `booking_page.dart` | `widgets/booking/` (fleet picker, form rows, price summary) |
| `profile_screen.dart` | `widgets/profile/` (security card, form fields) |
| `login_screen.dart` | `widgets/login/`; sign-in logic in `services/login_service.dart` |

Open another page with `openPage(context, const SomeScreen())`
(`utils/navigation.dart`).

## Motion

Use the kit in `lib/motion` (`import '../motion/motion.dart';`), never raw
durations or curves. Everything in it respects the phone's reduce-motion
setting.

| Situation | Use |
|---|---|
| A list of documents | `ListCascade` around the list, each item in `FadeSlideIn(key: ValueKey(doc.id), index: i)` |
| Loading a list | `SkeletonList(itemHeight: …)` instead of a spinner |
| A form or detail screen | `EntranceCascade(children: …)`, or `children: cascadeIn([...])` in a ListView |
| A tappable card | `Pressable(onTap: …)`, or `Pressable(scalesChildTaps: true)` around an InkWell/ListTile |
| Swapping one state for another | `MotionSwitcher(childKey: …, child: …)` |
| A number that matters | `CountUpText(value: n)` |
| Toggles, chips, selections | `Haptics.selection()`; confirmed payments `Haptics.success()` |

Style: smooth and calm. Nothing bouncy, nothing over ~450 ms on routine
screens, never block input while animating.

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
