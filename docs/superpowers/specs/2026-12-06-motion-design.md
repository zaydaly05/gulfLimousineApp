# Motion, animations and transitions — design

Date: 2026-12-06 · App: Gulf Limousine (Flutter, `lib/`)

## Intent

Make the app feel premium and alive, like a high-end car brand's app, so
customers booking a limousine feel the luxury before the car arrives. Today
the app has almost no motion: one intro video fade, an intro→login fade, and
57 plain `MaterialPageRoute` pushes that all look the same. Lists, numbers,
statuses and success moments appear instantly. There is no haptic feedback
and no reduce-motion handling.

## Decisions made by the owner

| Topic | Choice |
|---|---|
| Feel | **Smooth & luxurious**: slow, graceful easing; soft fades and glides; never bouncy or springy |
| Where | **All four areas**: screen transitions; car browsing → booking; intro & login; dashboard & feedback |
| How much | **Balanced**: noticeable on key moments (first open, choosing a car, payment success), subtle everywhere else, never slows anyone down |
| Haptics | **Yes, key moments**: light tick on toggles/selections; firmer on booking confirmed / payment success |
| Build with | Google's **`animations`** package + a small in-app motion kit |
| Car → booking | **Card expands to a full page**: tapping Rent expands the car card into a full-screen booking page; photo stays on top |
| Back from payment | **Returns to the filled booking form** (dates, locations, colours kept). Today Back goes to the car list; this is an intended behaviour change |
| Celebration | **Only confirmed payments** get the full celebration (card payment, cash booking). Pending transfers (InstaPay, wallet: "submitted, waiting for check") and traffic-ticket payments get a calm version |

## Goals

1. One consistent motion language across the whole app (shared durations and curves).
2. Every screen change uses a branded transition instead of the default.
3. Three signature moments that feel special: the first open (intro/login),
   choosing a car (card → booking page), and payment success.
4. Small life everywhere else: lists cascade in, numbers count up, status
   changes cross-fade, loading shows a shimmer instead of spinners where
   content shape is known.
5. Haptics on key moments.

## Non-goals

- No redesign of layouts, colors or copy (motion only, plus the booking sheet
  becoming a page).
- No Lottie/Rive or designed animation files.
- Admin-only screens get the shared transitions and list cascade, but no
  bespoke signature moments.
- No change to booking logic, pricing, availability or payment flows.

## Anti-goals (would be a failure even if it "works")

- Anything bouncy, springy, wobbly or overshooting. It breaks the luxury feel.
- Motion that makes a common task slower: no transition over ~400 ms on
  routine navigation; nothing ever blocks input while animating; repeat
  visits don't replay long entrance sequences.
- Jank: dropped frames on mid-range Android. Animate only transform/opacity
  where possible, no animated blur on large areas.
