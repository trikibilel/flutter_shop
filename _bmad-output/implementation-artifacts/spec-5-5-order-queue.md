---
title: 'Story 5.5: Order queue'
type: 'feature'
created: '2026-12-02'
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

**Problem:** Admins can add products and seed demo data, but there's no way to view and manage orders. The admin needs an order queue at `/admin/orders` that lists all orders with customer email, total, and status, with filtering capabilities.

**Approach:** Create an admin orders page at `/admin/orders` that:
1. Lists all orders newest first with customer email, total, and status
2. Provides filter by status (all, pending, shipped, delivered, cancelled)
3. Shows loading, empty, and error states
4. Only accessible to admins (router guard + security rules)
5. Clicking an order navigates to detail view (reusing existing OrderDetailPage)

## Boundaries & Constraints

**Always:**
- Route at `/admin/orders` (guarded, admin-only)
- Lists ALL orders (not just current user's)
- Orders sorted newest first (by createdAt descending)
- Each entry shows: customer email, total, status chip, date
- Filter by status dropdown/radio group
- Loading state while fetching
- Empty state when no orders exist
- Error state with retry
- Click order → navigate to detail (reusing OrderDetailPage at `/orders/{orderId}`)

**Never:**
- Customer identity exposed to non-admins (router guard + security rules)
- Order modification from queue (that's story 5.6)
- Pagination for now (keep simple, all orders)

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_ORDERS_LIST | Admin opens `/admin/orders`, 10 orders exist | List shows 10 orders newest first with email, total, status | N/A |
| FILTER_BY_STATUS | Admin selects "shipped" filter | Only shipped orders shown | N/A |
| EMPTY_ORDERS | No orders in Firestore | Empty state with "No orders yet" | N/A |
| LOADING_STATE | Firestore query in progress | LoadingView shown | N/A |
| ERROR_STATE | Firestore query fails | ErrorState with retry button | Network error, permission denied |
| NON_ADMIN_ACCESS | Customer navigates to `/admin/orders` | Redirected to catalog (router guard) | Security rules deny read |
| CLICK_ORDER | Admin taps order | Navigates to `/orders/{orderId}` | N/A |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/features/admin/admin_orders_page.dart` — NEW: AdminOrdersPage at `/admin/orders` with order list, filter, states
- `lib/data/repositories/order_repository.dart` — MODIFY: Add `getAllOrders()` and `getOrdersByStatus()` methods
- `lib/routing/app_router.dart` — MODIFY: Add `/admin/orders` route (guarded, admin-only)
- `lib/app.dart` — EXISTING: OrderRepository already provided
- `test/features/admin/admin_orders_page_test.dart` — NEW: Widget tests for admin orders page

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/admin/admin_orders_page.dart` — Create AdminOrdersPage with order list, filter dropdown, loading/empty/error states — RATIONALE: Main admin orders UI
- [ ] `lib/data/repositories/order_repository.dart` — Add `getAllOrders()` and `getOrdersByStatus(OrderStatus?)` methods — RATIONALE: Data layer for admin order queries
- [ ] `lib/routing/app_router.dart` — Add `/admin/orders` route (guarded, admin-only) — RATIONALE: Wire admin orders page into navigation
- [ ] Tests for admin orders page — RATIONALE: Verify behavior

**Acceptance Criteria:**
- Admin opens `/admin/orders` → sees list of all orders newest first with email, total, status
- Admin filters by status → only matching orders shown
- No orders → empty state shown
- Loading → LoadingView shown
- Error → ErrorState with retry
- Customer → redirected to catalog
- Click order → navigates to detail page
- `flutter analyze` reports no issues in touched files
- All tests pass

## Implementation Notes

Reuse existing Order model, OrderDetailPage, and OrderStatus enum. The order detail page already exists at `/orders/{orderId}` from story 4.5.

## Spec Change Log

## Review Triage Log

## Design Notes

**Admin Orders Page Layout:**
- AppBar: "Order Queue" with back button
- Filter bar: Dropdown/radio group for status (All, Pending, Shipped, Delivered, Cancelled)
- Body: ListView of order cards
  - Each card: customer email, total (prominent), status chip, date
  - Tap → navigate to detail
- Empty state: "No orders yet" with icon
- Loading: LoadingView
- Error: ErrorState with retry

**Order card:**
- Row 1: Customer email + Date
- Row 2: Total (prominent) + Status chip

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test test/features/admin/admin_orders_page_test.dart` — expected: all tests pass

**Manual checks:**
- Admin login → Admin home → "Orders" → see list
- Filter by status → list updates
- Click order → detail page
- Customer login → `/admin/orders` → redirect to catalog