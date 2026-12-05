---
title: 'Story 7.9 — Fix router redirect logic for guest vs authenticated flows'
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

**Problem:** The router's redirect logic has inconsistencies in handling guest vs authenticated flows. Some public routes are incorrectly guarded, some guarded routes are accessible to guests, and the role resolution for authenticated users has edge cases (network failure, role fetch delay).

**Approach:** Refactor the redirect hook in `app_router.dart` with a clean, declarative route classification system. Define route sets: PUBLIC, GUARDED, ADMIN. For each incoming location, classify the route, then apply the correct logic:
- PUBLIC: always allow (catalog, search, product detail, compare, cart, login, register, splash, 404)
- GUARDED: require auth; unauthenticated → login with returnTo; authenticated customer → allow; authenticated admin → allow
- ADMIN: require auth + admin role; unauthenticated → login with returnTo; authenticated customer → login with returnTo; authenticated admin → allow
Handle role fetch failure gracefully (fail closed to customer). Ensure `refreshListenable` triggers redirect on auth state changes.

## Boundaries & Constraints

**Always:**
- Route classification is explicit and maintainable (not scattered conditionals).
- PUBLIC routes: `/`, `/catalog`, `/search`, `/product/:id`, `/compare`, `/cart`, `/login`, `/register`, `/splash`, `/404`
- GUARDED routes: `/checkout`, `/orders`, `/orders/:id`
- ADMIN routes: `/admin`, `/admin/products`, `/admin/products/:id`, `/admin/orders`
- Unauthenticated + GUARDED/ADMIN → `/login?returnTo=<urlEncodedLocation>`
- Authenticated customer + ADMIN → `/login?returnTo=<urlEncodedLocation>` (with snackbar)
- Authenticated admin + ADMIN → allow
- Role fetch failure → treat as customer (fail closed)
- `refreshListenable: authController` ensures redirect re-evaluates on auth changes.

**Never:**
- No hardcoded route strings in redirect logic — use constants/helpers.
- No missing route classifications.
- No redirect loops.
- No role fetch in redirect blocking UI — use cached `AppUser` from `AuthController`.

## I/O & Edge-Case Matrix

| Route | Unauthenticated | Authenticated Customer | Authenticated Admin |
|-------|-----------------|------------------------|---------------------|
| `/catalog` | Allow | Allow | Allow |
| `/search` | Allow | Allow | Allow |
| `/product/123` | Allow | Allow | Allow |
| `/compare` | Allow | Allow | Allow |
| `/cart` | Allow | Allow | Allow |
| `/login` | Allow | Redirect to `/catalog` | Redirect to `/catalog` |
| `/register` | Allow | Redirect to `/catalog` | Redirect to `/catalog` |
| `/checkout` | Login + returnTo | Allow | Allow |
| `/orders` | Login + returnTo | Allow | Allow |
| `/orders/abc` | Login + returnTo | Allow (if owner) / Redirect to `/orders` | Allow |
| `/admin` | Login + returnTo | Login + returnTo (snackbar) | Allow |
| `/admin/products` | Login + returnTo | Login + returnTo (snackbar) | Allow |
| `/admin/orders` | Login + returnTo | Login + returnTo (snackbar) | Allow |
| `/unknown` | 404 | 404 | 404 |

</frozen-after-approval>

## Code Map

- `lib/routing/app_router.dart` -- REFACTOR: rewrite redirect hook with route classification constants and clean logic
- `lib/routing/app_router.dart` -- ADD: `AppRoutes` class with `PUBLIC`, `GUARDED`, `ADMIN` route pattern sets; helpers `isPublic`, `isGuarded`, `isAdmin`
- `lib/features/auth/auth_controller.dart` -- VERIFY: `currentAppUser` cached, `notifyListeners` on auth change
- `test/routing/app_router_test.dart` -- EXTEND: tests for all route classifications in I/O matrix

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/app_router.dart` -- refactor redirect hook with route classification system
- [ ] `lib/routing/app_router.dart` -- add `AppRoutes` constants and helper methods
- [ ] `lib/features/auth/auth_controller.dart` -- verify cached `AppUser` used for role (no fetch in redirect)
- [ ] `test/routing/app_router_test.dart` -- add tests for all route classifications
- [ ] `flutter test test/routing/app_router_test.dart` -- all tests pass
- [ ] `flutter analyze` -- no issues in touched files

**Acceptance Criteria:**
- Given any PUBLIC route, then unauthenticated access allowed
- Given any GUARDED route, then unauthenticated redirects to login with returnTo
- Given any GUARDED route, then authenticated customer allowed (ownership for orders)
- Given any ADMIN route, then unauthenticated redirects to login with returnTo
- Given any ADMIN route, then authenticated customer redirects to login with returnTo + snackbar
- Given any ADMIN route, then authenticated admin allowed
- Given unknown route, then 404 rendered
- Given role fetch failure, then treated as customer (fail closed)
- Given `flutter test`, then all redirect logic tests pass
- Given `flutter analyze`, then no issues in touched files