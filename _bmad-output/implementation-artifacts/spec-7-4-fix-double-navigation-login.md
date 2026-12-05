---
title: 'Story 7.4 — Fix double navigation on login success'
type: 'feature'
created: '2026-12-03'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: ''
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** On successful login, the app navigates twice — once from the login page's success handler and once from the router's redirect hook reacting to the auth state change. This causes a visible "flash" and can leave the navigation stack in an inconsistent state.

**Approach:** Remove the imperative navigation from the login page's success handler. Let the router's redirect hook (which listens to `AuthController.authStateChanges` via `refreshListenable`) handle the post-login navigation entirely. The redirect hook reads `returnTo` from query params and navigates to the intended destination. Ensure the redirect fires exactly once per auth state change.

## Boundaries & Constraints

**Always:**
- Login page does NOT call `context.go()` or `context.push()` on success.
- Router redirect hook handles all post-login navigation via `returnTo` query parameter.
- `AuthController` notifies listeners (via `refreshListenable`) exactly once per auth state change.
- No duplicate navigation events on login success.

**Never:**
- No imperative navigation in `LoginPage` after successful `signInWithEmailAndPassword`.
- No `AuthController` firing multiple notifications for a single auth state change.
- No race condition between login success handler and redirect hook.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Guest logs in with returnTo | Valid credentials, `returnTo=%2Fcheckout` | Redirect hook fires once, navigates to `/checkout` | N/A |
| Guest logs in without returnTo | Valid credentials, no `returnTo` | Redirect hook fires once, navigates to `/catalog` | N/A |
| Auth state change (sign out) | User taps logout | Redirect hook fires once, navigates to `/login?returnTo=...` | N/A |
| Cold start with restored session | App launches, valid session | Redirect hook fires once, routes to `/catalog` | N/A |
| Login failure | Invalid credentials | No navigation; error state shown on login page | Inline error message |

</frozen-after-approval>

## Code Map

- `lib/features/auth/login_page.dart` -- MODIFY: remove `context.go()` or `context.push()` from `_onLoginSuccess` or success callback; only clear form/show error on failure
- `lib/features/auth/auth_controller.dart` -- VERIFY: `authStateChanges` stream emits exactly once per auth change; `refreshListenable` works correctly
- `lib/routing/app_router.dart` -- VERIFY: redirect hook reads `returnTo` from `GoRouterState.uri.queryParameters` and navigates appropriately
- `test/routing/app_router_test.dart` -- ADD: test that login success triggers exactly one navigation (no double nav)

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/auth/login_page.dart` -- remove imperative navigation on login success; keep only error handling
- [ ] `lib/features/auth/auth_controller.dart` -- verify `notifyListeners()` called exactly once per auth state change
- [ ] `lib/routing/app_router.dart` -- verify redirect hook handles `returnTo` correctly without double-firing
- [ ] `test/routing/app_router_test.dart` -- add test: single navigation on login success with returnTo
- [ ] `flutter analyze` -- no issues in touched files
- [ ] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given a guest logs in with `returnTo=%2Fcheckout`, then exactly one navigation occurs to `/checkout` (no flash, no double nav)
- Given a guest logs in without `returnTo`, then exactly one navigation occurs to `/catalog`
- Given `flutter analyze`, then no issues in touched files
- Given `flutter test`, then all routing tests pass including the no-double-nav test
- Given manual testing, then no visible "flash" or intermediate screen on login success