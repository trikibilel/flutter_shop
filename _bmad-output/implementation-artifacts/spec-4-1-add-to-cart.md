---
title: 'Story 4.1: Add to cart'
type: 'feature'
created: '2026-11-30'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'c41cfa32bf0c65a017b663888de38120a4681e79'
---

<!-- Target: 900–1300 tokens. Above 1600 = high risk of context rot.
     Never over-specify "how" — use boundaries + examples instead.
     Cohesive cross-layer stories (DB+BE+UI) stay in ONE file.
     IMPORTANT: Remove all HTML comments when filling this template. -->

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Shoppers cannot add products to a cart. The "Add to cart" button on the product detail page shows a snackbar but performs no actual cart operation. There is no cart controller, no local persistence, and no cart badge in the app bar. The catalog product cards also lack an add-to-cart affordance.

**Approach:** Create a `CartController` using `ChangeNotifier` with `shared_preferences` JSON persistence (per architecture D1). Wire "Add to cart" on the product detail page and product cards (catalog). Show a cart badge in the app bar with the total item count. The cart works for guests (local-only, no auth required) and persists across app restarts.

## Boundaries & Constraints

**Always:**
- Cart is entirely local (`shared_preferences` JSON); no Firestore sync for cart items.
- Adding an existing product increments quantity rather than duplicating the line.
- Quantity is capped at the product's stock (UI courtesy only — stock is display-only, not reserved).
- Cart persists across app restarts; corrupt or stale stored JSON is discarded silently.
- Cart is cleared on logout (prevents cross-user basket inheritance on shared devices).
- Cart badge in app bar shows total quantity across all lines and updates immediately.
- Confirmation feedback (SnackBar) appears on successful add; cart badge count updates.
- Out-of-stock products show disabled "Add to cart" button with appropriate semantics.

