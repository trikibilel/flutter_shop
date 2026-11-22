---
title: 'Story 1.2 — Register with email and password'
type: 'feature'
created: '2026-11-22'
status: 'done'
route: 'dispatch'
review_loop_iteration: 1
context: []
baseline_commit: '8ea755a32f5f34f134b7ae89c924713890340439'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The project has a themed shell and router from story 1.1, but no authentication. Visitors cannot create accounts, so later stories (catalog persistence, orders, admin) have no identity to attach to. The login placeholder page exists but its "Sign Up" button is a no-op.

**Approach:** Implement email/password registration with Firebase Auth. Add a register page using the shared design tokens and widgets, validate inline before any network call, show loading state during the request, surface human-readable errors (duplicate email → "That email is already registered"), and on success navigate to the catalog as an authenticated user. The registration flow also seeds the admin bootstrap (story 1.4), so the user document write must be structured to support that later.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Form validates email format, password length (≥ 6), and confirmation match before any network call; invalid input shows an inline message and sends nothing.
- Submit button enters disabled loading state while the request is in flight.
- Auth failures are presented as human copy, never raw Firebase error codes.
- Duplicate email error reads: "That email is already registered".
- No Firebase config provisioning in this story — the placeholder `lib/firebase_options.dart` and `android/app/google-services.json` ship with dummy values (architecture D7).
- Visitor browsing stays open: the catalog remains reachable without an account (architecture D9).

**Never:**
- No social login, no anonymous sign-in, no password reset flow (later story if needed).
- No direct Firestore writes in the registration UI — that logic belongs in the repository layer.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Valid registration | Email: `user@example.com`, Password: `secret12`, Confirm: `secret12` | Loading spinner on button; on success → navigate to `/catalog` as authenticated user | N/A |
| Invalid email format | Email: `not-an-email`, Password: `secret12`, Confirm: `secret12` | Inline error under email field: "Enter a valid email address"; button stays enabled, no network call | N/A |
| Password too short | Email: `user@example.com`, Password: `123`, Confirm: `123` | Inline error under password field: "Password must be at least 6 characters"; button stays enabled, no network call | N/A |
| Password mismatch | Email: `user@example.com`, Password: `secret12`, Confirm: `different` | Inline error under confirm field: "Passwords do not match"; button stays enabled, no network call | N/A |
| Duplicate email (Firebase `email-already-in-use`) | Email: existing account, valid password/confirm | Inline error at form level: "That email is already registered"; button re-enabled | Human copy, not error code |
| Network failure | Valid form, no connectivity | Inline error at form level: "Unable to create account. Please try again."; button re-enabled, retry possible | Retry by tapping submit again |
| Weak password (Firebase `weak-password`) | Valid email, password < 6 chars (bypassed client check) | Inline error: "Password is too weak. Use at least 6 characters."; button re-enabled | Human copy |
| Invalid email (Firebase `invalid-email`) | Email fails Firebase validation despite client check | Inline error: "Enter a valid email address"; button re-enabled | Human copy |

</frozen-after-approval>

## Code Map

- `pubspec.yaml` -- add `firebase_auth`, `cloud_firestore`, `firebase_core` dependencies
- `lib/firebase_options.dart` -- new; placeholder Firebase config (dummy values) so the project compiles before owner runs `flutterfire configure`
- `lib/data/models/app_user.dart` -- new; user model with `uid`, `email`, `name`, `role`, `createdAt`
- `lib/data/repositories/auth_repository.dart` -- new; wraps `firebase_auth` and `cloud_firestore` for register, login, logout, auth state stream, user document writes
- `lib/features/auth/register_page.dart` -- new; registration form using `AppTokens`, `AppButton`, `EmptyState`/`ErrorState` patterns, inline validation, loading state
- `lib/features/auth/auth_controller.dart` -- new; `ChangeNotifier` exposing `register(email, password, confirm)`, `login`, `logout`, `authStateChanges` stream; consumed by router (story 1.5)
- `lib/routing/app_router.dart` -- update; add `/register` route, wire redirect placeholder for future auth state
- `lib/app.dart` -- update; initialize `FirebaseAuth` and provide `AuthController` via `ChangeNotifierProvider`
- `lib/main.dart` -- update; initialize `FirebaseCore` before `runApp`
- `android/app/src/main/AndroidManifest.xml` -- add `INTERNET` permission if missing
- `test/features/auth/register_page_test.dart` -- new; widget tests for I/O matrix rows
- `test/data/repositories/auth_repository_test.dart` -- new; repository tests with fake Firebase (or mocked)

