# Architecture

This guide says where code lives and how the layers depend on each other,
so a new feature has an obvious home.

## Folders

```
lib/
  main.dart
  core/              Shared by every feature. Never imports a feature.
    mvvm/            ViewModel, ViewModelBuilder, PagedListViewModel, LiveValueViewModel
    widgets/         Shared UI: status pills, skeletons, errors, NetworkPhoto, LoadMore
    services/        Platform services: notifications, biometrics, uploads, updates, launchers
    errors/          friendlyError, UserFacingException, bestEffort
    l10n/ motion/ theme/ utils/ config/
  data/              Repositories (the only code that talks to Firestore or local storage) and plain models.
                     Never imports a feature.
  features/
    <feature>/       auth, bookings, trips, payments, fleet, admin, home, profile,
                     complimentary, traffic_violations, reviews, notifications, notes, support
      views/         Screens. Draw state, forward taps. No logic, no Firebase.
      view_models/   Screen state and actions (MVVM). No widgets, no BuildContext.
      widgets/       Pieces of this feature's screens.
      models/        Typed views of this feature's documents (Booking, Payment).
      services/      This feature's business rules.
      utils/         Small pure helpers used by this feature.
```

Tests mirror the same folders under `test/`.

## MVVM

Each screen is a **view** plus, when it holds state, a **view model**:

```
View (widget)  ──reads state / calls actions──▶  ViewModel  ──▶  Repository / Service  ──▶  Firebase
     ◀────────────── notifyListeners() ──────────────┘
```

```dart
// view_models/manage_bookings_view_model.dart
class ManageBookingsViewModel extends PagedListViewModel<Booking> {
  ManageBookingsViewModel({BookingRepository? repository, super.pageSize, ...})
    : super((limit) => (repository ?? BookingRepository.instance)
          .watchNewest(limit: limit)
          .map((s) => [for (final d in s.docs) Booking(d.id, d.data())]));

  Future<void> deleteBooking(String id) => _delete(id);
}

// views/manage_bookings.dart
ViewModelBuilder<ManageBookingsViewModel>(
  create: ManageBookingsViewModel.new,
  builder: (context, vm) => vm.isLoading ? const SkeletonList(...) : ...,
)
```

- **State management is Provider.** View models are `ChangeNotifier`s;
  `ViewModelBuilder` supplies one with `ChangeNotifierProvider` and rebuilds
  with `Consumer`. The app's language (`LocaleService`) is provided at the
  root in `main.dart`.
- **Local storage:** `TripNoteRepository` keeps trip notes on the phone in
  SharedPreferences, with create, read, update and delete.
- **View models take their repositories as optional constructor
  arguments**, so tests pass `BookingRepository(FakeFirebaseFirestore())`
  (see `test/features/bookings/manage_bookings_view_model_test.dart`).
- **Dialogs, navigation and snack bars stay in the view;** the view model
  only does the work and throws on failure.
- **Lists that grow** (bookings, payments) use `PagedListViewModel`: they
  stream the newest 25, and `LoadMoreListener` widens the window as the
  user scrolls. Never stream a whole growing collection to a screen.
- **One live document** uses `LiveValueViewModel` (see
  `TripLiveViewModel`).
- **Typed models** (`Booking`, `Payment`) hold the field fallbacks for
  older documents in one place; screens read `booking.pickupAddress`, not
  `data['pickupLocation']['address']`.

Every screen under `lib/features/*/views/` and every widget under
`widgets/` gets its data through a view model.
`test/architecture/ui_data_boundary_test.dart` fails if one imports a
`data/*_repository.dart` file, touches `Repository.instance`, or opens a live
query (`.snapshots()`, `Service.watch…()`).

- Forms that share a car-and-dates picker (new booking, grant gift) extend
  `CarDatesFormViewModel`.
- A view model that follows several live queries mixes in `Subscriptions`
  (`lib/core/mvvm/subscriptions.dart`) and works its figures out once per
  change, not on every rebuild.
- The admin dashboard's stat grid, charts and recent bookings share one
  `AdminDashboardViewModel` (one listener per collection). The customer home
  uses `CustomerDashboardViewModel`, with one listener for the customer's
  bookings. Charts take plain data (null while loading) and hold no streams.

## Dependency rules

- **Views, view models and widgets never call Firebase directly.** No
  `FirebaseFirestore.instance`, `FirebaseAuth.instance` or `.collection(`
  outside `services/` folders and `lib/data`.
- **`core` and `data` never import a feature.** A feature error that
  should reach the user implements `UserFacingException` instead of core
  knowing about it.
- Both rules are checked by `test/architecture/ui_data_boundary_test.dart`.
- **Repositories (`lib/data`) only read and write.** One per collection;
  collection names live in `Collections`.
- **Services hold the rules** that span collections or call outside
  systems:

  | Service | Owns |
  |---|---|
  | `bookings/services/booking_service.dart` | creating, editing, cancelling bookings; manual payments; agreements |
  | `trips/services/trip_service.dart` | chauffeur/status notifications, live GPS and geofence, engine kill-switch |
  | `trips/services/rental_inspection_service.dart` | odometer readings, condition videos, extra-km settlement |
  | `bookings/services/booking_access.dart` | `loadOwnedBooking` / `requireAdmin` guards the services share |

- **Notifications go through `InboxRepository`** (`notifyUser`,
  `notifyAdmins`). Wrap side writes that must not fail the main action in
  `bestEffort(...)` (`core/errors/best_effort.dart`).

## Repositories

```dart
class CarRepository extends FirestoreRepository {
  CarRepository([super.db]);               // inject a fake in tests
  static CarRepository instance = CarRepository(); // app-wide default

  QueryStream watchAll() => db.collection(Collections.cars).snapshots();
}
```

