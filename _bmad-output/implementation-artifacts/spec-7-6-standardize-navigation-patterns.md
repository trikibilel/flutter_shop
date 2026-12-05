---
title: 'Story 7.6 — Standardize navigation patterns across all pages'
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

**Problem:** Across 15+ pages, navigation patterns are inconsistent: some use `context.go()` (replace), some use `context.push()` (stack), some use `Navigator.of(context).push()`, and some use `Navigator.of(context).pushReplacement()`. This leads to unpredictable back button behavior and navigation stack issues.

**Approach:** Audit all navigation calls in the codebase. Establish and enforce clear rules:
- `context.go('/route')` — for replacing current route (most navigation: catalog → detail, login, checkout, etc.)
- `context.push('/route')` — only for true stack navigation where back should return to caller (e.g., product detail → compare, opening a modal-like flow)
- No direct `Navigator.of(context).push*` calls — always use `go_router` extension methods.
- Document the pattern in a `NAVIGATION.md` or code comments for future consistency.

## Boundaries & Constraints

**Always:**
- Use `context.go()` for: catalog → product detail, catalog → compare, cart → checkout, login/register, logout, admin navigation.
- Use `context.push()` only for: product detail → compare (user may want to go back to detail), any true modal/stack flow.
- No `Navigator.of(context).push()`, `pushReplacement()`, `pushAndRemoveUntil()` anywhere.
- All navigation uses `go_router` extension methods on `BuildContext`.
- Back button behavior is predictable: `go` replaces (back goes to previous route in stack), `push` stacks (back returns to caller).

**Never:**
- No `Navigator.of(context)` direct calls for navigation.
- No mixing `go` and `push` for the same logical flow.
- No `push` where `go` is correct (causes double-back issues).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Navigation Method | Back Behavior |
|----------|--------------|---------------------------|---------------|
| Catalog → Product detail | Tap product card | `context.go('/product/:id')` | Back → catalog |
| Catalog → Compare | Tap compare FAB | `context.go('/compare')` | Back → catalog |
| Product detail → Compare | Tap compare from detail | `context.push('/compare')` | Back → product detail |
| Cart → Checkout | Tap checkout | `context.go('/checkout')` | Back → cart (or catalog if cart cleared) |
| Login success | Valid credentials | Router redirect (go) | Back → catalog |
| Logout | Tap logout | Router redirect (go) | Exits app (login is root) |
| Admin → Admin products | Tap products | `context.go('/admin/products')` | Back → admin home |
| Compare → Product detail | Tap product in compare | `context.go('/product/:id')` | Back → compare |

</frozen-after-approval>

## Code Map

- `lib/features/catalog/catalog_page.dart` -- AUDIT: all navigation calls
- `lib/features/product/product_detail_page.dart` -- AUDIT: compare navigation uses push
- `lib/features/product/compare_page.dart` -- AUDIT: product tap uses go
- `lib/features/cart/cart_page.dart` -- AUDIT: checkout uses go
- `lib/features/checkout/checkout_page.dart` -- AUDIT: navigation
- `lib/features/orders/orders_page.dart` -- AUDIT: order detail tap uses go
- `lib/features/orders/order_detail_page.dart` -- AUDIT: navigation
- `lib/features/auth/login_page.dart` -- AUDIT: no imperative nav on success (Story 7.4)
- `lib/features/auth/register_page.dart` -- AUDIT: registration success uses router redirect
- `lib/features/admin/admin_home.dart` -- AUDIT: admin nav uses go
- `lib/features/admin/product_form_page.dart` -- AUDIT: save/delete uses go
- `lib/features/admin/admin_orders_page.dart` -- AUDIT: order tap uses go
- Search: `grep -r "Navigator.of" lib/` -- REPLACE all with go_router extensions
- `test/routing/app_router_test.dart` -- ADD: tests for back behavior consistency

## Tasks & Acceptance

**Execution:**
- [ ] Audit all navigation calls in `lib/features/` and `lib/routing/`
- [ ] Replace all `Navigator.of(context).push*` with `context.go()` or `context.push()` per rules
- [ ] Verify product detail → compare uses `push`, all others use `go`
- [ ] `test/routing/app_router_test.dart` -- add tests for back behavior on key flows
- [ ] `flutter analyze` -- no issues in touched files
- [ ] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given `grep -r "Navigator.of" lib/`, then no direct Navigator navigation calls found
- Given catalog → product detail → back, then returns to catalog
- Given product detail → compare → back, then returns to product detail
- Given cart → checkout → back, then returns to cart (or catalog)
- Given login → success → back, then returns to catalog (not login)
- Given admin home → products → back, then returns to admin home
- Given `flutter analyze`, then no issues in touched files
- Given `flutter test`, then all routing tests pass including back behavior tests