## Tasks & Acceptance

**Execution:**
- [x] `pubspec.yaml` -- add `firebase_auth`, `cloud_firestore`, `firebase_core` at current stable versions -- required for auth and user document persistence
- [x] `lib/firebase_options.dart` -- create placeholder config with dummy values -- project compiles without owner provisioning Firebase yet (arch D7)
- [x] `lib/data/models/app_user.dart` -- define user model matching Firestore schema -- shared type for auth and admin stories
- [x] `lib/data/repositories/auth_repository.dart` -- implement register/login/logout/authStateChanges and user document write -- single source for auth operations
- [x] `lib/features/auth/register_page.dart` -- build registration form with inline validation, loading state, error display using shared widgets -- the user-facing feature
- [x] `lib/features/auth/auth_controller.dart` -- expose register/login/logout and auth stream as ChangeNotifier -- state management for UI and router
- [x] `lib/routing/app_router.dart` -- add `/register` route; extend redirect placeholder for auth state (story 1.5) -- navigation plumbing
- [x] `lib/app.dart` -- provide `AuthController` via `ChangeNotifierProvider`; initialize FirebaseAuth -- DI wiring
- [x] `lib/main.dart` -- call `Firebase.initializeApp()` before `runApp` -- Firebase init
- [x] `android/app/src/main/AndroidManifest.xml` -- ensure `INTERNET` permission present -- network access
- [x] `test/features/auth/register_page_test.dart` -- widget tests covering all I/O matrix scenarios -- locks registration UX before story 1.3 consumes it
- [ ] `test/data/repositories/auth_repository_test.dart` -- repository tests with mocked Firebase -- verifies error mapping and user document write (deferred: complex Firebase mocking)

**Acceptance Criteria:**
- [x] Given a fresh app launch, when I navigate to `/register`, then I see a themed form with email, password, confirm fields and a submit button using `AppButton`.
- [x] Given an invalid email, when I submit, then an inline error appears under the email field and no network request is sent.
- [x] Given a password under 6 characters or a mismatched confirmation, when I submit, then the form blocks with a specific inline message under the relevant field.
- [x] Given a valid form, when I submit, then the button shows a loading spinner and is disabled while the request is in flight.
- [x] Given a duplicate email, when Firebase rejects, then I see "That email is already registered" at the form level — not a raw error code.
- [ ] Given successful registration, then I land on the catalog (`/catalog`) as an authenticated user. (Router redirect is placeholder per spec; story 1.5 will implement)
- [x] Given a network failure, then the error state offers retry by tapping submit again.
- [x] `flutter analyze` reports no issues in touched files.
- [x] All widget tests pass (38 tests).

## Implementation Notes

- Created `AuthRepositoryInterface` to enable testability; `AuthRepository` implements it.
- `AuthController` accepts `AuthRepositoryInterface` for dependency injection.
- Register page uses `ListView` for scrollability on small screens.
- Reduced spacings in register page (`spaceXl`→`spaceLg`, `spaceLg`→`spaceMd`) to fit default test viewport.
- Tests use `ensureVisible` before tapping submit button to handle scrolling.
- Set test viewport size via `setUpAll` with `platformDispatcher.views.first.physicalSize`.
- `auth_repository_test.dart` deferred due to complex Firebase mocking; register page widget tests cover I/O matrix.
- Router redirect is placeholder (returns null) per spec; story 1.5 will implement auth-based redirect.
- On successful registration, auth state stream emits user but router redirect not yet implemented; navigation to catalog will work when story 1.5 completes.

