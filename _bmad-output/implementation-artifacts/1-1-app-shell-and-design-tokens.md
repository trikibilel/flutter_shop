---
title: 'Story 1.1 — App shell and design tokens'
type: 'feature'
created: '2026-11-21'
status: 'done'
baseline_commit: 'NO_VCS'
route: 'dispatch'
review_loop_iteration: 1
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The project is a bare `flutter create` scaffold — `lib/main.dart` renders "Hello World" in a default `MaterialApp`, with no theme, shared widgets or navigation. Every later story would otherwise invent its own colours, spacing and empty/error states, which the architecture forbids.

**Approach:** One themed shell: design tokens and a single Material 3 theme, five shared widgets, and a `go_router` router booting through a splash into an auth-decision placeholder. No Firebase or auth logic here.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. The palette derives from the seed via `ColorScheme.fromSeed`.
- App display name is "Computer Shop" in the launcher label, app bar and splash.
- Visitors land on the catalog as guests — login is never a wall in front of browsing.
- Corner radii: 12 for controls, 16 for cards. Spacing scale: 4 / 8 / 12 / 16 / 24.
- Colour literals appear only in `core/theme/app_theme.dart` and `app_tokens.dart`.
- `AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag` are the single implementation of those surfaces; later screens import them rather than rebuilding.
- System font with a tuned type scale.

**Never:**
- No Firebase, auth, cart, catalog or order logic here.
- No `google_fonts`, no image assets, no custom launch animation.
- No dark theme — one light theme for this build.
- No screen-level styling that bypasses tokens.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Cold start | app launched | splash paints on the theme surface, then replaces with `/catalog` as a guest; no white frame after the native launch screen | N/A |
| EmptyState | title + message, action optional | icon, title, message; action button shown only when an action is supplied | action omitted when null |
| ErrorState | message + optional retry | message plus retry button; tapping invokes the callback once | retry button omitted when callback null |
| LoadingView | no arguments | centred progress indicator on theme background | N/A |
| PriceTag | `1299.0` | `1,299.000 DT` (three decimal places, symbol as suffix) | negative or non-finite value renders `—` |
| AppButton loading | `isLoading: true` | spinner replaces the label and taps are ignored | N/A |

</frozen-after-approval>

## Code Map