**Never:**
- No Firestore writes or reads for cart operations.
- No server-side cart or cross-device sync.
- No stock reservation — the stock cap is a UI courtesy only.
- No separate "cart" route in this story (that's story 4.2).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_ADD_FROM_DETAIL | User on product detail, product in stock, taps "Add to cart" | CartController adds line (qty=1), badge increments, SnackBar shows "Product added to cart" | N/A |
| HAPPY_PATH_ADD_FROM_CATALOG | User on catalog, taps cart_plus icon button on product card, product in stock | CartController adds line (qty=1), badge increments, SnackBar shows "Product added to cart" | N/A |
| ADD_EXISTING_PRODUCT | Product already in cart with qty < stock, user adds again | Quantity increments by 1, badge updates, SnackBar shows "Product added to cart" | N/A |
| ADD_AT_STOCK_CAP | Product in cart with qty == stock, user tries to add | Button disabled / no-op, no SnackBar, badge unchanged | N/A |
| ADD_OUT_OF_STOCK | Product stock == 0, user taps "Add to cart" | Button disabled, semantic label "Out of stock, cannot add to cart", no SnackBar | N/A |
| CART_PERSISTS_RESTART | Cart has items, user kills and relaunches app | CartController loads from `shared_preferences`, badge shows correct total | Corrupt JSON → discarded silently, empty cart |
| CART_CLEARED_ON_LOGOUT | Cart has items, user logs out | CartController clears in-memory and persisted state, badge resets to 0 | N/A |

</frozen-after-approval>

## Open Questions

- CATALOG_AFFORDANCE — **Decision: NEW_ICON_BUTTON** — add a small cart_plus icon button in the card's top-right corner. Simple, discoverable, no conflict with long-press for compare.
- BADGE_LOCATION — **Decision: APP_BAR_ACTION** — cart icon with count badge in app bar actions, between sort button and login/admin icons. Visible on catalog, product detail, and compare pages.

## Code Map

- `lib/features/cart/cart_controller.dart` -- NEW: CartController (ChangeNotifier + shared_preferences persistence), manages CartItem list, total quantity, add/remove/clear, load/save
- `lib/features/cart/cart_item.dart` -- NEW: CartItem model (product snapshot: id, name, brand, price, imageUrl, stock, qty, lineTotal)
- `lib/app.dart` -- Register CartController as ChangeNotifierProvider at app level (survives route pushes/pops)
- `lib/features/catalog/widgets/product_card.dart` -- Add optional onAddToCart callback; add cart_plus icon button in top-right corner to call CartController.add()
- `lib/features/product/product_detail_page.dart` -- Wire _onAddToCart to CartController.add(); disable button when out of stock; update semantic label
- `lib/routing/app_router.dart` -- Add cart badge to app bar actions (Consumer<CartController> showing totalQty); show on catalog, product detail, compare pages
- `lib/features/catalog/product_catalog_page.dart` -- Pass onAddToCart to ProductCard; access CartController via context
- `lib/features/compare/compare_page.dart` -- Show cart badge in app bar (consistent with catalog/product detail)

## Tasks & Acceptance

**Execution:**
- [x] `lib/features/cart/cart_item.dart` -- Create CartItem model with product snapshot fields and lineTotal computed property -- RATIONALE: Immutable cart line with snapshot pricing per architecture D5
- [x] `lib/features/cart/cart_controller.dart` -- Create CartController extending ChangeNotifier with shared_preferences load/save, add/remove/increment/clear, totalQty getter -- RATIONALE: Central cart state per architecture D1, survives restarts
- [x] `lib/app.dart` -- Add ChangeNotifierProvider<CartController> to MultiProvider -- RATIONALE: App-level provider so cart state survives navigation
- [x] `lib/features/catalog/widgets/product_card.dart` -- Add optional onAddToCart callback; add cart_plus icon button in top-right corner -- RATIONALE: Enable add-to-cart from catalog grid
- [x] `lib/features/catalog/product_catalog_page.dart` -- Wire ProductCard.onAddToCart to context.read<CartController>().add() -- RATIONALE: Connect catalog UI to cart controller
- [x] `lib/features/product/product_detail_page.dart` -- Replace _onAddToCart stub with CartController.add(); disable when out of stock -- RATIONALE: Functional add-to-cart on detail page
- [x] `lib/routing/app_router.dart` -- Add Consumer<CartController> cart badge (icon + count) to app bar actions for public routes; position between sort button and login/admin icons -- RATIONALE: Visible cart count on all shopper-facing pages
- [x] `lib/features/compare/compare_page.dart` -- Add cart badge (icon + count) to app bar actions (same pattern as catalog) -- RATIONALE: Consistency across shopper pages
- [x] `test/features/cart/cart_controller_test.dart` -- Unit tests: add, increment, cap at stock, persistence round-trip, clear on logout -- RATIONALE: Verify cart logic in isolation

**Acceptance Criteria:**
- Given a product with stock > 0, when I tap "Add to cart" on the detail page, then the cart badge increments, a confirmation SnackBar appears, and the product is in the cart.
- Given a product already in cart with qty < stock, when I add it again, then the quantity increments by 1 and the badge updates.
- Given a product with stock == 0, when I view the detail page, then the "Add to cart" button is disabled and shows "Out of stock, cannot add to cart" as semantic label.
- Given a cart with items, when I kill and relaunch the app, then the cart badge shows the correct total and the items are restored.
- Given a cart with items, when I log out, then the cart is cleared and the badge resets to 0.
- Given corrupt `shared_preferences` JSON, when the app starts, then the cart starts empty (no crash).
- `flutter analyze` reports no issues in touched files.
- Unit tests pass.

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

**Cart affordance on product card:** The catalog product card currently uses long-press for "Add to compare" (story 3.2). To avoid conflict, the add-to-cart affordance should be a small icon button (cart_plus) in the card's top-right or bottom-right corner, or a context menu on long-press offering both "Add to cart" and "Compare". The icon button approach is simpler and more discoverable.

**Cart badge:** Show total quantity (sum of all line quantities) next to a cart icon in the app bar actions. Use `Consumer<CartController>` to listen to `totalQty` and rebuild only the badge. Place it between the sort button and login/admin icons on catalog/product/compare pages.

**CartItem snapshot:** Each CartItem stores a snapshot of product fields at add time (id, name, brand, price, imageUrl, stock). This ensures order prices are snapshotted (architecture D5) and the cart works offline. The stock snapshot is used for the UI cap.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in touched files
- `flutter test test/features/cart/cart_controller_test.dart` -- expected: all tests pass

**Manual checks (if no CLI):**
- Add product from catalog → badge increments, SnackBar shows
- Add product from detail page → badge increments, SnackBar shows
- Add same product twice → qty = 2, badge = 2
- Add until stock cap → button disables, no further adds
- Out of stock product → button disabled, semantic label correct
- Kill app, relaunch → badge shows correct total, items restored
- Log out → badge resets to 0, cart empty