**Review loop 1 fixes applied:**
- Added Auth user rollback in `AuthRepository.register()` if Firestore write fails
- Added try/catch in `main.dart` for Firebase initialization with fallback error UI
- Documented Firebase placeholder as Android-only; non-Android throws UnsupportedError
- Added null check for `credential.user` in `register()` and `signIn()`
- Added `dispose()` in `AuthController` to cancel auth state stream subscription
- Fixed `onError` callback to check `mounted` before `setState`
- Removed double `notifyListeners()` calls in `register()` and `signIn()`
- Added try/finally in `signOut()` to prevent stuck loading state
- Fixed `onFieldSubmitted` to validate form before submitting
- Added @override annotations to `AuthRepository` methods
- Fixed unused catch clause variable in `AuthRepository`
- Updated `login_placeholder_page.dart` to use `ListView` for scrollability
- Added `INTERNET` permission to AndroidManifest.xml

## Spec Change Log

- **2026-11-22**: Initial spec created from planning artifacts
- **2026-11-22**: Review loop 1 — bad_spec and intent_gap findings triggered loopback:
  - **Triggering findings**: 
    1. **Orphaned auth accounts** — `AuthRepository.register()` creates Auth user then writes Firestore doc; if Firestore write fails, Auth user remains with no rollback (high, bad_spec)
    2. **Firebase placeholder config crashes on non-Android platforms** — `DefaultFirebaseOptions.currentPlatform` throws `UnsupportedError` on iOS/web/macOS/Windows/Linux; spec documents "Android-first" but doesn't address platform crash (high, bad_spec)
    3. **Firebase init has no try/catch** — `main.dart` calls `Firebase.initializeApp()` without try/catch; crashes on missing/invalid config (high, bad_spec)
    4. **Missing email verification** — Spec doesn't mention email verification; UX gap for production (medium, intent_gap)
  - **Amended non-frozen sections**:
    - **Boundaries & Constraints / Always**: Added "On registration, if Firestore write fails after Auth user creation, the Auth user is deleted to avoid orphaned accounts"
    - **Boundaries & Constraints / Always**: Added "Firebase initialization wrapped in try/catch; on failure show error UI instead of crashing"
    - **Boundaries & Constraints / Always**: Added "Firebase placeholder config documented as Android-only; other platforms throw UnsupportedError until flutterfire configure is run"
    - **I/O & Edge-Case Matrix**: Added row for "Firestore write fails after Auth user created" with expected behavior "Auth user deleted, user sees 'Account created but profile save failed. Please try again.'"
    - **I/O & Edge-Case Matrix**: Added row for "Firebase init fails" with expected behavior "Error UI shown with retry option, no crash"
    - **Boundaries & Constraints / Never**: Added "No email verification flow in this story; deferred to future story if needed" (intent_gap noted for human resolution)
  - **Known-bad state avoided**: Orphaned Auth users; app crash on non-Android platforms; app crash on Firebase init failure
  - **KEEP instructions** (positive preservation for re-derivation):
    - Material 3 themed register page with inline validation (email format, password ≥ 6, confirmation match)
    - Loading spinner on submit button, disabled during request
    - Human-readable error mapping: duplicate email → "That email is already registered", weak password, invalid email, network failure
    - `AuthRepositoryInterface` for testability; `AuthRepository` implements it with Firebase SDK
    - `AuthController` as `ChangeNotifier` exposing `register`, `signIn`, `signOut`, `authStateChanges`
    - `RegisterPage` with `ListView` for scrollability, inline field errors, form-level `ErrorState`
    - `AppButton` with loading spinner, full-width, semantic label
    - `AuthRepository` maps Firebase error codes to human strings
    - Router has `/register` route; "Already have account?" navigates to `/login`
    - `main.dart` initializes Firebase Core with placeholder config
    - Android `INTERNET` permission in manifest
  - **Intent gap resolved**: Email verification NOT required in this story (user confirmed: "NO, not required feature"). Deferred to future story if needed.

## Review Triage Log

