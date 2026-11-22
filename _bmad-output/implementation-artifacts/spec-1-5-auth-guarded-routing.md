---
title: 'Story 1.5 — Auth-guarded routing'
type: 'feature'
created: '2026-11-22'
status: 'draft'
route: 'dispatch'
review_loop_iteration: 0
context: []
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The router currently allows unrestricted access to all routes. Visitors should browse the catalog as guests, but guarded routes (checkout, order history, admin) must redirect unauthenticated users to login and return them after sign-in. Customers must not see admin entry points, and deep-linked admin routes must redirect (not crash) for non-admins.

**Approach:** Extend the router's redirect hook to listen to `AuthController.authStateChanges`. For unauthenticated users, allow only splash, catalog, login, register; redirect guarded routes to login with a `returnTo` query parameter. For authenticated users, fetch `AppUser` from Firestore to resolve role. Customers get catalog access; admin routes redirect to catalog. Admins see an "Admin" entry in the app bar and can access admin routes. The splash page delegates to the redirect instead of hardcoding navigation.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Auth failures are presented as human copy, never raw Firebase error codes.
- Duplicate email error reads: "That email is already registered".
- Wrong credentials produce one message: "Invalid email or password".
- Session persists across app kill and relaunch; logout ends the session, clears the cart, and lands on login.
- Visitors browse without an account: catalog, search, compare are public, and the cart is local so it works for guests.
- Only checkout, order history, and admin routes require a session; a guest hitting one is sent to login and returned to the intended route afterwards.
- Admin UI must be unreachable for customers — hidden entry points and redirect (not crash) on a deep-linked admin route.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.

**Never:**
- No social login, no anonymous sign-in, no password reset flow (later story if needed).
- No distinction between "user not found" and "wrong password" in error messages.
- No direct Firestore writes in the login UI.
- No screen-level styling that bypasses tokens.
- No `google_fonts` — system font with tuned type scale.
- No blocking of public routes (catalog, search, compare) for guests.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Unauthenticated guest lands on `/catalog` | No session, initialLocation `/catalog` | Redirect allows access; catalog renders as guest | N/A |
| Unauthenticated guest lands on `/login` | No session, initialLocation `/login` | Redirect allows access; login page renders | N/A |
| Unauthenticated guest lands on `/register` | No session, initialLocation `/register` | Redirect allows access; register page renders | N/A |
| Unauthenticated guest navigates to `/checkout` (future) | No session, user taps checkout | Redirect to `/login?returnTo=%2Fcheckout` | N/A |
| Unauthenticated guest navigates to `/orders` (future) | No session, user taps order history | Redirect to `/login?returnTo=%2Forders` | N/A |
| Unauthenticated guest navigates to `/admin` (future) | No session, user deep-links admin | Redirect to `/login?returnTo=%2Fadmin` | N/A |
| Authenticated customer on `/catalog` | Valid session, role `customer` | Redirect allows access; catalog renders with logout button | N/A |
| Authenticated customer on `/admin` (future) | Valid session, role `customer` | Redirect to `/catalog` (not 404/crash) | N/A |
| Authenticated admin on `/admin` (future) | Valid session, role `admin` | Redirect allows access; admin page renders with admin entry point | N/A |
| Cold start with restored session | App killed, user had valid session | Splash shows, redirect reads restored user, routes to catalog (guest) or catalog (signed-in) | N/A |
| Login success with `returnTo` | User submits valid credentials, `returnTo` present | Redirect to `returnTo` path after auth state updates | If `returnTo` invalid, fallback to `/catalog` |
| Logout from guarded route | Signed-in user on `/checkout` taps logout | Session ends, redirect to `/login?returnTo=%2Fcheckout` | N/A |
| Role fetch fails (network) | Authenticated user, Firestore unavailable | Treat as customer (fail closed); allow catalog, block admin | No user-facing distinction — customer is safe default |

</frozen-after-approval>

## Code Map