- Breaking the accessibility pass (PR #29): motion must not hide content
  from screen readers, shrink tap targets, or truncate text at large scales.

## Constraints

- **Reduce motion:** read `MediaQuery.disableAnimationsOf(context)` at build
  time (never from app state). When on: transitions become a short
  cross-fade (≤150 ms), stagger/count-up/shimmer/zoom are skipped (content
  appears in its final state), and **haptics still fire**.
- Flutter 3.x, Material 3, the existing `AppTheme` (black `#000000`, accent
  orange `#FF8C00`, black text on orange).
- RTL (Arabic) must mirror horizontal motion.
- Existing tests (63) keep passing; `flutter analyze` adds no new issues.
- Web and desktop builds exist; motion must not break them (haptics are
  no-ops there).

## Approaches considered

1. **`animations` package + in-app motion kit (chosen).** The Flutter team's
   package gives polished, standard Material motion patterns:
   `SharedAxisTransition`, `FadeThroughTransition`, `OpenContainer`
   (container transform). The motion kit adds the brand timings, the
   reduce-motion switch, stagger/count-up helpers and haptics. Best quality
   for the effort; one small, maintained dependency.
2. **Built-in Flutter only.** No dependency, but container transform and
   shared-axis would be hand-built: more code for the same result.
3. **Add Lottie as well.** Richest visuals, but needs designed animation
   files and adds size. Rejected for now; can be layered on later.

For car → booking: **(a) the card expands into a full booking page
(chosen)** via `OpenContainer`, versus (b) keeping the bottom sheet and
animating inside it. Flutter's Hero only flies between full pages, so a
true "card becomes the booking screen" moment requires the page.

## The design

### 1. Motion kit (`lib/motion/`)

- **Tokens:** durations `short` 150 ms, `medium` 300 ms, `long` 450 ms,
  `signature` 700 ms (signature moments only); curves:
  `Curves.easeOutCubic` for entrances, `Curves.easeInOutCubic` for
  transitions, `Curves.easeInCubic` for exits. No overshoot curves anywhere.
- **`resolveMotion(context, …)`:** single place that returns the reduced
  variant when `disableAnimations` is on.
- **Haptics helper:** `Haptics.selection()` (light; toggles, chips, date
  picks, favorite) and `Haptics.success()` (firmer; booking confirmed,
  payment success). Wraps `HapticFeedback`; no-op on web/desktop.
- **Reusable widgets:** `FadeSlideIn` (entrance: fade + 16 px rise),
  `StaggeredList` helper (≈40 ms between items, first ~8 items only, plays
  once per screen visit), `CountUpText` (tabular figures, ~600 ms),
  `ShimmerBox` (subtle grey sweep placeholder).

### 2. Screen transitions (all routes)

- Set `pageTransitionsTheme` in `AppTheme` so every `MaterialPageRoute`
  uses a **shared-axis (horizontal)** transition: new screen fades in while
  gliding a short distance; mirrors in RTL. This covers all 57 pushes
  without editing each call site.
- Top-level swaps (login ↔ dashboard, `AuthGate` results, tab-like
  switches, `pushReplacement`/`pushAndRemoveUntil`) use **fade-through**.
- Modal sheets and dialogs keep their native motion but use the kit's
  curves where configurable.

### 3. Car browsing → booking (signature moment)

- `RentBottomSheet`'s content becomes a full-screen **booking page**
  (same form, same state logic) with the car photo as a header at the top.
- In `cars_screen.dart` the car card is wrapped in `OpenContainer`:
  tapping **Rent** expands the card into the booking page (container
  transform, `long` 450 ms, every time); back collapses it into the card
  (`medium` 300 ms). *Builder's call (reviewer question):* not
  `signature` 700 ms, because customers compare several cars per visit
  and 1.4 s per round trip would break "never slows anyone down".
- **Proceed to payment** pushes `PaymentScreen` on top of the booking
  page (shared-axis). The booking page stays underneath, so Back from
  payment returns to the filled form; the card-collapse animation does not
  play on the way to payment. After payment completes, the existing
  success flow clears the stack as it does today.
- `favorites_screen.dart` opens the same booking page (container transform
  from its list tile, or shared-axis if the live-car fetch makes the
  transform impractical).
- Car list cards cascade in on first load (`StaggeredList`).
- Favorite heart: a gentle scale (1.0 → 1.15 → 1.0, ease, no bounce)
  plus fill cross-fade, with `Haptics.selection()`. Keeps the
  `isSelected` semantics from PR #29.
- Photos fade in when loaded instead of popping.

### 4. Intro & login (signature moment)

- Intro: keep the video; logo/brand fades and rises in after the video
  starts; a single soft light sweep crosses the brand name once.
- Intro → login: fade-through (existing fade upgraded).
- Login: title, fields and buttons stagger in once on arrival; the
  biometric/Google buttons follow last.
- The intro only appears on a cold start while signed out (from
  `AuthGate`), so its timing and video stay as they are; the new logo and
  light-sweep only layer on top. **Skip** must work immediately at any
  point of the animation. *Builder's call (reviewer question):* "later
  returns are short" applies to the login screen: its stagger is short
  (whole sequence ≤ ~500 ms) and plays on each arrival, including after
  sign-out.

### 5. Dashboard & feedback

- Stat cards stagger in; numbers count up from 0 on first load only (live
  updates afterwards change without re-counting from zero).
- Status pills cross-fade (`AnimatedSwitcher`) when a status changes.
- Loading states where the content shape is known (car list, bookings,
  dashboard stats, payments) show `ShimmerBox` skeletons instead of
  spinners; other spinners stay.
- **Payment success screen**, two variants chosen by the caller:
  - *Confirmed* (card payment success, cash booking "order confirmed"):
    check mark draws in (stroke animation), title and details rise in,
    `Haptics.success()`. This is the "booking confirmed" moment.
  - *Pending / other* (InstaPay and wallet "submitted, waiting for check",
    traffic-ticket payments): calm version, gentle fade-in only and
    `Haptics.selection()`. No celebration for something not yet approved.
  - Detecting a later admin approval in My Bookings is out of scope.
- Snackbars and empty states fade in using the kit.

### 6. Accessibility (kept from PR #29)

- Reduced motion as described under Constraints.
- Animated widgets never wrap content in `ExcludeSemantics`; entrance
  animations only change opacity/transform, so screen readers see content
  immediately.
- Count-up: the semantics value is the final number from the first frame.
- Nothing animates text size; large text scales still wrap.

### 7. Testing

- Widget tests: reduced motion makes transitions/entrances resolve to
  final state immediately; count-up announces the final value; the booking
  page opens from a car card and closes back; shimmer is replaced by
  content.
- Existing accessibility tests stay green; add a test that the booking
  page meets tap-target, label and contrast guidelines.

## Left to the builder

- Exact per-screen choice between shared-axis and fade-through for edge
  cases, within the rules above.
- Shimmer color values (must be subtle on both light and dark screens).
- File layout inside `lib/motion/` and widget names.
- Whether `RentBottomSheet` is renamed (e.g. `BookingPage`), keeping one
  implementation used by both cars and favorites screens.
- Order of delivery, so long as each step leaves the app working.