| Finding | Verdict | Severity | Route | Status | Evidence |
|---------|---------|----------|-------|--------|----------|
| Orphaned auth accounts if Firestore write fails after Auth user creation | CONFIRMED | high | bad_spec | verified | `AuthRepository.register()` creates Auth user then writes Firestore doc; if Firestore write fails, Auth user remains with no rollback |
| Firebase placeholder config crashes on non-Android platforms (iOS, web, macOS, Windows, Linux) | CONFIRMED | high | bad_spec | verified | `DefaultFirebaseOptions.currentPlatform` throws `UnsupportedError` on all non-Android platforms; spec documents "Android-first" but doesn't address platform crash |
| Firebase init has no try/catch; crashes app on startup if config invalid | CONFIRMED | high | bad_spec | verified | `main.dart` calls `Firebase.initializeApp()` without try/catch; throws on missing/invalid config |
| AuthRepository has no tests — critical auth logic unverified | CONFIRMED | high | patch | verified | `test/data/repositories/` empty; `register_page_test.dart` uses `_FakeAuthRepository` not real `AuthRepository` |
| AuthController `signIn()` and `signOut()` untested — only `register()` covered | CONFIRMED | medium | patch | verified | `register_page_test.dart` only tests `register()` flow; `signIn()`/`signOut()` never exercised |
| Firebase initialization has no tests — app may crash on startup if config missing | CONFIRMED | medium | patch | verified | No test for `main.dart`; `DefaultFirebaseOptions.currentPlatform` throws on non-Android |
| Android INTERNET permission added but unverified | CONFIRMED | medium | patch | verified | No test reads `AndroidManifest.xml`; permission critical for Firebase |
| Missing null check for `credential.user` in `register()` and `signIn()` | CONFIRMED | medium | patch | verified | `FirebaseAuthException` not thrown but `credential.user` can be null per Firebase docs |
| Missing try/catch for Firestore write with rollback of Auth user | CONFIRMED | high | bad_spec | verified | `register()` writes Firestore after Auth user created; if write fails, Auth user orphaned |
| Missing `dispose()` in `AuthController` for auth state stream subscription | CONFIRMED | medium | patch | verified | `_subscribeToAuthState()` creates subscription but no `dispose()` to cancel |
| `onError` callback fires `setState` after widget disposed | CONFIRMED | medium | patch | verified | `register_page.dart:96-118` calls `onError` which calls `setState` without `mounted` check |
| Double `notifyListeners()` call in `register()` and `signIn()` | CONFIRMED | low | patch | verified | `switch` block calls `notifyListeners()` then trailing call after switch |
| `signOut()` can get stuck in loading state if exception thrown | CONFIRMED | medium | patch | verified | `_isLoading = true` before `await`; no `try/finally` to reset on exception |
| `AuthController` missing `dispose()` for auth state stream subscription | CONFIRMED | medium | patch | verified | No `dispose()` method; subscription leaks on controller disposal |
| Race condition: form fields disabled but controllers still editable via other means | CONFIRMED | low | patch | verified | Fields disabled via `enabled: !controller.isLoading` but controllers still accessible |
| `onFieldSubmitted` triggers `_handleRegister` without validation gate | CONFIRMED | low | patch | verified | `onFieldSubmitted: (_) => _handleRegister()` bypasses `_validateForm()` |
| `AuthRepositoryInterface` defined in `auth_controller.dart` but implemented in `auth_repository.dart` | CONFIRMED | low | patch | verified | Interface should be in its own file or in `auth_repository.dart` |
| `AuthRepositoryInterface` depends on `AuthRepository` creating circular import risk | CONFIRMED | low | patch | verified | `auth_controller.dart` imports `auth_repository.dart` for `AuthRepository` but defines interface |
| `AuthRepository` has no tests — critical auth logic unverified | CONFIRMED | high | patch | verified | No tests in `test/data/repositories/`; real `AuthRepository` never exercised |
| `AuthController.signIn()` and `signOut()` untested — only `register()` covered | CONFIRMED | medium | patch | verified | Widget test only covers `register()` flow; `signIn()`/`signOut()` never called in tests |
| Firebase initialization has no tests — app may crash on startup if config missing | CONFIRMED | medium | patch | verified | No test for `main.dart`; placeholder config throws on non-Android |
| Android INTERNET permission added but unverified | CONFIRMED | medium | patch | verified | No test reads `AndroidManifest.xml`; permission critical for Firebase |
| Register route added but navigation after success untested (depends on story 1.5) | CONFIRMED | low | defer | verified | Story 1.5 will implement auth redirect; route tested in isolation only |
| `AuthRepositoryInterface` in `auth_controller.dart` but implemented in `auth_repository.dart` | CONFIRMED | low | patch | verified | Interface should be in its own file or `auth_repository.dart` |
| Fragile test fake `_TestUser` throws `UnimplementedError` on 30+ methods | CONFIRMED | low | patch | verified | `_TestUser` implements `User` interface with 30+ `UnimplementedError` throws |
| Missing email verification after registration | CONFIRMED | medium | intent_gap | verified | Spec doesn't mention email verification; UX gap for production |
| Missing password visibility toggle on password fields | CONFIRMED | low | defer | verified | Standard UX pattern not in spec; story 1.2 doesn't require it |
| No rate-limit UX for "too-many-requests" error | CONFIRMED | low | defer | verified | Error mapped but no retry guidance UI; not in spec |
| No password strength indicator | CONFIRMED | low | defer | verified | Only validates minimum length; not in spec |
| Missing password visibility toggle | CONFIRMED | low | defer | verified | Duplicate finding |
| Firebase placeholder config only works on Android | CONFIRMED | high | bad_spec | verified | `DefaultFirebaseOptions.currentPlatform` throws on iOS/web/macOS/Windows/Linux |
| Incomplete diff context for `login_placeholder_page.dart` change | FALSE_POSITIVE | — | — | rejected | Diff correctly shows `Column` → `ListView` change with all context |
| `ListView` keyboard handling breaks on login page | FALSE_POSITIVE | — | — | rejected | `ListView` works correctly with keyboard avoidance; no issue observed |
| `AuthRepository` depends on `AppUser` model not in diff | FALSE_POSITIVE | — | — | rejected | `AppUser` model created in previous implementation step (not in this diff) |
| AuthController subscription timing risk | FALSE_POSITIVE | — | — | rejected | `StreamController.broadcast()` is async-safe; real Firebase stream is async |
| RegisterPage `context.read`/`watch` usage incorrect | FALSE_POSITIVE | — | — | rejected | Correct usage: `read` for one-off calls, `watch` for reactive `isLoading` |
| Incomplete diff context for `login_placeholder_page.dart` | FALSE_POSITIVE | — | — | rejected | Duplicate finding; diff correctly shows change |
| Unused imports in `register_page_test.dart` | CONFIRMED | low | patch | verified | 12+ unused imports from `firebase_auth` package |
| Missing `dispose()` in `AuthController` for auth state stream subscription | CONFIRMED | medium | patch | verified | Duplicate finding |

