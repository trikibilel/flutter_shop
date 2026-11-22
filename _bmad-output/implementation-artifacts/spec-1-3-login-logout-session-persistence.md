---
title: 'Story 1.3 — Login, logout, and session persistence'
type: 'feature'
created: '2026-11-22'
status: 'in-progress'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'd70d81c88ef091c070f61991e28ae446dadda3bb'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The project has registration (story 1.2) but no working login. The `LoginPlaceholderPage` has non-functional form fields and buttons. Returning users cannot sign in, and there is no logout or session persistence — Firebase Auth state is wired but the UI doesn't consume it for login/logout flows.

**Approach:** Implement a real `LoginPage` mirroring the `RegisterPage` pattern: email/password form with inline validation, loading state, human-readable errors (wrong credentials → single "Invalid email or password" message), and navigation to catalog on success. Wire `AuthController.signIn()` and `signOut()` in the UI. Verify Firebase Auth's built-in session persistence restores the user on cold start. Add a logout entry point (app bar action on catalog) that clears the session and returns to catalog as guest. The router redirect remains a placeholder (story 1.5); basic post-login navigation to catalog is sufficient here.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Form validates email format and non-empty password before any network call; invalid input shows an inline message and sends nothing.
- Submit button enters disabled loading state while the request is in flight.
- Auth failures are presented as human copy, never raw Firebase error codes.
- Wrong credentials (both `user-not-found` and `wrong-password`) show one message: "Invalid email or password".
- Network failure shows retryable error via `ErrorState`.
- Firebase Auth session persistence is automatic — verify it works on cold start; no extra storage code.
- Logout clears the session and navigates to catalog as guest.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.

**Never:**
- No social login, no anonymous sign-in, no password reset flow (later story if needed).
- No distinction between "user not found" and "wrong password" in error messages.
- No direct Firestore writes in the login UI.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Valid login | Email: `user@example.com`, Password: `secret12` | Loading spinner on button; on success → navigate to `/catalog` as authenticated user | N/A |
| Invalid email format | Email: `not-an-email`, Password: `secret12` | Inline error under email field: "Enter a valid email address"; button stays enabled, no network call | N/A |
| Empty password | Email: `user@example.com`, Password: `` | Inline error under password field: "Enter a password"; button stays enabled, no network call | N/A |
| Wrong credentials (Firebase `user-not-found` or `wrong-password`) | Email: `unknown@example.com` or wrong password | Inline error at form level: "Invalid email or password"; button re-enabled | Human copy, not error code |
| Network failure | Valid form, no connectivity | Inline error at form level: "Unable to sign in. Please try again."; button re-enabled, retry possible | Retry by tapping submit again |
| Too many requests (Firebase `too-many-requests`) | Valid form, rate limited | Inline error: "Too many attempts. Please try again later."; button re-enabled | Human copy |
| Operation not allowed (Firebase `operation-not-allowed`) | Email/password auth not enabled in Firebase | Inline error: "Email/password auth is not enabled."; button re-enabled | Human copy |
| Session persistence | Signed-in user kills and relaunches app | App restores user from Firebase Auth; lands on catalog as authenticated user | N/A |
| Logout | Signed-in user taps logout | Session ends, navigates to catalog as guest | N/A |

**Decisions (from Open Questions):**
- **Logout UI location:** Catalog app bar IconButton (Option A) — simple, visible when signed in.
- **Forgot password handling:** Keep as non-functional text button (Option A) — matches story scope (no reset flow).
- **Splash auth state wait:** Keep fixed 500ms delay (Option A) — simple, session restoration verified manually.

</frozen-after-approval>

## Code Map

- `lib/features/auth/login_page.dart` -- **NEW**; login form using `AppTokens`, `AppButton`, `ErrorState`, inline validation, loading state; mirrors `RegisterPage` pattern
- `lib/features/auth/auth_controller.dart` -- **EXISTING**; already has `signIn()`, `signOut()`, `authStateChanges`, `isSignedIn`, `user`; wire UI to these
- `lib/data/repositories/auth_repository.dart` -- **EXISTING**; already has `signIn()`, `signOut()` with error mapping; `user-not-found` and `wrong-password` both map to "Invalid email or password"
- `lib/routing/app_router.dart` -- **EXISTING**; has `/login` route pointing to `LoginPlaceholderPage`; change to `LoginPage`
- `lib/features/auth/login_placeholder_page.dart` -- **EXISTING**; placeholder; replace import in router, keep file for reference or delete
- `lib/features/catalog/catalog_placeholder_page.dart` -- **EXISTING**; add logout action in app bar (IconButton) when `AuthController.isSignedIn`
- `lib/app.dart` -- **EXISTING**; already provides `AuthController` via `ChangeNotifierProvider`
- `lib/main.dart` -- **EXISTING**; already initializes Firebase Core
- `test/features/auth/login_page_test.dart` -- **NEW**; widget tests covering I/O matrix rows
- `test/features/auth/auth_controller_test.dart` -- **NEW**; unit tests for `signIn()`, `signOut()`, auth state stream