- **App code uses `CarRepository.instance`** (view models take it as a default).
- **Tests build `CarRepository(FakeFirebaseFirestore())`.** See
  `test/data/repositories_test.dart`.
- **Stream fields are created once,** as `late final` fields, not in `build()`.
  A new stream on every rebuild resets the `StreamBuilder` and flashes a
  spinner.

## Where screens' pieces live

Big screens keep only layout; their sections live in the feature's
`widgets/` folder:

| Screen | Sections |
|---|---|
| `admin/views/admin_dashboard_screen.dart` | `admin/widgets/dashboard/` and `admin/widgets/charts/` |
| `home/views/dashboard_screen.dart` (customer) | `home/widgets/customer_dashboard_sections.dart` |
| `bookings/views/manage_bookings.dart` | `bookings/widgets/admin_booking_card.dart` |
| `bookings/views/booking_page.dart` | `bookings/widgets/` (fleet picker, form rows, price summary) |
| `bookings/views/edit_booking_screen.dart` | `bookings/widgets/edit_booking_panels.dart` |
| `bookings/views/my_bookings_screen.dart` | `bookings/widgets/booking_card.dart` with its details and actions; what a customer may do next is decided in `bookings/utils/booking_progress.dart` |
| `complimentary/views/complimentary_rentals_screen.dart` | `complimentary/widgets/` (totals header, gift card) |
| `payments/views/view_payments.dart` | `payments/widgets/payment_card.dart` |
| `traffic_violations/views/traffic_violations_screen.dart` | `traffic_violations/widgets/`; filter rules in its `services/` |
| `profile/views/profile_screen.dart` | `profile/widgets/` |
| `auth/views/login_screen.dart` | `auth/widgets/login_widgets.dart`; sign-in logic in `auth/services/login_service.dart` |

Shared pieces for the black admin screens, so no screen draws its own:

| Need | Use |
|---|---|
| Ask before deleting or signing out | `confirmDelete`, `showConfirmDialog` (`core/widgets/confirm_dialog.dart`) |
| Form fields, dropdowns, pickers, submit button | `core/widgets/dark_form_fields.dart` |
| Totals and filter chips above a list | `core/widgets/dark_summary.dart` |

The assistant is split by job: `support/services/assistant_prompt.dart` (what
the AI is told), `assistant_data.dart` (the live data it answers from) and
`gemini_chat_service.dart` (asking the AI and streaming its answer).

Open another page with `openPage(context, const SomeScreen())`
(`core/utils/navigation.dart`).

## Motion

Use the kit in `lib/core/motion` (`motion.dart`), never raw
durations or curves. Everything in it respects the phone's reduce-motion
setting.

| Situation | Use |
|---|---|
| A list of documents | `ListCascade` around the list, each item in `FadeSlideIn(key: ValueKey(doc.id), index: i)` |
| Loading a list | `SkeletonList(itemHeight: …)` instead of a spinner |
| A form or detail screen | `EntranceCascade(children: …)`, or `children: cascadeIn([...])` in a ListView |
| A tappable card | `Pressable(onTap: …)`, or `Pressable(scalesChildTaps: true)` around an InkWell/ListTile |
| Swapping one state for another | `MotionSwitcher(childKey: …, child: …)` |
| A number that matters | `CountUpText(value: n)`; money that changes: `RollingAmount` |
| A chart | `ChartReveal(style: …)` around it; draws in when scrolled to |
| A photo in a list / on a page | `Parallax` / `PhotoSettle` |
| Drawing the eye once | `PulseHalo`, `IconPop`; a rejected form: `ShakeOnError` |
| Brand moments | `LimousineDrive` (home, intro), `Confetti` (confirmed payment) |
| Toggles, chips, selections | `Haptics.selection()`; confirmed payments `Haptics.success()` |

Style: smooth and calm. Nothing bouncy, nothing over ~450 ms on routine
screens, never block input while animating. Decorative scenes may run longer
(`MotionTokens.scene`), but play once (`OneShot`) and never loop.

## Adding a feature

1. **Folder:** `lib/features/<feature>/` with only the subfolders it needs.
2. **Data:** add a query or write method to the right repository in
   `lib/data`, with a test using `FakeFirebaseFirestore`. A new repository
   only for a new collection. Lists that grow need a `limit`.
3. **Rules:** logic beyond "read this, show that" goes in the feature's
   `services/`, so it can be tested without a widget.
4. **View model:** screen state and actions in `view_models/`, tested with
   plain unit tests.
5. **View:** `views/<name>_screen.dart` with `ViewModelBuilder`. Pieces in
   `widgets/`. If a file passes roughly 400 lines, split it.
6. **Shared?** Only move something to `lib/core` once a second feature
   needs it.
7. **Text:** every string goes in `lib/core/l10n/translations.dart`, in
   both `en` and `ar`.
8. **Checks before a PR:** `flutter analyze --fatal-infos`,
   `dart format --set-exit-if-changed lib test`, `flutter test`.

## Conventions

- **Naming:** files use `snake_case`. Screens end in `_screen.dart`,
  view models in `_view_model.dart`, repositories in `_repository.dart`,
  services in `_service.dart`.
- **Imports:** sorted (`directives_ordering`); relative inside `lib`.
- **Errors:** show them with `ScaffoldMessenger.of(context).showError(e)`
  (`core/widgets/app_feedback.dart`), which turns any error into a friendly
  message.
- **Async in views:** check `mounted` after every `await` before using
  `context` or `setState`.
- **Comments:** explain *why*, not *what*.
