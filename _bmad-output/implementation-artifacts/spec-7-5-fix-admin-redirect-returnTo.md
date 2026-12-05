---
title: 'Story 7.5 — Fix admin redirect losing returnTo parameter'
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

**Problem:** When a customer (non-admin) deep-links or navigates to an admin route (e.g., `/admin`), the router redirects them to `/catalog` but loses the original `returnTo` parameter. If the customer then logs in as an admin, they should be redirected to the originally requested admin route, not the catalog.

**Approach:** In the router's redirect hook, when an authenticated customer accesses an admin route, preserve the original `returnTo` (or the admin route itself) in the redirect to catalog. When the user later logs in as admin, the preserved `returnTo` should be used. Alternatively, redirect customer to `/login?returnTo=%2Fadmin` (with the admin route as returnTo) so that after admin login they reach the admin panel.

## Boundaries & Constraints

**Always:**
- Customer accessing admin route redirects to `/login?returnTo=%2Fadmin` (not `/catalog` directly).
- Admin accessing admin route allowed.
- `returnTo` preserved through the login flow for admin routes.
- Show a snackbar/toast "Admin access required" when customer redirected from admin route.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.

**Never:**
- No redirect to `/catalog` losing the admin intent.
- No silent redirect without user feedback.
- No `returnTo` pointing to admin route for non-admin users after login.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Customer deep-links `/admin` | Authenticated, role `customer`, `/admin` | Redirect to `/login?returnTo=%2Fadmin`; show "Admin access required" snackbar | Snackbar shown |
| Customer deep-links `/admin/products` | Authenticated, role `customer`, `/admin/products` | Redirect to `/login?returnTo=%2Fadmin%2Fproducts`; show snackbar | Snackbar shown |
| Admin deep-links `/admin` | Authenticated, role `admin`, `/admin` | Redirect allows access; admin page renders | N/A |
| Unauthenticated deep-links `/admin` | No session, `/admin` | Redirect to `/login?returnTo=%2Fadmin` | N/A |
| Customer logs in as admin via returnTo | Customer → logout → login as admin, `returnTo=%2Fadmin` | Redirect to `/admin` after admin login | N/A |

</frozen-after-approval>

## Code Map

- `lib/routing/app_router.dart` -- MODIFY: in redirect hook, when customer hits admin route, redirect to `/login?returnTo=<adminRoute>` instead of `/catalog`; preserve full admin path in returnTo
- `lib/features/catalog/catalog_page.dart` -- MODIFY: show snackbar when redirected from admin route (check for query param or navigator observer)
- `lib/routing/app_router.dart` -- ADD: helper to detect admin route and extract returnTo for admin
- `test/routing/app_router_test.dart` -- ADD: tests for admin redirect preserving returnTo

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/app_router.dart` -- modify admin route redirect for customers to preserve returnTo as admin route
- [ ] `lib/features/catalog/catalog_page.dart` -- show "Admin access required" snackbar when redirected from admin
- [ ] `test/routing/app_router_test.dart` -- add tests for admin redirect preserving returnTo
- [ ] `flutter analyze` -- no issues in touched files
- [ ] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given a customer deep-links `/admin`, then they are redirected to `/login?returnTo=%2Fadmin` with "Admin access required" snackbar
- Given a customer deep-links `/admin/products`, then they are redirected to `/login?returnTo=%2Fadmin%2Fproducts` with snackbar
- Given an admin deep-links `/admin`, then they access the admin page directly
- Given a customer logs out and logs in as admin with `returnTo=%2Fadmin`, then they land on `/admin`
- Given `flutter analyze`, then no issues in touched files
- Given `flutter test`, then all routing tests pass including admin returnTo tests