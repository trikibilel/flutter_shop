---
title: 'Story 7.2 — Move order detail access control to router level'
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

**Problem:** Order detail access control is currently only checked at the page level (`OrderDetailPage`), not at the router level. This means a user could potentially access another user's order detail via deep link before the page-level check redirects them. Authorization must be enforced in the router's redirect hook for consistent, early enforcement.

**Approach:** Add `/orders/:id` to the router's guarded routes. In the redirect hook, for authenticated users, verify the order belongs to the current user (or user is admin) before allowing access. If not authorized, redirect to `/orders` (order history) with a message. This mirrors the Firestore security rule but at the router level for immediate UX feedback.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Router redirect checks order ownership via `OrderRepository` before allowing `/orders/:id` access.
- Unauthorized access to another user's order redirects to `/orders` (order history).
- Admin users can access any order detail.
- Preserve `returnTo` for unauthenticated users: redirect to `/login?returnTo=%2Forders%2F{id}`.
- No colour literals outside `app_theme.dart` / `app_tokens.dart`.

**Never:**
- No page-level-only authorization for order detail.
- No direct Firestore read in redirect for performance — use cached order list or lightweight check.
- No crash or 404 for unauthorized access — redirect with context.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Authenticated customer owns order | User on `/orders/:ownId` | Redirect allows access; order detail renders | N/A |
| Authenticated customer accesses other's order | User on `/orders/:otherId` | Redirect to `/orders` (order history) | Show snackbar "You can only view your own orders" |
| Admin accesses any order | Admin on `/orders/:anyId` | Redirect allows access; order detail renders | N/A |
| Unauthenticated user deep-links order | No session, `/orders/:id` | Redirect to `/login?returnTo=%2Forders%2F{id}` | N/A |
| Unauthenticated user logs in via returnTo | Valid credentials, returnTo order detail | Redirect to `/orders/:id` after auth; ownership checked | If not owner, redirect to `/orders` |
| Order not found | Valid auth, `/orders/:missingId` | Order detail page handles via its empty state | Page shows "Order not found" empty state |

</frozen-after-approval>

## Code Map

- `lib/routing/app_router.dart` -- MODIFY: add `/orders/:id` to guarded routes in `AppRoutes.isGuardedRoute`; in redirect hook, check ownership via `OrderRepository.isOrderOwner` for authenticated users accessing `/orders/:id`; admin bypasses check; redirect unauthorized to `/orders` with message via query param
- `lib/data/repositories/order_repository.dart` -- EXTEND: add `Future<bool> isOrderOwner(String orderId, String userId)` lightweight ownership check (queries single order doc by ID, compares userId)
- `lib/features/orders/order_detail_page.dart` -- MODIFY: remove page-level ownership check in `_fetchOrder` (now enforced at router); keep empty state for not-found; remove direct Firestore import for admin queries
- `test/routing/app_router_test.dart` -- ADD: tests for order detail router guard scenarios (owner access, non-owner redirect, admin access, unauthenticated deep link, returnTo flow)

## Implementation Notes

### Router Changes (`app_router.dart`)

1. **Update `AppRoutes.isGuardedRoute`** to include order detail route:
   - Match paths starting with `/orders/` (which covers `/orders/:id`)

2. **Add order detail handling in redirect hook** (after admin route check, before final allow):
   - Detect if location matches `/orders/:id` pattern
   - Extract `orderId` from path parameters
   - For authenticated non-admin users: call `OrderRepository.isOrderOwner(orderId, userId)`
   - If owner → allow (return null)
   - If not owner → redirect to `/orders?unauthorized=order_detail` (query param for snackbar)
   - Admin users → allow (return null)

3. **Handle unauthenticated users** - already covered by existing guarded route logic (redirects to login with returnTo)

### Repository Changes (`order_repository.dart`)

1. **Add `isOrderOwner` method to `OrderRepositoryInterface`**:
   ```dart
   Future<bool> isOrderOwner(String orderId, String userId);
   ```

2. **Implement in `OrderRepository`**:
   - Query single document: `orders.doc(orderId).get()`
   - Compare `data['userId']` with provided `userId`
   - Return `true` if match, `false` otherwise (including not found)
   - Catch exceptions → return `false` (fail closed)

### Page Changes (`order_detail_page.dart`)

1. **Remove `_fetchOrder` ownership logic** - router now guarantees access
2. **Simplify `_fetchOrder`** - just fetch order by ID (admin or owner)
3. **Remove `static final _firestore`** - no longer needed for admin queries
4. **Keep empty state handling** for order not found (404 case)

### Message Display

- Redirect unauthorized access to `/orders?unauthorized=order_detail`
- `OrdersPage` reads query param and shows snackbar on init

### Tests

Add to `app_router_test.dart`:
- Authenticated customer accessing own order detail → allowed
- Authenticated customer accessing other's order detail → redirected to `/orders`
- Admin accessing any order detail → allowed
- Unauthenticated user deep-linking order detail → redirected to login with returnTo
- Unauthenticated user logs in via returnTo → lands on order detail if owner, else `/orders`

## Tasks & Acceptance

**Execution:**
- [ ] `lib/routing/app_router.dart` -- add `/orders/:id` to guarded routes; implement ownership check in redirect hook
- [ ] `lib/data/repositories/order_repository.dart` -- add lightweight ownership verification method
- [ ] `lib/features/orders/order_detail_page.dart` -- remove page-level authorization logic
- [ ] `lib/features/orders/orders_page.dart` -- handle `unauthorized` query param for snackbar
- [ ] `test/routing/app_router_test.dart` -- add tests for all order detail guard scenarios
- [ ] `flutter analyze` -- no issues in touched files
- [ ] `flutter test` -- all tests pass

**Acceptance Criteria:**
- Given an authenticated customer, when they navigate to their own order detail, then they see the order detail
- Given an authenticated customer, when they navigate to another user's order detail (deep link), then they are redirected to `/orders` with a message
- Given an admin, when they navigate to any order detail, then they see the order detail
- Given an unauthenticated user, when they deep-link an order detail, then they are redirected to login with `returnTo` preserved
- Given an unauthenticated user logs in via `returnTo` to order detail, then they land on the order detail if owner, or `/orders` if not
- Given `flutter analyze`, then no issues in touched files
- Given `flutter test`, then all routing tests pass including new order detail guard tests

## Open Questions

None - all decisions are specified in the intent and investigation.