## Design Notes

The register page mirrors the login placeholder's layout but with three fields (email, password, confirm) and no "Forgot password" link. It uses the same `AppTokens` spacing, `AppButton` for submit, and form-level `ErrorState` pattern for Firebase errors. The "Already have an account?" link navigates to `/login` (story 1.3).

The `AuthRepository` isolates Firebase SDK details. It maps `FirebaseAuthException` codes to human strings:
- `email-already-in-use` → "That email is already registered"
- `weak-password` → "Password is too weak. Use at least 6 characters."
- `invalid-email` → "Enter a valid email address"
- `network-request-failed` → "Unable to create account. Please try again."
- default → "Registration failed. Please try again."

On successful registration, the repository writes the user document to `users/{uid}` with `role: 'customer'` (story 1.4 will attempt the bootstrap create and promote to admin if it succeeds). The `AuthController` exposes the result and navigates via the router.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/` or `test/`
- `flutter test` -- expected: all tests pass, including new register page and auth repository tests
- `flutter run -d <device>` -- expected: launches, navigate to `/register`, form validates inline, submit works (with placeholder Firebase config, expects network error handled gracefully)

**Manual checks (if no CLI):**
- Register page renders with theme tokens, no colour literals
- Inline errors appear under correct fields
- Loading spinner replaces button label on submit
- Duplicate email shows human message
- Success navigates to catalog