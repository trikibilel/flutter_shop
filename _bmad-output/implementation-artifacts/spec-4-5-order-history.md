---
title: 'Story 4.5: Order history'
type: 'feature'
created: '2026-12-01'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'abbcaff74cb17d1630af1be34867faa49e98b576'
---

<!-- Target: 900–1300 tokens. Above 1600 = high risk of context rot.
     Never over-specify "how" — use boundaries + examples instead.
     Cohesive cross-layer stories (DB+BE+UI) stay in ONE file.
     IMPORTANT: Remove all HTML comments when filling this template. -->

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Shoppers can place orders (story 4.4) but have no way to view their order history. The `/orders` route exists but shows a placeholder.

**Approach:** Create an orders history page at `/orders` (guarded route, requires auth) that lists the user's orders newest first. Each entry shows date, total, item count, and status chip. Tapping an order opens a detail page with line items and snapshot prices. Empty state points to catalog.

## Boundaries & Constraints

**Always:**
- `/orders` is a guarded route (requires authentication) — guest hitting it is sent to login with `returnTo=/orders`
- Lists only the signed-in user's orders (firestore query with `where('userId', isEqualTo: userId)`)
- Orders sorted newest first (by `createdAt` descending)
- Each entry shows: date, total, item count, status chip
- Tapping opens order detail with line items and snapshot prices
- No orders → empty state with "Browse products" button navigating to catalog

**Never:**
- No cross-user order access (security rules enforce: customer can only read their own orders)
- No order modification from history (admin-only in story 5.6)
- No payment details shown (out of scope)

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_ORDERS_LIST | Authenticated user with 3 orders, opens `/orders` | List shows 3 entries newest first, each with date, total, item count, status chip | N/A |
| ORDER_DETAIL | User taps an order in list | Navigates to `/orders/{orderId}`, shows order lines, snapshot prices, status, timestamps | N/A |
| EMPTY_ORDERS | Authenticated user with no orders, opens `/orders` | Empty state with "Browse products" button to catalog | N/A |
| GUEST_ORDERS | Guest navigates to `/orders` | Redirected to `/login?returnTo=/orders` | N/A |
| ORDERS_LOAD_ERROR | Firestore query fails | Error state with retry button | Network error, permission denied |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/features/orders/orders_page.dart` — NEW: OrdersPage at `/orders` route, lists user's orders with loading/empty/error states
- `lib/features/orders/order_detail_page.dart` — NEW: OrderDetailPage at `/orders/:orderId` route, shows order details
- `lib/routing/app_router.dart` — MODIFY: Replace orders placeholder with OrdersPage, add OrderDetailPage route
- `lib/data/repositories/order_repository.dart` — EXISTING: Already has `getUserOrders()` method
- `lib/app.dart` — EXISTING: OrderRepository already provided
- `test/features/orders/orders_page_test.dart` — NEW: Widget tests for OrdersPage
- `test/features/orders/order_detail_page_test.dart` — NEW: Widget tests for OrderDetailPage

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/orders/orders_page.dart` — Create OrdersPage with order list, loading/empty/error states — RATIONALE: Main orders history UI
- [ ] `lib/features/orders/order_detail_page.dart` — Create OrderDetailPage with order lines, snapshot prices, status — RATIONALE: Order detail view
- [ ] `lib/routing/app_router.dart` — Replace orders placeholder with OrdersPage, add OrderDetailPage route — RATIONALE: Wire real orders pages
- [ ] Tests for both new pages — RATIONALE: Verify behavior

**Acceptance Criteria:**
- Given an authenticated user with 3 orders, when I open `/orders`, I see a list of 3 entries newest first, each showing date, total, item count, and status chip.
- When I tap an order, I navigate to `/orders/{orderId}` and see all line items with snapshot prices, order total, status, and timestamps.
- Given an authenticated user with no orders, when I open `/orders`, I see an empty state with "Browse products" button that navigates to catalog.
- Given a guest user, when I navigate to `/orders`, I am redirected to login with `returnTo=/orders`.
- Security rules prevent reading another user's orders (verified by firestore rules).
- `flutter analyze` reports no issues in touched files.
- All tests pass.

## Implementation Notes

OrderRepository.getUserOrders() already exists and queries Firestore correctly. The UI just needs to consume it.

## Spec Change Log

## Review Triage Log

## Design Notes

**Orders page layout:**
- AppBar: "Order History" with back button
- Loading: LoadingView while fetching
- Error: ErrorState with retry
- Empty: EmptyState with "Browse products" → catalog
- List: ListView of order cards
  - Each card: date, total (prominent), item count, status chip
  - Status chip colors: pending=amber, shipped=blue, delivered=green, cancelled=red
  - Tap → navigate to detail

**Order detail page layout:**
- AppBar: "Order {orderId}" with back button
- Header: order status chip (large), order date, order total
- List: order lines with name, brand, qty, unit price (snapshot), line total
- Footer: order total, status, createdAt, updatedAt

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test test/features/orders/orders_page_test.dart` — expected: all tests pass
- `flutter test test/features/orders/order_detail_page_test.dart` — expected: all tests pass

**Manual checks:**
- Authenticated user with orders → /orders → see list → tap → detail
- Authenticated user no orders → /orders → empty state → browse products
- Guest → /orders → redirect to login → login → back to orders