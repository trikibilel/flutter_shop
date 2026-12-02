---
title: 'Story 4.2: Cart screen'
type: 'feature'
created: '2026-11-30'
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

**Problem:** Shoppers can add products to the cart (story 4.1) but cannot view or adjust their cart. There is no `/cart` route, no cart screen, and the app bar cart badge navigates to a placeholder checkout page. Shoppers need a dedicated screen to review items, change quantities, remove lines, and see the order total before proceeding to checkout.

**Approach:** Create a `CartPage` at route `/cart` (public, accessible to guests) that displays the cart contents using `CartController`. Each line shows product name, unit price, quantity controls (±), and line total. Decrement to zero removes the line without confirmation. A remove action is available per line. The order total updates live. Empty cart shows an empty state with a "Browse products" action. The checkout button is disabled when the cart is empty and navigates to `/checkout` (story 4.4).

## Boundaries & Constraints

**Always:**
- Cart screen is a public route (no auth required) — guests can review their cart before deciding to log in for checkout.
- Each line displays: product image (thumbnail), name, brand, unit price (from cart snapshot), quantity controls (increment/decrement buttons), line total.
- Decrement to zero removes the line immediately (no confirmation prompt).
- Remove action (icon button) removes the line immediately.
- Order total (sum of line totals) updates live as quantities change.
- Empty cart shows empty state with "Browse products" button navigating to catalog.
- Checkout button disabled when cart is empty; enabled when cart has items.
- Cart badge in app bar remains visible on cart screen and navigates to cart (not checkout).
- Uses existing `CartController` methods (`items`, `totalQty`, `totalPrice`, `increment`, `decrement`, `remove`, `clear`).
- Loading, empty, and error states implemented from first draft.

**Never:**
- No Firestore reads or writes on the cart screen (cart is local-only per architecture D1).
- No stock reservation — the stock cap from the cart snapshot is a UI courtesy only.
- No price re-fetching — unit prices come from the cart snapshot (architecture D5).
- No navigation to checkout from cart badge — badge always goes to cart screen.
- No guest-to-login redirect on cart screen (that happens at checkout, story 4.4).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_CART_WITH_ITEMS | Cart has 2+ items, user opens `/cart` | List shows all lines with correct name, brand, unit price, qty controls, line total. Order total matches sum. | N/A |
| INCREMENT_QUANTITY | User taps + on a line with qty < stock | Quantity increments by 1, line total and order total update, badge updates. | N/A |
| INCREMENT_AT_STOCK_CAP | User taps + on a line with qty == stock | No-op (button disabled), quantities unchanged. | N/A |
| DECREMENT_QUANTITY | User taps - on a line with qty > 1 | Quantity decrements by 1, line total and order total update, badge updates. | N/A |
| DECREMENT_TO_ZERO | User taps - on a line with qty == 1 | Line removed immediately, order total updates, badge updates. No confirmation. | N/A |
| REMOVE_LINE | User taps remove icon on a line | Line removed immediately, order total updates, badge updates. No confirmation. | N/A |
| EMPTY_CART | Cart is empty, user opens `/cart` | Empty state with "Browse products" button (goes to catalog). Checkout button disabled. | N/A |
| CART_PERSISTS_RESTART | Cart has items, kill app, reopen, open `/cart` | Items restored from `shared_preferences`, totals correct. | Corrupt JSON → empty cart silently. |
| CART_CLEARED_ON_LOGOUT | Cart has items, user logs out, opens `/cart` | Cart empty, empty state shown. | N/A |

</frozen-after-approval>

## Open Questions

- CART_ROUTE_PATH — options: `/cart` (simple, matches story) / `/checkout` (but checkout is story 4.4). **Decision: `/cart`** — keeps stories separate; checkout is a different screen with auth gate.

## Code Map

- `lib/features/cart/cart_page.dart` -- NEW: CartPage widget at `/cart` route. Consumes CartController via Consumer, renders list of CartItem lines with quantity controls, order total, empty state, checkout button.
- `lib/routing/app_router.dart` -- Add `/cart` route (public). Update AppRoutes with `cart = '/cart'`. Add isPublicRoute check for cart. Update _CartBadge onPressed to navigate to `/cart` instead of `/checkout`.
- `lib/features/cart/cart_controller.dart` -- EXISTING: Already has all needed methods (items, totalQty, totalPrice, increment, decrement, remove, clear). No changes needed unless new edge cases found.
- `lib/features/cart/cart_item.dart` -- EXISTING: CartItem model with lineTotal, copyWith, toJson/fromJson. No changes needed.
- `lib/app.dart` -- EXISTING: CartController already registered as ChangeNotifierProvider at app level.
- `test/features/cart/cart_page_test.dart` -- NEW: Widget tests for cart page (empty state, line rendering, quantity controls, totals, empty cart after logout).
- `test/features/cart/cart_controller_test.dart` -- EXISTING: Unit tests for CartController (covers add, remove, increment, decrement, persistence). May add tests for setQuantity edge cases if not covered.

