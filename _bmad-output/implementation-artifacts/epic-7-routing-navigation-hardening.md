# Epic 7 Context: Routing & Navigation Hardening

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Harden the routing layer so it never crashes in production, enforces authorization at the router level (not just page level), and provides consistent, predictable navigation across all 15+ pages. The routing analysis revealed 11 critical issues: unknown routes throw AssertionError (production crash), order detail access only checked at page level, inconsistent push vs go for login, double navigation on login success, admin redirect loses returnTo parameter, and more. This epic fixes all routing defects and adds test coverage and monitoring so regressions are caught before they reach users. The epic is done when every route is guarded correctly, unknown routes show a friendly error page, navigation patterns are standardized, and route guard tests pass.

## Stories

- Story 7.1: Handle unknown routes gracefully (no AssertionError crash in prod)
- Story 7.2: Move order detail access control to router level (not just page level)
- Story 7.3: Fix inconsistent push vs go for login navigation
- Story 7.4: Fix double navigation on login success
- Story 7.5: Fix admin redirect losing returnTo parameter
- Story 7.6: Standardize navigation patterns across all 15+ pages
- Story 7.7: Add route guard tests for auth and admin routes
- Story 7.8: Implement proper deep link handling for protected routes
- Story 7.9: Fix router redirect logic for guest vs authenticated flows
- Story 7.10: Add navigation analytics/error boundary for routing issues

## Requirements & Constraints

- Android-first and Android only. "Done" means it runs on a device or emulator, `flutter analyze` is clean in touched files, and the commit carries the story ID.
- All routing must use `go_router` declarative redirects — no imperative `Navigator.push` for auth-guarded flows.
- Unknown routes must render a friendly error page (not crash with AssertionError).
- Authorization checks happen in the router's redirect hook using `AuthController` role resolution.
- The `returnTo` query parameter must be preserved through login, admin redirect, and logout flows.
- Login navigation must use `context.go()` (replace) not `context.push()` (stack) to avoid double-back issues.
- Double navigation on login success is eliminated by ensuring redirect fires exactly once per auth state change.
- Admin redirect must preserve `returnTo` when redirecting customers away from admin routes.
- All 15+ pages audited for consistent `go_router` usage: `go` for replace, `push` only for true stack navigation.
- Route guard tests cover: unauthenticated guarded routes → login with returnTo, customer admin redirect, admin access, cold start restore, logout from guarded route, login with returnTo, deep link handling.
- Deep links to protected routes work: unauthenticated → login → returnTo, authenticated wrong role → redirect.
- Router redirect logic correctly distinguishes: public routes (catalog, search, compare, product detail, cart), guarded routes (checkout, orders, order detail), admin routes (admin, admin products, admin orders, seed).
- Navigation error boundary catches routing exceptions and logs them without crashing.
- Visual rules: Material 3, one seed colour, no gradients, elevation ≤ 1, corner radii 12 (controls) / 16 (cards), spacing scale 4/8/12/16/24. No colour literal outside the theme files.

## Technical Decisions

- Stack: Flutter 3.47.5 / Dart 3.13.4, Material 3. State via `provider` + `ChangeNotifier`; navigation via `go_router` (declarative redirects for auth and role guards); `firebase_auth`, `cloud_firestore`, `shared_preferences`, `flutter_local_notifications`, `intl`.
- Router at `routing/app_router.dart` is the single source of truth for all navigation logic.
- Auth state via `AuthController` (already provides `currentAppUser` with role, `authStateChanges` stream).
- Route classification: public (`/`, `/catalog`, `/search`, `/product/:id`, `/compare`, `/cart`), guarded (`/checkout`, `/orders`, `/orders/:id`), admin (`/admin`, `/admin/products`, `/admin/products/:id`, `/admin/orders`).
- `returnTo` preserved as query parameter on login redirect, restored after successful authentication.
- Error page for unknown routes at `/404` (or catch-all route) using shared `ErrorState` widget.
- Route guard tests in `test/routing/app_router_test.dart` extended with new scenarios.
- Navigation analytics via `NavigatorObserver` or `GoRouter` redirect logging for monitoring.

## UX & Interaction Patterns

- Unknown route: friendly "Page not found" with "Go to catalog" action button (uses `ErrorState` widget).
- Login redirect: seamless — user taps guarded route, sees login, signs in, lands on intended page.
- Admin redirect: customer deep-linking `/admin` sees catalog with a toast/snackbar "Admin access required".
- No double navigation: back button from post-login destination goes to catalog, not login.
- Consistent transitions: `go` replaces, `push` stacks — predictable back behavior.
- Loading states during role fetch for redirect decisions.

## Cross-Story Dependencies

- 7.1 (Unknown routes) is foundational — error page widget used by other stories.
- 7.2 (Order detail router guard) depends on 7.9 (redirect logic) for consistent role check.
- 7.3 (Push vs go) and 7.4 (Double nav) are tightly coupled — fix together in router redirect.
- 7.5 (Admin returnTo) depends on 7.9 (redirect logic) and 7.3/7.4 (login nav fix).
- 7.6 (Standardize patterns) audits all pages after 7.1-7.5 fixes are in place.
- 7.7 (Route guard tests) validates 7.1-7.6 fixes.
- 7.8 (Deep links) depends on 7.9 (redirect logic) and 7.2 (order detail guard).
- 7.9 (Redirect logic) is the core fix enabling 7.2, 7.3, 7.4, 7.5, 7.8.
- 7.10 (Analytics/error boundary) wraps all routing after 7.1-7.9 are stable.
- Epics 1-6 depend on stable routing: Epic 1 (auth guard), Epic 4 (checkout/orders), Epic 5 (admin).