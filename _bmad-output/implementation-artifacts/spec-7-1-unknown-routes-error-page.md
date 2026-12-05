---
title: 'Story 7.1 — Handle unknown routes gracefully'
type: 'feature'
created: '2026-12-03'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: '271182050c53bf6e222eda3f6f6130cd7f97d387'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The current router throws an `AssertionError` when an unknown route is accessed in production. This crashes the app instead of showing a friendly error page. The `go_router` configuration lacks a catch-all route or error handler.

**Approach:** Add a catch-all route (`path: '*'`) at the end of the routes list that renders a friendly "Page not found" screen using the shared `ErrorState` widget. The error page shows a clear message and a "Go to catalog" action button. Ensure the router's redirect hook no longer throws `AssertionError` for unclassified routes.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Unknown route renders `ErrorState` with title "Page not found", message "The page you're looking for doesn't exist.", and action "Go to catalog" that navigates to `/catalog`.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.
- No screen-level styling that bypasses tokens.
- `flutter analyze` clean in touched files.

**Never:**
- No `AssertionError` or unhandled exception on unknown routes.
- No white screen or broken UI on unknown routes.
- No custom error widget — reuse `ErrorState` from shared widgets.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| User navigates to `/unknown` | No matching route | Renders catch-all route with ErrorState: icon, "Page not found", "The page you're looking for doesn't exist.", "Go to catalog" button | N/A |
| User navigates to `/catalog/unknown` | No matching route | Same 404 page | N/A |
| User navigates to `/admin/unknown` | No matching route | Same 404 page | N/A |
| Deep link to `/product/invalid-id` | Product not found | Product detail page handles via its own empty state (not 404) | Product detail shows empty state |
| `go_router` errorBuilder invoked | Any routing error | ErrorState widget displayed | Logged via analytics (Story 7.10) |

</frozen-after-approval>

## Open Questions

- CATCH_ALL_PATTERN — options: `path: '*'` (catch-all route at end of routes list, simpler to test) / `errorBuilder` parameter (GoRouter built-in, but less explicit and harder to test). Consequence: `*` is more explicit and testable; `errorBuilder` is more idiomatic but requires different test approach. Decision: use `path: '*'` as catch-all route since it's explicit, matches the existing route pattern, and easier to unit test.

- 404_ROUTE_NAME — options: name the catch-all route `'notFound'` (for potential programmatic navigation) / leave unnamed. Consequence: naming allows `context.goNamed('notFound')` if needed later; unnamed is simpler. Decision: name it `'notFound'` for future flexibility.

## Code Map

- `lib/routing/app_router.dart` -- MODIFY: add catch-all route `GoRoute(path: '*', name: 'notFound', builder: (context, state) => ErrorState(...))` at the end of routes list; remove `throw AssertionError('Unclassified route: $location')` from redirect hook (lines 234, 250); import `ErrorState` from `core/widgets/error_state.dart`
- `lib/core/widgets/error_state.dart` -- EXISTING: already implements the I/O matrix; verify it works as 404 page with action button navigating to `/catalog`
- `test/routing/app_router_test.dart` -- CREATE: new test file for router redirect logic including unknown route test

## Tasks & Acceptance

**Execution:**
- [x] `lib/routing/app_router.dart` -- add errorBuilder with ErrorState showing "Page not found" message and "Go to catalog" action that calls `context.go(AppRoutes.catalog)`
- [x] `lib/routing/app_router.dart` -- remove `throw AssertionError('Unclassified route: $location')` from redirect hook (two locations: unauthenticated and authenticated branches)
- [x] `lib/routing/app_router.dart` -- ensure redirect hook returns `null` for unclassified routes instead of throwing
- [x] `lib/routing/app_router.dart` -- add optional `initialLocation` parameter to `createAppRouter` for testing
- [x] `test/routing/app_router_test.dart` -- create test file with tests for unknown route, guarded routes, admin routes, and returnTo handling
- [x] `flutter analyze` -- no issues in touched files
- [x] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given a user navigates to `/unknown`, then they see a friendly "Page not found" page with a "Go to catalog" button
- Given the "Go to catalog" button is tapped, then the user is navigated to `/catalog`
- Given any unmatched path, then no AssertionError is thrown and the app remains stable
- Given `flutter analyze`, then no issues in `lib/routing/` or test files
- Given `flutter test`, then all routing tests pass including the new unknown route test

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

The catch-all route pattern (`path: '*'`) is placed at the end of the routes list so it only matches when no other route matches. This is the standard go_router pattern for 404 handling. The redirect hook no longer throws for unclassified routes — it returns `null` to let the router continue to the catch-all route.

The `ErrorState` widget is reused with:
- `icon: Icons.error_outline`
- `message: 'The page you\'re looking for doesn\'t exist.'`
- `onRetry: () => context.go(AppRoutes.catalog)`
- `retryLabel: 'Go to catalog'`

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/routing/` or `test/routing/`
- `flutter test test/routing/app_router_test.dart` -- expected: all tests pass
- `flutter test` -- expected: all tests pass