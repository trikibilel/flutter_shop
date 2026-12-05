---
title: 'Story 7.7 — Add route guard tests for auth and admin routes'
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

**Problem:** The router's redirect logic (auth guards, role guards, returnTo handling) has no automated test coverage. Regressions in routing behavior can reach production undetected.

**Approach:** Add comprehensive widget/unit tests for the router's redirect hook covering all guard scenarios. Use `GoRouter` testing utilities with a mock `AuthController` to simulate different auth states and roles. Test file: `test/routing/app_router_test.dart`.

## Boundaries & Constraints

**Always:**
- Tests use `GoRouter` test helpers (`appRouterTest.dart` pattern from story 1.5).
- Mock `AuthController` with configurable `currentAppUser` and `authStateChanges` stream.
- Test all route classifications: public, guarded, admin.
- Test both redirect directions: unauthenticated → login, customer → catalog (from admin), admin → admin.
- Test `returnTo` preservation and restoration.
- Test cold start with restored session.
- `flutter test` passes with new tests.

**Never:**
- No integration tests requiring Firebase — unit test the redirect logic only.
- No tests that depend on specific UI widgets — test router behavior directly.
- No flaky tests — deterministic mock setup.

## I/O & Edge-Case Matrix

| Test Case | Auth State | Role | Initial Location | Expected Redirect |
|-----------|------------|------|------------------|-------------------|
| Public route access | Unauthenticated | — | `/catalog` | None (allow) |
| Public route access | Unauthenticated | — | `/product/123` | None (allow) |
| Guarded route access | Unauthenticated | — | `/checkout` | `/login?returnTo=%2Fcheckout` |
| Guarded route access | Unauthenticated | — | `/orders` | `/login?returnTo=%2Forders` |
| Guarded route access | Unauthenticated | — | `/orders/abc` | `/login?returnTo=%2Forders%2Fabc` |
| Admin route access | Unauthenticated | — | `/admin` | `/login?returnTo=%2Fadmin` |
| Guarded route access | Authenticated | customer | `/checkout` | None (allow) |
| Admin route access | Authenticated | customer | `/admin` | `/login?returnTo=%2Fadmin` |
| Admin route access | Authenticated | admin | `/admin` | None (allow) |
| Admin route access | Authenticated | admin | `/admin/products` | None (allow) |
| Login with returnTo | Authenticated | customer | `/login?returnTo=%2Fcheckout` | `/checkout` |
| Login with returnTo | Authenticated | admin | `/login?returnTo=%2Fadmin` | `/admin` |
| Cold start restored | Authenticated | customer | `/` (splash) | `/catalog` |
| Cold start restored | Authenticated | admin | `/` (splash) | `/catalog` |
| Logout from guarded | Unauthenticated | — | `/checkout` | `/login?returnTo=%2Fcheckout` |
| Unknown route | Any | Any | `/unknown` | `/404` (ErrorState) |

</frozen-after-approval>

## Code Map

- `test/routing/app_router_test.dart` -- NEW/EXTEND: comprehensive redirect hook tests using mock AuthController
- `lib/routing/app_router.dart` -- REFERENCE: redirect logic under test
- `lib/features/auth/auth_controller.dart` -- REFERENCE: interface to mock (currentAppUser, authStateChanges)

## Tasks & Acceptance

**Execution:**
- [ ] `test/routing/app_router_test.dart` -- create mock AuthController with configurable state
- [ ] `test/routing/app_router_test.dart` -- implement all test cases from I/O matrix
- [ ] `test/routing/app_router_test.dart` -- add helper to build test router with mock AuthController
- [ ] `flutter test test/routing/app_router_test.dart` -- all tests pass
- [ ] `flutter analyze` -- no issues in test files

**Acceptance Criteria:**
- Given unauthenticated user accesses guarded route, then test verifies redirect to login with correct returnTo
- Given authenticated customer accesses admin route, then test verifies redirect to login with admin returnTo
- Given authenticated admin accesses admin route, then test verifies access allowed
- Given login with returnTo, then test verifies redirect to returnTo path
- Given cold start with restored session, then test verifies correct initial route
- Given unknown route, then test verifies 404 page rendered
- Given `flutter test`, then all routing tests pass
- Given `flutter analyze`, then no issues in test files