- `lib/routing/app_router.dart` -- MODIFY: extend `redirect` hook to implement auth-based routing; add `AppRoutes` constants for guarded routes (`checkout`, `orders`, `admin`); integrate with `AuthController` via `Provider`; handle `returnTo` query param; fetch `AppUser` from `AuthRepository` for role resolution
- `lib/features/auth/auth_controller.dart` -- MODIFY: add `getCurrentUser()` method to fetch `AppUser` (role) for router; expose role stream or future for redirect consumption
- `lib/features/catalog/catalog_placeholder_page.dart` -- MODIFY: add admin entry point (app bar action or drawer item) visible only when `AppUser.isAdmin` is true; navigate to `/admin` on tap
- `lib/data/repositories/auth_repository.dart` -- EXISTING: already has `getCurrentUser()` returning `AppUser`; reuse for router role check
- `lib/data/models/app_user.dart` -- EXISTING: already has `isAdmin` getter; no changes needed
- `lib/app.dart` -- EXISTING: provides `AuthController` and `AuthRepository`; ensure `AuthRepository` is accessible to router (may need to pass via redirect closure or use a different pattern)

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/app_router.dart` -- replace placeholder redirect with full auth-based redirect logic; add route constants for `/checkout`, `/orders`, `/admin`; implement `returnTo` preservation on login redirect; fetch `AppUser` role from `AuthRepository` for authenticated users
- [ ] `lib/features/auth/auth_controller.dart` -- add `Future<AppUser?> getCurrentUser()` method delegating to `AuthRepository`; ensure it's accessible from router redirect context
- [ ] `lib/features/catalog/catalog_placeholder_page.dart` -- add admin entry point (IconButton in app bar with admin icon) visible only when `AuthController.currentUser?.isAdmin == true`; on tap navigate to `/admin`
- [ ] `lib/routing/app_router.dart` -- update `_SplashPage` to not auto-navigate; let redirect handle initial routing based on auth state
- [ ] `test/routing/app_router_test.dart` -- NEW: widget/unit tests covering redirect matrix (unauthenticated public routes, unauthenticated guarded routes → login with returnTo, customer admin redirect, admin access, cold start restore, logout from guarded route)

**Acceptance Criteria:**
- Given an unauthenticated user, when they navigate to `/catalog`, then they see the catalog as a guest (no login wall)
- Given an unauthenticated user, when they navigate to `/checkout` (or any guarded route), then they are redirected to `/login?returnTo=%2Fcheckout`
- Given an unauthenticated user redirected to login with `returnTo`, when they successfully sign in, then they are redirected to the `returnTo` path
- Given an authenticated customer (role `customer`), when they navigate to `/admin` (or deep-link), then they are redirected to `/catalog` — not a crash or 404
- Given an authenticated admin (role `admin`), when they navigate to `/admin`, then they see the admin page (placeholder for now)
- Given an authenticated admin, when they view the catalog, then they see an "Admin" entry point in the app bar
- Given a cold start with a restored session, when the app launches, then the splash shows briefly and the redirect routes to the correct destination based on auth state and role
- Given a signed-in user on a guarded route, when they tap logout, then the session ends and they are redirected to `/login?returnTo=<current_route>`
- `flutter analyze` reports no issues in touched files
- All tests pass

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

The redirect hook in `GoRouter` runs on every navigation and can return a new location to redirect to. It receives the `BuildContext` and `GoRouterState`. We can use `context.read<AuthController>()` to access auth state, and `context.read<AuthRepository>()` to fetch the `AppUser` for role resolution.

For role resolution, we need to fetch `AppUser` from Firestore. Since the redirect is synchronous, we have two options:
1. Cache the `AppUser` in `AuthController` when auth state changes (listen to `authStateChanges`, fetch `AppUser`, store `_appUser` and notify)
2. Make the redirect async by returning a `Future<String?>` (GoRouter supports async redirects)

Option 1 is preferred: `AuthController` already listens to `authStateChanges`; we can extend it to fetch `AppUser` on sign-in and store it. The redirect then reads `AuthController.currentAppUser?.isAdmin` synchronously.

The `returnTo` pattern: when redirecting an unauthenticated user from a guarded route, append `?returnTo=<encoded_path>` to the login URL. After successful login, the router's redirect will see the authenticated user and allow access to the `returnTo` path (or we handle it in the login page's success callback).

The splash page currently auto-navigates to `/catalog` after 500ms. With auth-based routing, the splash should wait for the initial auth state (or just let the redirect handle it). Since `AuthController` reads `currentUser` synchronously in its constructor, the redirect can immediately route correctly on cold start.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in `lib/` or `test/`
- `flutter test` -- expected: all tests pass, including new router redirect tests
- `flutter run -d <device>` -- expected: launches, guest sees catalog, login redirects with returnTo, admin sees admin entry point

**Manual checks (if no CLI):**
- Unauthenticated: catalog accessible, login/register accessible, guarded routes redirect to login with returnTo
- Login with returnTo: returns to intended route after success
- Customer: no admin entry point, admin routes redirect to catalog
- Admin: admin entry point visible in app bar, admin routes accessible
- Cold start: session restored, correct route shown
- Logout from guarded route: returns to login with returnTo