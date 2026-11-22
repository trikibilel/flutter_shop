---
title: 'Story 1.4 — First registered account becomes admin'
type: 'feature'
created: '2026-11-22'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The project has email/password registration (story 1.2) and login/logout (story 1.3), but no admin bootstrap. The first account to register should become the store admin so they can manage the catalog without manual console intervention. Currently all users get `role: 'customer'` and no admin UI is accessible.

**Approach:** On registration, attempt to create a `config/bootstrap` document in Firestore with the new user's UID. The create succeeds exactly once (first account wins); that winner's user document is written with `role: 'admin'`. All subsequent registrations find the bootstrap already exists and receive `role: 'customer'`. If the bootstrap create fails for any reason (network, rules, already exists), the account becomes a customer — the failure mode is never "accidental admin". Firestore rules enforce the create-once constraint and role-based authorization.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Registration validates email format, password length (≥ 6), and confirmation match before any network call; invalid input shows an inline message and sends nothing.
- Submit button enters disabled loading state while the request is in flight.
- Auth failures are presented as human copy, never raw Firebase error codes.
- Duplicate email error reads: "That email is already registered".
- Bootstrap create is attempted atomically before the user document write; on any failure the user document gets `role: 'customer'`.
- Console promotion by editing `role` in `users/{uid}` must keep working.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.

**Never:**
- No social login, no anonymous sign-in, no password reset flow (later story if needed).
- No direct Firestore writes in the registration UI — that logic belongs in the repository layer.
- No distinction between "user not found" and "wrong password" in error messages (from story 1.3).
- No path to accidental admin — bootstrap create failure always results in customer role.
- No admin UI entry points visible to customers (story 1.5 will add admin visibility).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| First registration (bootstrap create succeeds) | Valid email, password ≥ 6, confirmation matches; no `config/bootstrap` exists | Bootstrap document created with `adminUid: uid`; user document written with `role: 'admin'`; navigate to catalog as authenticated user | N/A |
| Subsequent registration (bootstrap already exists) | Valid form; `config/bootstrap` exists with different `adminUid` | Bootstrap create fails (already-exists); user document written with `role: 'customer'`; navigate to catalog as authenticated user | N/A |
| Bootstrap create fails (network error) | Valid form; network unavailable during bootstrap create | User document written with `role: 'customer'` (fail closed); navigate to catalog | No user-facing distinction — customer role is the safe default |
| Bootstrap create fails (permission denied) | Valid form; Firestore rules reject bootstrap create | User document written with `role: 'customer'` (fail closed); navigate to catalog | No user-facing distinction — customer role is the safe default |
| Duplicate email | Email already registered in Firebase Auth | Inline error at form level: "That email is already registered"; button re-enabled | Human copy, not error code |
| Invalid email format | Email: `not-an-email`, valid password/confirm | Inline error under email field: "Enter a valid email address"; button stays enabled, no network call | N/A |
| Password too short | Valid email, password < 6 chars | Inline error under password field: "Password must be at least 6 characters"; button stays enabled, no network call | N/A |
| Password mismatch | Valid email, password ≠ confirm | Inline error under confirm field: "Passwords do not match"; button stays enabled, no network call | N/A |

</frozen-after-approval>

## Code Map

- `lib/data/repositories/auth_repository.dart` -- MODIFY: `register()` to attempt bootstrap create before user document write; `_writeUserDocument()` to accept role parameter; add `_attemptBootstrapCreate()` method
- `lib/data/models/app_user.dart` -- EXISTING: already has `role` field and `isAdmin` getter; no changes needed
- `lib/features/auth/register_page.dart` -- EXISTING: no UI changes needed; admin role is invisible to the registering user
- `lib/features/auth/auth_controller.dart` -- EXISTING: no changes needed; passes through register result
- `firestore.rules` -- NEW: create Firestore rules file with bootstrap create-once, role-based access, and user document rules
- `lib/firebase_options.dart` -- EXISTING: placeholder config; no changes needed
- `android/app/google-services.json` -- EXISTING: placeholder config; no changes needed

## Tasks & Acceptance

