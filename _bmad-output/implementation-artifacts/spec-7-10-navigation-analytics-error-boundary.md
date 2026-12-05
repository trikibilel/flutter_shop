---
title: 'Story 7.10 — Add navigation analytics/error boundary for routing issues'
type: 'feature'
created: '2026-12-03'
status: 'backlog'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: ''
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Routing errors (AssertionError on unknown routes, redirect loops, double navigation) are not monitored in production. There's no visibility into navigation failures or user navigation patterns.

**Approach:** Add a `NavigatorObserver` (or `GoRouter` observer) that logs navigation events and errors to a local analytics buffer and console. Wrap the router's redirect/error handling in a try-catch boundary that logs exceptions without crashing. Expose a simple `NavigationAnalytics` service that can be extended for production analytics (Firebase Analytics, etc.). For now, log to console with structured format for debugging.

## Boundaries & Constraints

**Always:**
- `NavigatorObserver` logs: route push, replace, pop, remove, and errors.
- Redirect hook wrapped in try-catch; exceptions logged with route context.
- Unknown route error logged with attempted path.
- Double navigation detection: log warning if same route navigated twice within 500ms.
- Console logs use structured format: `[NAV] event=push route=/checkout from=/cart user=authenticated`
- No PII in logs (no email, UID — only role: guest/customer/admin).
- Analytics service is a `ChangeNotifier` provided at app level for future extension.

**Never:**
- No crash on routing errors — all caught and logged.
- No external network calls in analytics (local only for now).
- No performance impact — logging is async/non-blocking.
- No logging of sensitive data.

## I/O & Edge-Case Matrix

| Event | Log Output | Notes |
|-------|------------|-------|
| Route push | `[NAV] push route=/product/123 from=/catalog role=guest` | — |
| Route replace (go) | `[NAV] replace route=/checkout from=/cart role=customer` | — |
| Route pop (back) | `[NAV] pop route=/checkout to=/cart role=customer` | — |
| Redirect | `[NAV] redirect from=/checkout to=/login?returnTo=%2Fcheckout reason=unauthenticated` | — |
| Role redirect | `[NAV] redirect from=/admin to=/login?returnTo=%2Fadmin reason=customer_not_admin` | — |
| Unknown route | `[NAV] error=unknown_route attempted=/unknown role=guest` | ErrorState rendered |
| Redirect loop detected | `[NAV] warning=redirect_loop route=/checkout count=3` | Breaks loop |
| Double navigation | `[NAV] warning=double_nav route=/checkout within=200ms` | Story 7.4 fix |
| Auth state change | `[NAV] auth_change from=guest to=customer` | — |

</frozen-after-approval>

## Code Map

- `lib/routing/navigation_analytics.dart` -- NEW: `NavigationAnalytics` class (ChangeNotifier) with `logEvent()`, `logError()`, `logWarning()`
- `lib/routing/app_router.dart` -- MODIFY: add `NavigationAnalytics` as `observers` to `GoRouter`; wrap redirect in try-catch
- `lib/app.dart` -- MODIFY: provide `NavigationAnalytics` via `Provider`
- `lib/features/auth/auth_controller.dart` -- MODIFY: notify analytics on auth state change
- `test/routing/navigation_analytics_test.dart` -- NEW: unit tests for analytics logging

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/navigation_analytics.dart` -- create `NavigationAnalytics` service with structured logging
- [ ] `lib/routing/app_router.dart` -- add `NavigationAnalytics` to `GoRouter` observers; wrap redirect in try-catch
- [ ] `lib/app.dart` -- provide `NavigationAnalytics` in provider tree
- [ ] `lib/features/auth/auth_controller.dart` -- call analytics on auth state change
- [ ] `test/routing/navigation_analytics_test.dart` -- unit tests for analytics methods
- [ ] `flutter test` -- all tests pass
- [ ] `flutter analyze` -- no issues in touched files
- [ ] Manual test: run app, navigate, verify console logs show structured navigation events

**Acceptance Criteria:**
- Given any navigation event (push, replace, pop), then structured log appears in console
- Given redirect (auth or role), then log shows from, to, and reason
- Given unknown route, then error logged with attempted path and ErrorState rendered
- Given double navigation attempt, then warning logged
- Given auth state change, then log shows transition
- Given redirect loop (if any), then warning logged and loop broken
- Given `flutter test`, then all analytics tests pass
- Given `flutter analyze`, then no issues in touched files
- Given manual testing, then console shows useful navigation debugging info