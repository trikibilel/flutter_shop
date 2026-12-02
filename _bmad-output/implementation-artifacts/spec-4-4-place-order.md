---
title: 'Story 4.4: Place an order'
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

**Problem:** Shoppers can review their cart (story 4.2) and it persists (story 4.3), but there's no way to place an order. The `/checkout` route exists but shows a placeholder.

**Approach:** Create a real checkout flow at `/checkout` (guarded route, requires auth). The checkout page shows order summary from cart, a "Place order" button. On success: writes order to Firestore, clears cart, shows confirmation, fires local notification (story 4.6). On failure: readable error, cart preserved, retry offered.

## Boundaries & Constraints

**Always:**
- `/checkout` is a guarded route (requires authentication) — guest hitting it is sent to login with `returnTo=/checkout`
- Order document written to `orders` collection with: `userId`, `userEmail`, `items[]` (productId, name, price, qty), `total`, `status: 'pending'`, `createdAt`, `updatedAt`
- Prices snapshotted from cart (architecture D5) — NOT re-read from Firestore at write time
- Cart cleared on successful order
- Success → confirmation screen with order details
- Failure → readable error, cart preserved, retry button

**Never:**
- No stock reservation (architecture: stock cap is UI courtesy only)
- No payment integration (out of scope)
- No FCM — local notifications only (story 4.6)
- No half-written order on failure (transaction or write-order-then-clear-cart pattern)

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_PLACE_ORDER | Authenticated user, cart has 2 items, taps "Place order" | Order written to Firestore, cart cleared, confirmation screen shown | N/A |
| GUEST_CHECKOUT | Guest (not signed in) navigates to `/checkout` | Redirected to `/login?returnTo=/checkout` | N/A |
| EMPTY_CART_CHECKOUT | Authenticated user, empty cart, navigates to `/checkout` | Shows empty state or redirect to cart | Cart is empty - nothing to order |
| ORDER_WRITE_FAILURE | Authenticated user, cart has items, Firestore write fails | Readable error shown, cart preserved, retry offered | Network error, permission denied, etc. |
| ORDER_WRITE_PARTIAL | Order written but cart clear fails | Cart preserved (no half-written state) | Log error, show partial success message |

</frozen-after-approval>

## Open Questions

- CONFIRMATION_SCREEN — options: inline in checkout page / separate route `/order-confirmation/{orderId}`. **Decision: inline** — simpler, no new route needed; shows order ID and summary then auto-navigates to catalog after delay.
- LOCAL_NOTIFICATION — story 4.6 covers notification; this story just fires the event. **Decision: call a notification service callback** — decouple from implementation.

## Code Map

- `lib/data/models/order.dart` — NEW: Order and OrderItem models with toFirestore/fromFirestore
- `lib/data/repositories/order_repository.dart` — NEW: OrderRepositoryInterface + OrderRepository for writing orders
- `lib/features/checkout/checkout_page.dart` — NEW: CheckoutPage at `/checkout` route, shows order summary, place order button, loading/error/success states
- `lib/routing/app_router.dart` — MODIFY: Replace _GuardedPlaceholderPage for checkout with CheckoutPage builder
- `lib/app.dart` — MODIFY: Add OrderRepository provider
- `lib/features/cart/cart_controller.dart` — EXISTING: Use `clear()` after successful order
- `lib/core/services/notification_service.dart` — NEW (stub): For firing local notification (story 4.6 will implement)
- `test/data/models/order_test.dart` — NEW: Unit tests for Order/OrderItem models
- `test/data/repositories/order_repository_test.dart` — NEW: Unit tests for OrderRepository
- `test/features/checkout/checkout_page_test.dart` — NEW: Widget tests for CheckoutPage

## Tasks & Acceptance

**Execution:**
- [ ] `lib/data/models/order.dart` — Create Order and OrderItem models — RATIONALE: Data layer for order document
- [ ] `lib/data/repositories/order_repository.dart` — Create OrderRepository with writeOrder method — RATIONALE: Firestore write logic
- [ ] `lib/features/checkout/checkout_page.dart` — Create CheckoutPage with order summary, place order flow, states — RATIONALE: UI for placing order
- [ ] `lib/routing/app_router.dart` — Replace checkout placeholder with CheckoutPage — RATIONALE: Wire real checkout page
- [ ] `lib/app.dart` — Add OrderRepository provider — RATIONALE: Dependency injection
- [ ] `lib/core/services/notification_service.dart` — Stub notification service — RATIONALE: Decouple notification firing (story 4.6 implements)
- [ ] Tests for all new files — RATIONALE: Verify behavior

**Acceptance Criteria:**
- Given an authenticated user with items in cart, when I open `/checkout`, I see an order summary with item lines and total.
- When I tap "Place order", the order is written to Firestore with correct snapshot data (userId, userEmail, items[], total, status: 'pending', timestamps).
- After success, the cart is cleared and I see a confirmation screen with order ID.
- After success, a local notification is fired (stub called).
- Given a guest user, when I navigate to `/checkout`, I am redirected to login with `returnTo=/checkout`.
- Given an order write failure, I see a readable error, my cart is preserved, and I can retry.
- `flutter analyze` reports no issues in touched files.
- All tests pass.

## Implementation Notes

Order write should be atomic-ish: write order document, then clear cart. If clear fails, order still exists (acceptable). If write fails, cart untouched.

## Spec Change Log

## Review Triage Log

## Design Notes

**Checkout page layout:**
- AppBar: "Checkout" with back button
- Body: ListView with order lines (from cart), order total prominently displayed
- Bottom: "Place order" button (primary, full width), disabled when loading
- Loading state: button shows spinner, disabled
- Error state: inline error message above button, retry enabled
- Success state: confirmation card with order ID, "Continue shopping" button

**Order document structure (from architecture):**
```
orders/{orderId}
  userId, userEmail,
  items: [{ productId, name, price, qty }],
  total (num), status ('pending'),
  createdAt, updatedAt (Timestamp)
```

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test test/data/models/order_test.dart` — expected: all tests pass
- `flutter test test/data/repositories/order_repository_test.dart` — expected: all tests pass
- `flutter test test/features/checkout/checkout_page_test.dart` — expected: all tests pass

**Manual checks:**
- Authenticated user with cart items → /checkout → see summary → place order → confirmation → cart empty
- Guest → /checkout → redirect to login → login → back to checkout
- Network failure during order write → error shown → cart preserved → retry works