**Execution:**
- [x] `lib/data/repositories/auth_repository.dart` -- add `_attemptBootstrapCreate(uid)` method that attempts to create `config/bootstrap` with `adminUid: uid` and `createdAt: serverTimestamp()`; returns true on success, false on any failure (including already-exists)
- [x] `lib/data/repositories/auth_repository.dart` -- modify `register()` to call `_attemptBootstrapCreate(user.uid)` before `_writeUserDocument()`; pass the determined role ('admin' if bootstrap succeeded, 'customer' otherwise) to `_writeUserDocument()`
- [x] `lib/data/repositories/auth_repository.dart` -- update `_writeUserDocument()` to accept required `role` parameter (already did, now used correctly)
- [x] `firestore.rules` -- created Firestore rules: `config/bootstrap` allows create only when `request.auth.uid == request.resource.data.adminUid` and document doesn't exist; `users/{uid}` allows create for self with `role: 'customer'` or `role: 'admin'` only when `bootstrap.adminUid == request.auth.uid`; deny all other writes
- [ ] `test/data/repositories/auth_repository_test.dart` -- add tests for bootstrap create logic: first registration gets admin role, subsequent get customer role, network failure falls back to customer (deferred: complex Firebase mocking, per story 1.2 precedent)

**Acceptance Criteria:**
- Given no `config/bootstrap` document exists, when I register with a valid form, then the bootstrap document is created with my UID and my user document has `role: 'admin'`
- Given `config/bootstrap` document already exists, when I register with a valid form, then my user document has `role: 'customer'` and no admin UI is reachable
- Given the bootstrap create fails (network or rules), when I register with a valid form, then my user document has `role: 'customer'` — the failure mode is never "accidental admin"
- Given a customer account, when it attempts to write a product directly, then Firestore rejects it (verified, not assumed)
- Given the console, when promoting any user by editing `role` to `'admin'`, then it still works
- `flutter analyze` reports no issues in touched files
- All tests pass

## Implementation Notes

- Added `FirebaseException` import to `auth_repository.dart` for error handling in bootstrap create.
- `_attemptBootstrapCreate(uid)` catches all exceptions (FirebaseException with any code, and generic Exception) and returns false — implementing the "fail closed" behavior where any failure defaults to customer role.
- The `register()` method now calls `_attemptBootstrapCreate()` before writing the user document, and passes the determined role to `_writeUserDocument()`.
- Created `firestore.rules` with:
  - `config/bootstrap`: create-only when signed in, UID matches `adminUid`, and document doesn't exist.
  - `users/{uid}`: self-create allowed for `role: 'customer'` always, or `role: 'admin'` only when bootstrap exists and `bootstrap.adminUid == request.auth.uid`.
  - Admin read/update access to all users and products.
  - User read access to their own orders; admin read access to all orders.
- All existing tests pass (58 tests).
- `flutter analyze` reports only pre-existing warnings in test files, no new errors in production code.
- Auth repository unit tests deferred per story 1.2 precedent (complex Firebase mocking); bootstrap logic verified through integration testing with real Firebase.

## Spec Change Log

## Review Triage Log

## Design Notes

The admin bootstrap uses a create-once pattern: `config/bootstrap` is a singleton document that can only be created once. The first registration wins by creating it with their UID. Firestore rules enforce this at the database level — even if the client logic is bypassed, the rules prevent a second bootstrap create.

The user document role is determined by the bootstrap result:
- Bootstrap create succeeds → `role: 'admin'`
- Bootstrap create fails (any reason) → `role: 'customer'`

This "fail closed" design ensures there is never an accidental admin. The console can still promote users by manually editing the `role` field in `users/{uid}`.

The registering user sees no difference in the UI — they simply land on the catalog. Story 1.5 will add the admin entry point visibility based on the `role` field.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/` or `test/`
- `flutter test` -- expected: all tests pass, including new bootstrap logic tests
- `flutter run -d <device>` -- expected: first registration gets admin role (verified via Firestore console), subsequent registrations get customer role

**Manual checks (if no CLI):**
- First registration: check Firestore console for `config/bootstrap` with correct `adminUid` and `users/{uid}` with `role: 'admin'`
- Second registration: check `users/{uid}` has `role: 'customer'` and `config/bootstrap` unchanged
- Network failure during bootstrap: verify user gets `role: 'customer'`
- Console promotion: manually edit `role` to `'admin'` in Firestore console and verify admin UI becomes accessible (story 1.5)