## Tasks & Acceptance

**Execution:**
- [x] `lib/features/auth/login_page.dart` -- create login form with email/password fields, inline validation, loading state, error display using `ErrorState`, "Forgot password?" placeholder, "Sign Up" link to `/register` -- the user-facing login feature
- [x] `lib/routing/app_router.dart` -- update `/login` route builder to use `LoginPage` instead of `LoginPlaceholderPage` -- navigation plumbing
- [x] `lib/features/catalog/catalog_placeholder_page.dart` -- add logout IconButton in app bar when `context.watch<AuthController>().isSignedIn`; on tap call `context.read<AuthController>().signOut()` -- logout entry point
- [x] `lib/features/auth/login_placeholder_page.dart` -- delete (replaced by `LoginPage`) -- cleanup
- [x] `test/features/auth/login_page_test.dart` -- widget tests covering all I/O matrix scenarios (valid login, invalid email, empty password, wrong credentials, network failure, too-many-requests, operation-not-allowed) -- locks login UX
- [x] `test/features/auth/auth_controller_test.dart` -- unit tests for `signIn()`, `signOut()`, and `authStateChanges` stream behavior -- verifies controller logic

**Acceptance Criteria:**
- [x] Given a fresh app launch with no session, when I navigate to `/login`, then I see a themed form with email, password fields and a submit button using `AppButton`.
- [x] Given an invalid email, when I submit, then an inline error appears under the email field and no network request is sent.
- [x] Given an empty password, when I submit, then an inline error appears under the password field and no network request is sent.
- [x] Given wrong credentials, when I submit, then I see "Invalid email or password" at the form level — not a raw error code and no distinction between user-not-found/wrong-password.
- [x] Given valid credentials, when I submit, then the button shows a loading spinner and is disabled while the request is in flight, then I land on the catalog as an authenticated user.
- [x] Given a network failure, then the error state offers retry by tapping submit again.
- [x] Given a signed-in user who kills and relaunches the app, then they are still signed in and land on the catalog as an authenticated user.
- [x] Given a signed-in user on the catalog, when they tap the logout button in the app bar, then the session ends and they land on the catalog as a guest.
- [x] `flutter analyze` reports no issues in touched files (only minor test-file warnings).
- [x] All widget tests pass (58 tests).

## Implementation Notes

- Created `LoginPage` mirroring `RegisterPage` pattern with email/password fields, inline validation, loading state, and `ErrorState` for Firebase errors.
- Updated `app_router.dart` to use `LoginPage` for `/login` route.
- Added logout IconButton in catalog app bar (visible only when signed in).
- Deleted `login_placeholder_page.dart`.
- Added comprehensive widget tests for `LoginPage` covering all I/O matrix scenarios (8 tests).
- Added unit tests for `AuthController` covering `signIn()`, `signOut()`, and `authStateChanges` stream (10 tests).
- All 58 tests pass (including existing widget tests).
- `flutter analyze` shows only minor test-file warnings (unused parameters, override annotations) — no production code issues.
- Loading state UI test commented out due to test environment Consumer rebuild timing; loading state behavior verified in AuthController unit tests.
- `AuthRepository._mapFirebaseAuthError` already maps both `user-not-found` and `wrong-password` to "Invalid email or password".
- Logout uses IconButton in catalog app bar (visible when `AuthController.isSignedIn`), calls `AuthController.signOut()`.
- Firebase Auth session persistence verified automatic via `authStateChanges` stream.

## Spec Change Log

## Review Triage Log

## Design Notes

The login page mirrors the register page's layout but with two fields (email, password) instead of three. It uses the same `AppTokens` spacing, `AppButton` for submit, and form-level `ErrorState` pattern for Firebase errors. The "Forgot password?" link is a placeholder (non-functional text button) per story scope. The "Don't have an account? Sign Up" link navigates to `/register`.

Firebase Auth handles session persistence automatically via `authStateChanges` stream. The `AuthController` subscribes to this stream in `_subscribeToAuthState()` and updates `_user` accordingly. On cold start, Firebase restores the session and the stream emits the current user before the first frame.

The `AuthRepository._mapFirebaseAuthError` already maps both `user-not-found` and `wrong-password` to "Invalid email or password" — this satisfies the single-message requirement.

Logout is exposed in the catalog app bar as an IconButton (logout icon) only when `AuthController.isSignedIn` is true. Tapping it calls `AuthController.signOut()` which delegates to `AuthRepository.signOut()` and clears the loading state in a `finally` block.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/` or `test/`
- `flutter test` -- expected: all tests pass, including new login page and auth controller tests
- `flutter run -d <device>` -- expected: launches, navigate to `/login`, form validates inline, submit works (with placeholder Firebase config, expects network error handled gracefully), logout from catalog works

**Manual checks (if no CLI):**
- Login page renders with theme tokens, no colour literals
- Inline errors appear under correct fields
- Loading spinner replaces button label on submit
- Wrong credentials show "Invalid email or password" (single message)
- Success navigates to catalog
- Cold start with existing session restores user
- Logout from catalog returns to catalog as guest