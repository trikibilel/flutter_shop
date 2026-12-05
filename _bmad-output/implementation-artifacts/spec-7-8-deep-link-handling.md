---
title: 'Story 7.8 — Implement proper deep link handling for protected routes'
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

**Problem:** Deep links to protected routes (guarded and admin) don't work correctly when the app is cold-started. The router's redirect logic must handle the initial route correctly based on restored auth state, preserving `returnTo` through the login flow.

**Approach:** Ensure the router's redirect hook correctly handles `GoRouterState` on cold start with a restored session. The `initialLocation` should be evaluated against the restored auth state (from `firebase_auth` persistence). If authenticated, redirect to the intended route (or catalog if public). If unauthenticated, redirect to login with `returnTo` set to the initial location. Test with Android deep link intents.

## Boundaries & Constraints

**Always:**
- Cold start with restored session: redirect evaluates `initialLocation` against auth state.
- Unauthenticated cold start to guarded route: redirect to `/login?returnTo=<initialLocation>`.
- Authenticated cold start to guarded route: allow access (ownership check for orders).
- Authenticated customer cold start to admin route: redirect to `/login?returnTo=<adminRoute>`.
- Authenticated admin cold start to admin route: allow access.
- `returnTo` preserved through entire flow: cold start → login → post-login redirect.
- Android manifest includes intent filters for deep links (if not already present).

**Never:**
- No cold start crash on deep link to protected route.
- No loss of `returnTo` during cold start redirect.
- No double redirect on cold start.

## I/O & Edge-Case Matrix

| Scenario | App State | Initial Location | Auth State | Expected Behavior |
|----------|-----------|------------------|------------|-------------------|
| Deep link to catalog | Cold start | `/catalog` | Unauthenticated | Allow, render catalog |
| Deep link to checkout | Cold start | `/checkout` | Unauthenticated | Redirect to `/login?returnTo=%2Fcheckout` |
| Deep link to order detail | Cold start | `/orders/abc` | Unauthenticated | Redirect to `/login?returnTo=%2Forders%2Fabc` |
| Deep link to admin | Cold start | `/admin` | Unauthenticated | Redirect to `/login?returnTo=%2Fadmin` |
| Deep link to checkout | Cold start | `/checkout` | Authenticated (customer) | Allow, render checkout |
| Deep link to order detail (owner) | Cold start | `/orders/own` | Authenticated (customer) | Allow, render order detail |
| Deep link to order detail (other) | Cold start | `/orders/other` | Authenticated (customer) | Redirect to `/orders` |
| Deep link to admin | Cold start | `/admin` | Authenticated (customer) | Redirect to `/login?returnTo=%2Fadmin` |
| Deep link to admin | Cold start | `/admin` | Authenticated (admin) | Allow, render admin |
| Deep link to checkout | Warm (running) | `/checkout` | Unauthenticated | Redirect to `/login?returnTo=%2Fcheckout` |

</frozen-after-approval>

## Code Map

- `lib/routing/app_router.dart` -- MODIFY: ensure redirect hook handles `initialLocation` correctly on cold start; verify `GoRouter` configuration with `initialLocation` handling
- `android/app/src/main/AndroidManifest.xml` -- VERIFY/ADD: intent filters for deep links (if needed)
- `lib/main.dart` -- VERIFY: Firebase auth persistence initialized before router
- `test/routing/app_router_test.dart` -- ADD: cold start deep link tests with mocked auth state

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/app_router.dart` -- verify redirect handles cold start `initialLocation` with restored auth state
- [ ] `android/app/src/main/AndroidManifest.xml` -- verify deep link intent filters present
- [ ] `test/routing/app_router_test.dart` -- add cold start deep link tests for all scenarios
- [ ] `flutter test test/routing/app_router_test.dart` -- all tests pass
- [ ] `flutter analyze` -- no issues in touched files
- [ ] Manual test: `adb shell am start -W -a android.intent.action.VIEW -d "fluttershop://checkout" com.example.flutter_shop`

**Acceptance Criteria:**
- Given cold start with deep link to `/checkout` and no session, then redirects to login with returnTo
- Given cold start with deep link to `/checkout` and valid session, then renders checkout
- Given cold start with deep link to `/orders/other` and valid session (customer), then redirects to `/orders`
- Given cold start with deep link to `/admin` and customer session, then redirects to login with admin returnTo
- Given cold start with deep link to `/admin` and admin session, then renders admin
- Given `flutter test`, then all deep link tests pass
- Given `flutter analyze`, then no issues in touched files
- Given manual adb deep link test, then correct navigation occurs