## Tasks & Acceptance

**Execution:**
- [x] `lib/features/cart/cart_page.dart` -- Create CartPage with Consumer<CartController>, ListView of cart lines, quantity controls, order total, empty state, checkout button -- RATIONALE: Main UI for story 4.2
- [x] `lib/routing/app_router.dart` -- Add AppRoutes.cart constant, add GoRoute for /cart with CartPage builder, update isPublicRoute to include cart, update _CartBadge onPressed to push /cart -- RATIONALE: Wire cart screen into navigation
- [x] `test/features/cart/cart_page_test.dart` -- Widget tests: empty cart shows empty state, cart with items renders lines correctly, increment/decrement updates totals, decrement to zero removes line, remove button removes line, checkout button enabled/disabled correctly -- RATIONALE: Verify cart screen behavior
- [x] `lib/features/catalog/product_catalog_page.dart` -- Verify _CartBadge navigates to /cart (already done in story 4.1, just confirm) -- RATIONALE: Consistency
- [x] `lib/features/product/product_detail_page.dart` -- Verify _CartBadge navigates to /cart -- RATIONALE: Consistency
- [x] `lib/features/compare/compare_page.dart` -- Verify _CartBadge navigates to /cart -- RATIONALE: Consistency

**Acceptance Criteria:**
- Given a cart with 2 items, when I open the cart screen, then I see both lines with correct name, brand, unit price, quantity controls, and line totals, and the order total equals the sum of line totals.
- Given a cart line with quantity 1, when I tap the decrement button, then the line is removed immediately without confirmation and the order total updates.
- Given a cart line with quantity 3 (stock 5), when I tap the increment button, then the quantity becomes 4 and the line total and order total update.
- Given a cart line at stock cap, when I tap the increment button, then nothing happens (button disabled).
- Given an empty cart, when I open the cart screen, then I see an empty state with a "Browse products" button that navigates to the catalog, and the checkout button is disabled.
- Given a cart with items, when I tap the checkout button, then I navigate to `/checkout` (placeholder for story 4.4).
- Given the app bar cart badge on any page, when I tap it, then I navigate to `/cart` (not checkout).
- `flutter analyze` reports no issues in touched files.
- Widget tests pass.

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

**Cart line layout:** Each line should show a small product image thumbnail (48×48), name and brand, unit price, quantity controls (− qty +) with the decrement button removing the line at qty=1, line total, and a remove icon button (trash outline) for explicit removal. Use `AppTokens` for spacing/radius consistency.

**Quantity controls:** Row of [IconButton(-)] [Text(qty)] [IconButton(+)] with the decrement button always enabled (since removing at 1 is valid), increment disabled at stock cap. Visual feedback on press.

**Order total:** Prominent display at bottom (above checkout button), using `PriceTag` widget for formatting. Updates live via `Consumer<CartController>` listening to `totalPrice`.

**Empty state:** Reuse `EmptyState` widget with title "Your cart is empty", message "Add products from the catalog to get started", icon `Icons.shopping_cart_outlined`, actionLabel "Browse products", onAction navigates to catalog.

**Checkout button:** `AppButton` with label "Proceed to checkout", full width, disabled when `cart.isEmpty`, onPressed navigates to `/checkout`.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in touched files
- `flutter test test/features/cart/cart_page_test.dart` -- expected: all tests pass
- `flutter test test/features/cart/cart_controller_test.dart` -- expected: all tests pass

**Manual checks (if no CLI):**
- Add 2 products from catalog → open cart badge → see both lines with correct data
- Tap + on a line → qty increments, totals update, badge updates
- Tap - on a line with qty=1 → line removed, totals update
- Tap remove icon → line removed immediately
- Open cart with empty cart → see empty state, "Browse products" works, checkout disabled
- Kill app, reopen → cart items restored, totals correct
- Log out → cart cleared, empty state shown