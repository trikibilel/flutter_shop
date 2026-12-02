---
title: 'Story 5.6: Change order status'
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

**Problem:** Admins can view all orders in the queue (story 5.5) but cannot change order statuses. The order lifecycle needs to be managed: pending → shipped → delivered, and pending → cancelled.

**Approach:** 
1. Add `updateOrderStatus(orderId, newStatus)` method to OrderRepository with transition validation
2. Create an admin order detail page that shows order details and allows status changes via dropdown
3. The existing `/orders/{orderId}` route (from story 4.5) will be reused - add admin-specific UI when accessed by admin
4. Status changes update `updatedAt` timestamp
5. Only valid transitions allowed: pending → shipped → delivered; pending → cancelled
6. No backwards transitions; delivered is terminal

## Boundaries & Constraints

**Always:**
- Only admins can change order status (enforced by router guard + security rules)
- Only valid transitions allowed:
  - pending → shipped
  - shipped → delivered
  - pending → cancelled
- No backwards transitions (e.g., shipped → pending not allowed)
- Delivered is terminal (no further transitions)
- Status change updates `updatedAt` to current timestamp
- Shopper's order history reflects change on next load (existing real-time listener)

**Never:**
- Customers cannot change order status
- No invalid transitions (e.g., cancelled → shipped)
- No direct pending → delivered (must go through shipped)
- No status change without admin authentication

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_PENDING_TO_SHIPPED | Admin on order detail, status=pending, selects "Shipped" | Status updated to shipped, updatedAt updated, UI refreshes | N/A |
| HAPPY_PATH_SHIPPED_TO_DELIVERED | Admin on order detail, status=shipped, selects "Delivered" | Status updated to delivered, updatedAt updated, UI refreshes | N/A |
| HAPPY_PATH_PENDING_TO_CANCELLED | Admin on order detail, status=pending, selects "Cancelled" | Status updated to cancelled, updatedAt updated, UI refreshes | N/A |
| INVALID_TRANSITION_SHIPPED_TO_PENDING | Admin tries to change shipped → pending | Button disabled/not shown for invalid transitions | N/A |
| INVALID_TRANSITION_DELIVERED_TO_ANY | Admin on delivered order | No status change options shown (terminal) | N/A |
| INVALID_TRANSITION_CANCELLED_TO_ANY | Admin on cancelled order | No status change options shown (terminal) | N/A |
| PERMISSION_DENIED | Customer tries to access admin order detail | Redirected to catalog | Security rules deny |
| NETWORK_ERROR | Status update fails | Error shown, status unchanged, retry offered | Network error, permission denied |
| SHOPPER_REFLECTS_CHANGE | Shopper views order history after admin changes status | Updated status shown on next load | N/A |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/data/models/order.dart` — EXISTING: OrderStatus enum and Order model with status, updatedAt
- `lib/data/repositories/order_repository.dart` — MODIFY: Add `updateOrderStatus(orderId, newStatus)` with transition validation
- `lib/features/admin/admin_order_detail_page.dart` — NEW: Admin-specific order detail page with status dropdown
- `lib/routing/app_router.dart` — MODIFY: Ensure admin order detail route (reuse `/orders/{orderId}` with admin detection)
- `lib/features/orders/order_detail_page.dart` — MODIFY: Add admin-specific UI when accessed by admin
- `test/features/admin/admin_order_detail_page_test.dart` — NEW: Widget tests for admin order detail page

## Tasks & Acceptance

**Execution:**
- [ ] `lib/data/repositories/order_repository.dart` — Add `updateOrderStatus(orderId, newStatus)` with transition validation — RATIONALE: Data layer for status updates
- [ ] `lib/features/orders/order_detail_page.dart` — Add admin-specific status dropdown when accessed by admin — RATIONALE: Reuse existing order detail page with admin UI
- [ ] `lib/routing/app_router.dart` — No new route needed, reuse existing `/orders/{orderId}` — RATIONALE: Single detail page for both admin and shopper
- [ ] Tests for status transitions and admin UI — RATIONALE: Verify behavior

**Acceptance Criteria:**
- Admin on order detail (pending) → sees "Shipped" and "Cancelled" options → selects "Shipped" → status updated to shipped, updatedAt updated
- Admin on order detail (shipped) → sees "Delivered" option → selects "Delivered" → status updated to delivered
- Admin on order detail (pending) → selects "Cancelled" → status updated to cancelled
- Delivered order → no status options shown (terminal)
- Cancelled order → no status options shown (terminal)
- Shipped order → no "Pending" option shown (no backwards)
- Invalid transition attempt → button disabled/not shown
- Network error → error shown, status unchanged, retry offered
- Shopper order history → reflects status change on next load
- `flutter analyze` reports no issues in touched files
- All tests pass

## Implementation Notes

The Order model already has `status` and `updatedAt` fields. The `updatedAt` should be updated on status change.

Valid transitions (from OrderStatus):
- pending → shipped, cancelled
- shipped → delivered
- delivered → (none, terminal)
- cancelled → (none, terminal)

## Spec Change Log

## Review Triage Log

## Design Notes

**Admin Order Detail Page:**
- Reuses existing OrderDetailPage layout
- Adds status dropdown in app bar or as a card when `isAdmin == true`
- Dropdown shows only valid next statuses based on current status
- On selection: shows confirmation dialog → calls repository → updates UI
- Shows loading state during update
- Shows error/success feedback

**Order Detail Page (shared):**
- Detects if current user is admin (via AuthController)
- Shows admin controls only for admins
- Shoppers see read-only view (existing behavior)

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test` — expected: all tests pass

**Manual checks:**
- Admin login → Admin home → Orders → tap order → see status dropdown
- Pending order → select "Shipped" → status updates → updatedAt changes
- Shipped order → select "Delivered" → status updates
- Pending order → select "Cancelled" → status updates
- Delivered order → no dropdown options
- Cancelled order → no dropdown options
- Customer login → order history → see updated status