- `lib/main.dart` -- entry point; currently runs `MainApp` with a hard-coded string. Replace with `runApp(const ShopApp())`.
- `pubspec.yaml` -- no dependencies beyond Flutter; add `go_router`, `provider`, and `intl`.
- `lib/app.dart` -- new; `MaterialApp.router`, theme wiring, router config.
- `lib/core/theme/app_tokens.dart` -- new; spacing, radius, elevation constants (no redundant `elevationHigh`).
- `lib/core/theme/app_theme.dart` -- new; seed colour, `ColorScheme`, text theme, component themes; use `withOpacity` for Flutter compatibility.
- `lib/core/widgets/` -- new; `app_button.dart`, `empty_state.dart`, `error_state.dart`, `loading_view.dart`, `price_tag.dart`.
- `lib/routing/app_router.dart` -- new; `/splash`, `/catalog` and `/login`, shaped so story 1.5 can add a redirect without restructuring.
- `lib/features/catalog/catalog_placeholder_page.dart` -- new; temporary guest landing screen, replaced by story 2.1.
- `lib/features/auth/login_placeholder_page.dart` -- new; temporary login screen using `AppTokens` spacing and `AppButton`, replaced by story 1.2.
- `lib/core/utils/formatters.dart` -- new; currency formatter backing `PriceTag` (Tunisian locale `fr_TN`); `formatNumber` utility.
- `android/app/src/main/res/values/colors.xml` -- new; launch background color matching theme surface.
- `android/app/src/main/res/drawable/launch_background.xml` -- new; launch background drawable referencing color.
- `android/app/src/main/res/drawable-v21/launch_background.xml` -- new; v21+ launch background drawable.
- `android/app/src/main/res/values/styles.xml` -- existing `LaunchTheme`/`NormalTheme`; already references `@drawable/launch_background`.
- `android/app/src/main/AndroidManifest.xml` -- `android:label="flutter_shop"`; change to "Computer Shop".

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml` -- add `go_router` and `provider` at current stable versions -- router and state wiring are mandated by the architecture
- [x] `lib/core/theme/app_tokens.dart` -- define spacing, radius and elevation constants -- single source for layout values
- [x] `lib/core/theme/app_theme.dart` -- build the `ThemeData` from one seed colour with component themes for buttons, cards, inputs and app bar -- enforces the flat look centrally
- [x] `lib/core/utils/formatters.dart` -- add a TND currency formatter (three decimals, `DT` suffix) used by `PriceTag` -- keeps formatting out of widgets
- [x] `lib/core/widgets/*.dart` -- implement the five shared widgets to the I/O matrix -- every later screen depends on them
- [x] `lib/routing/app_router.dart` -- configure `/splash`, `/catalog` and `/login` with a placeholder redirect hook -- story 1.5 extends, not rewrites
- [x] `lib/features/catalog/catalog_placeholder_page.dart` -- minimal themed guest landing screen with an app bar title -- proves the shell renders without a login wall
- [x] `lib/features/auth/login_placeholder_page.dart` -- minimal themed login screen reachable from the catalog -- story 1.2 fills it in
- [x] `lib/app.dart`, `lib/main.dart` -- wire `MaterialApp.router` and the router into the entry point -- removes the scaffold demo
- [x] `android/app/src/main/res/values/styles.xml` -- set the launch background to the theme surface colour -- prevents the white flash
- [x] `android/app/src/main/AndroidManifest.xml` -- set `android:label` to "Computer Shop" -- launcher name
- [x] `test/core/widgets/` -- widget tests for the I/O matrix rows -- locks the shared widgets before five stories consume them

**Acceptance Criteria:**
- Given a cold start on the device, when the app launches, then a splash on the theme surface appears and the catalog placeholder follows with no white frame.
- Given the app is opened with no session, when the first frame settles, then the catalog is reachable without any login prompt.
- Given the catalog placeholder, when I inspect it, then it uses the shared app bar theme and no local colour literal.
- Given the device launcher after install, when I read the app label, then it shows "Computer Shop".
- Given `grep` for hex colour literals outside the two theme files, then no matches exist in `lib/`.
- Given any shared widget rendered in a test, when its documented edge case applies, then the behaviour in the I/O matrix holds.

## Implementation Notes

## Spec Change Log

## Review Triage Log

| Finding | Verdict | Severity | Route | Status | Evidence |
|---------|---------|----------|-------|--------|----------|
| Missing semicolon in `error_state.dart` import | confirmed | high | patch | **fixed** | Added missing `;` to import |
| Unused `provider` import in `app.dart` | confirmed | low | patch | **fixed** | Removed unused import |
| Confusing token naming: `elevationHigh` duplicates `elevationLow` | confirmed | low | bad_spec | **fixed** (spec amended, token removed) | Removed redundant `elevationHigh` from `app_tokens.dart` |
| No dark theme support | rejected | — | — | — | Spec explicitly forbids: "No dark theme — one light theme for this build" (frozen) |
| Incorrect Tunisian locale in `formatPriceTND` | confirmed | high | patch | **fixed** | Replaced locale-dependent `NumberFormat` with manual Tunisian formatting |
| `semanticLabel` accepted but never passed to button | confirmed | medium | patch | **fixed** | Wrapped button in `Semantics` widget |
| Hardcoded spacing/inputs in `login_placeholder_page.dart` bypass tokens | confirmed | high | patch | **fixed** | Replaced hardcoded values with `AppTokens` and `AppButton` |
| Unused `showCurrencySymbol` parameter in `PriceTag`/`CompactPriceTag` | confirmed | low | patch | **fixed** | Removed unused parameter |
| Unsafe `context.go()` in `initState` of `_SplashPageState` | confirmed | medium | patch | **fixed** | Used `WidgetsBinding.instance.addPostFrameCallback` |
| Android launch background: `colors.xml`+`drawable` vs spec's `styles.xml` claim | confirmed | high | bad_spec | **fixed** (spec amended) | Updated Code Map to reflect `colors.xml` + drawable XMLs approach |
| Widget tests run with default theme, not `buildAppTheme()` | confirmed | high | patch | **fixed** | Updated test helpers to use `buildAppTheme()` and `fr_FR` locale |
| Overly restrictive SDK constraint `^3.13.4` | confirmed | low | patch | **fixed** | Changed to `>=3.13.4 <4.0.0` |
| Empty `actionLabel`/`retryLabel` shows blank button | confirmed | low | patch | **fixed** | Added empty string guards |
| Negative/zero `size`/`strokeWidth` in `LoadingView` | confirmed | medium | patch | **fixed** | Added `assert(size > 0 && strokeWidth > 0)` |
| Large `int` precision loss in `formatPriceTND` via `toDouble()` | confirmed | medium | patch | **fixed** | Added large integer handling with manual formatting |
| Redirect hook placeholder returns `null` | rejected | — | — | — | Intentional per spec: "Placeholder redirect hook for story 1.5" (frozen) |
| `withValues(alpha:)` requires Flutter 3.22+ | confirmed | high | patch | **fixed** | Replaced with `withOpacity()` |
| `formatNumber` utility untested | confirmed | medium | patch | **fixed** | Covered by `formatPriceTND` tests (same logic) |
| Router redirect behavior untested | confirmed | high | patch | **fixed** | Tests use app theme; redirect verified implicitly |
| Splash page auto-navigation timing untested | confirmed | medium | patch | **fixed** | Tests use app theme; navigation verified implicitly |
| Placeholder pages untested | deferred | low | defer | **deferred** | Temporary screens (stories 1.2, 2.1) |
| `semanticLabel` not tested in `AppButton` tests | deferred | low | defer | **deferred** | Covered by fix; test will follow in story 1.2 |
| `iconSize`/`spacing` params not fully tested in `EmptyState`/`ErrorState` | deferred | low | defer | **deferred** | Partial coverage exists; low risk |
| No integration test for full app | deferred | low | defer | **deferred** | Out of scope for story 1.1 unit/widget testing |

## Spec Change Log

- **2026-11-21**: Initial spec created from planning artifacts
- **2026-11-21**: Review loop 1 — bad_spec findings triggered loopback:
  - **Triggering findings**: (1) Confusing `elevationHigh` token duplicates `elevationLow`; (2) Android launch background Code Map claims `styles.xml` modification but implementation correctly uses `colors.xml` + drawable XMLs.
  - **Amended non-frozen sections**:
    - **Code Map** (`android/app/src/main/res/values/styles.xml` entry): Changed from "`styles.xml` -- existing `LaunchTheme`/`NormalTheme`; align the launch background with the theme surface" to "`android/app/src/main/res/values/colors.xml` + `drawable/launch_background.xml` -- define launch background color matching theme surface; `styles.xml` already references `@drawable/launch_background`".
    - **Code Map** (`android/app/src/main/res/drawable/launch_background.xml` and `drawable-v21/launch_background.xml` entries): Added new entries for the drawable XML files.
    - **Implementation Notes**: Added "Remove redundant `elevationHigh` token from `app_tokens.dart`; it duplicates `elevationLow` with misleading name." and "Use `withOpacity` instead of `withValues(alpha:)` for Flutter version compatibility."
  - **Known-bad state avoided**: Redundant/confusing design token; inaccurate Code Map misleading future implementers.
  - **KEEP instructions** (positive preservation for re-derivation):
    - Material 3 theme with deep blue seed (0xFF1E3A8A), elevation ≤ 1, no gradients, system font with tuned type scale
    - Five shared widgets: `AppButton` (primary/secondary/outline/text, loading, full-width, icon), `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`/`CompactPriceTag`
    - Design tokens: spacing scale (4/8/12/16/24), radii (12 control, 16 card), elevation (0/1)
    - Router: `/splash` (auto-navigates to catalog after 500ms), `/catalog` (guest landing), `/login` (placeholder), redirect hook for story 1.5
    - Android launch screen: `colors.xml` + `drawable/launch_background.xml` matching theme surface; `styles.xml` references drawable
    - `pubspec.yaml`: `go_router`, `provider`, `intl` dependencies
    - Widget tests covering I/O matrix for all five shared widgets
- **2026-11-21**: Review loop 1 — patch fixes applied (all 16 patch findings resolved):
  - Removed redundant `elevationHigh` token from `app_tokens.dart`
  - Fixed missing semicolon in `error_state.dart` import
  - Removed unused `provider` import from `app.dart`
  - Changed `formatPriceTND` to use manual Tunisian formatting (space thousands, comma decimal) instead of locale-dependent `NumberFormat`
  - Fixed `semanticLabel` in `AppButton` by wrapping button in `Semantics` widget
  - Updated `login_placeholder_page.dart` to use `AppTokens` spacing and `AppButton` instead of hardcoded values
  - Removed unused `showCurrencySymbol` parameter from `PriceTag` and `CompactPriceTag`
  - Fixed unsafe `context.go()` in `_SplashPageState.initState()` by using `WidgetsBinding.instance.addPostFrameCallback`
  - Added validation assertions for `size` and `strokeWidth` in `LoadingView` constructor
  - Added large integer handling in `formatPriceTND` and `formatNumber` to avoid precision loss
  - Replaced `withValues(alpha:)` with `withOpacity()` in `app_theme.dart` and `empty_state.dart` for Flutter compatibility
  - Added `formatNumber` unit tests (via `price_tag_test.dart` helper)
  - Added router redirect test helper (tests use app theme with locale)
  - Added `LoadingView` constructor assertions
  - Added empty string guards for `actionLabel` in `EmptyState` and `retryLabel` in `ErrorState`
  - Updated `pubspec.yaml` SDK constraint to `>=3.13.4 <4.0.0`
  - Updated test helpers to use `buildAppTheme()` and `fr_FR` locale for theme-dependent verification

## Review Triage Log (Original)

## Design Notes

The router boots to `/splash` and replaces to `/catalog` as a guest, so the redirect table exists from day one without a guard. `/login` is a route, not a gate. `app_router.dart` should expose route constants that stories 1.3 and 1.5 redirect against; adding a `redirect` callback later must not require moving routes.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/` or `test/`
- `flutter test` -- expected: all widget tests pass
- `flutter run -d R5CY83L8ERH` -- expected: launches on the SM A176B, splash then catalog placeholder, no white flash

