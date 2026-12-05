---
title: 'Story 7.3 — Fix inconsistent push vs go for login navigation'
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

**Problem:** Navigation to login uses inconsistent methods across the codebase — some places use `context.push('/login')` (stacks) while others use `context.go('/login')` (replaces). This causes unpredictable back button behavior: sometimes back from login goes to the previous screen, sometimes it exits the app. Login should always use `go` (replace) so back from post-login destination returns to catalog, not login.

**Approach:** Audit all navigation calls to `/login` and `/register` routes. Standardize on `context.go()` for login/register navigation. The router's redirect hook already handles `returnTo` via query parameter, so imperative navigation to login should always be `go` with `returnTo` in query params. Update any `push` calls to `go`.

## Boundaries & Constraints

**Always:**
- Login/register navigation uses `context.go('/login?returnTo=...')` or `context.go('/register?returnTo=...')`.
- `returnTo` query parameter preserves the intended destination.
- No `context.push()` to login or register routes anywhere in the codebase.
- Back button from post-login destination goes to catalog (or previous public route), never to login.

**Never:**
- No `context.push('/login')` or `context.push('/register')` in any feature.
- No imperative navigation that bypasses the router's redirect logic.
- No double navigation (push then go) to login.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Guest taps checkout button | On `/catalog`, taps checkout | `context.go('/login?returnTo=%2Fcheckout')` | N/A |
| Guest taps order history | On `/catalog`, taps orders | `context.go('/login?returnTo=%2Forders')` | N/A |
| Guest taps admin entry (customer) | On `/catalog`, taps admin | `context.go('/login?returnTo=%2Fadmin')` | N/A |
| Deep link to guarded route | App closed, open `/orders` | Router redirect to `/login?returnTo=%2Forders` | N/A |
| Back from login (no returnTo) | On `/login`, taps back | Exits app (login is root of stack) | N/A |
| Back from post-login destination | Signed in, on `/checkout`, taps back | Goes to `/catalog` (not login) | N/A |

</frozen-after-approval>

## Code Map

- `lib/features/catalog/catalog_page.dart` -- MODIFY: change any `push('/login')` to `go('/login?returnTo=...')`
- `lib/features/cart/cart_page.dart` -- MODIFY: change checkout button navigation to `go` with returnTo
- `lib/features/orders/orders_page.dart` -- MODIFY: change any login navigation to `go` with returnTo
- `lib/features/admin/admin_home.dart` -- MODIFY: ensure admin entry uses `go` with returnTo
- `lib/routing/app_router.dart` -- VERIFY: redirect hook reads `returnTo` from query params correctly
- Search all `.dart` files for `push.*login` or `push.*register` -- REPLACE with `go`

## Tasks & Acceptance

**Execution:**
- [ ] Search codebase for `context.push.*login` and `context.push.*register` — replace all with `context.go` + `returnTo`
- [ ] `lib/features/catalog/catalog_page.dart` -- fix checkout/admin entry navigation
- [ ] `lib/features/cart/cart_page.dart` -- fix checkout navigation
- [ ] `lib/features/orders/orders_page.dart` -- fix order history navigation
- [ ] `lib/features/admin/admin_home.dart` -- fix admin navigation
- [ ] `test/routing/app_router_test.dart` -- add test: back from post-login destination goes to catalog, not login
- [ ] `flutter analyze` -- no issues in touched files
- [ ] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given a guest on catalog taps checkout, then navigation uses `go` with `returnTo` and back from checkout goes to catalog
- Given a guest on catalog taps order history, then navigation uses `go` with `returnTo` and back from orders goes to catalog
- Given a guest deep-links `/orders`, then router redirects to login with `returnTo` and back from orders goes to catalog
- Given `grep -r "push.*login" lib/` and `grep -r "push.*register" lib/`, then no matches found
- Given `flutter analyze`, then no issues in touched files
- Given `flutter test`, then all routing tests pass