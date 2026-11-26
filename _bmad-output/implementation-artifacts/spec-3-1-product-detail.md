---
title: 'Story 3.1: Product Detail'
type: 'feature'
created: '2026-11-25'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'b53eebc5c1f2a8e4b9d7c6a5f4e3d2c1b0a9f8e7'
context:
  - '_bmad-output/implementation-artifacts/epic-3-context.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The catalog (story 2.1) shows products in a grid but there's no way to see detailed specifications. Shoppers cannot judge the machine without a full spec sheet.

**Approach:** Add a product detail page that shows image, name, brand, price, stock, and a five-row spec sheet (CPU, RAM, storage, GPU, battery). Primary CTA adds to cart; secondary CTA starts a comparison. Back navigation returns to catalog with search and sort intact.

## Boundaries & Constraints

**Always:**
- Show image, name, brand, price, stock, and five-row spec sheet (CPU, RAM, storage, GPU, battery)
- Missing specs render as `—` — never an empty row or "null"
- Primary CTA: add to cart; Secondary CTA: start comparison
- Back navigation preserves catalog search query and sort mode
- Public route (no auth guard) — visitors can browse product detail
- Reuse `ProductRepository` cached list — zero Firestore reads for detail
- Image fallback with product initial (never broken-image icon)
- Empty, loading, and error states from first draft
- Reuse `AppTokens`, `PriceTag`, `formatPriceTND`, `EmptyState`, `ErrorState`, `LoadingView`
- Route parameter: `/product/:productId`

**Never:**
- Query Firestore directly for product detail
- Add new Firestore collections or fields
- Store detail state in `ProductRepository` or `shared_preferences`
- Require auth for detail page (public per D9)
- Add dynamic spec attributes (fixed five rows per D4)
- Mutate the cached product list

**Decisions:** The detail page is a `GoRoute` at `/product/:productId` that looks up the product by ID from the cached repository stream. The product is found in the cached list (same approach as story 2.3 sort — in-memory only). If the product is not in the cache (e.g., deep link without prior catalog visit), the page shows a loading skeleton while fetching, then error if still not found.

- **Add to cart**: Shows a confirmation toast/snackbar and stays on the detail page. Actual cart wiring is deferred to Epic 4.
- **Compare**: Navigates to the compare screen (Story 3.2) with this product pre-selected as the first item.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH | Product in cache, tap card | Detail page shows all fields, spec sheet with `—` for missing | N/A |
| DEEP_LINK_CACHED | Direct URL `/product/id`, product in cache | Detail page shows immediately | N/A |
| DEEP_LINK_NOT_CACHED | Direct URL `/product/id`, product not in cache | Loading skeleton → fetch → detail or error | If fetch fails: error state with retry |
| MISSING_SPECS | Product has null cpu/ram/etc. | Spec row shows `—` | N/A |
| OUT_OF_STOCK | Product stock == 0 | Stock shows "Out of Stock"; add-to-cart disabled | N/A |
| IMAGE_LOAD_FAIL | Image URL returns 404 | Fallback tile with product initial | N/A |
| BACK_NAVIGATION | From detail, pop back | Catalog preserves search query and sort mode | N/A |
| ADD_TO_CART_TAP | Tap add-to-cart on detail | Shows confirmation toast, stays on detail; Epic 4 wires cart logic | N/A |
| COMPARE_TAP | Tap compare on detail | Navigates to compare screen (Story 3.2) with this product as first selection | N/A |

</frozen-after-approval>

## Code Map

- `lib/features/catalog/product_catalog_page.dart` -- `_CatalogGridViewState` (`:47-261`) owns the stream, three states, search query, sort, and grid; `ProductCard.onTap` needs navigation to `/product/:productId`
- `lib/features/catalog/widgets/product_card.dart` -- `ProductCard` (`:13-95`); add `onTap` callback wiring (already has `onTap` parameter, just needs to be used)
- `lib/data/models/product.dart` -- `Product` and `ProductSpecs` (`:17-210`); already has all spec fields — reuse as-is
- `lib/data/repositories/product_repository.dart` -- `ProductRepository` (`:33-115`); caches products, exposes `productsStream`; detail page reads from this stream
- `lib/routing/app_router.dart` -- `AppRoutes` and `createAppRouter` (`:16-171`); add `/product/:productId` as public route, no auth guard
- `lib/core/widgets/price_tag.dart` -- `PriceTag` / `CompactPriceTag`; reuse for price display
- `lib/core/utils/formatters.dart` -- `formatPriceTND`; reuse for price formatting
- `lib/core/widgets/empty_state.dart` -- `EmptyState`; reuse for not-found state
- `lib/core/widgets/error_state.dart` -- `ErrorState`; reuse for fetch error state
- `lib/core/widgets/loading_view.dart` -- `LoadingView`; reuse for loading skeleton
- `lib/core/theme/app_tokens.dart` -- `AppTokens`; reuse spacing, radius, elevation
- `lib/features/auth/auth_controller.dart` -- `AuthController`; for app bar actions (login/logout/admin)
- `test/features/catalog/product_catalog_page_test.dart` -- reuse `buildTestApp` (`:297-336`), `_FakeProductRepository` (`:101-164`), `createTestProducts` (`:339-353`), `createSearchTestProducts` (`:356-403`)

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/product/product_detail_page.dart` -- NEW: detail page widget; reads product from `ProductRepository.productsStream` by ID; shows image/fallback, name, brand, price, stock, five-row spec sheet; primary CTA "Add to cart" (shows toast, stays), secondary "Compare" (navigates to compare with product pre-selected); three states (loading, error, empty/not-found); public route, no auth guard
- [ ] `lib/routing/app_router.dart` -- Add `AppRoutes.productDetail = '/product/:productId'`; add `isPublicRoute` check for it; add `GoRoute` with builder that extracts `productId` from params and passes to `ProductDetailPage`; add `AppRoutes.compare = '/compare'` as placeholder for Story 3.2
- [ ] `lib/features/catalog/product_catalog_page.dart` -- Wire `ProductCard.onTap` to `context.push('/product/${product.id}')` (or `context.go` if we want back stack behavior)
- [ ] `test/features/product/product_detail_page_test.dart` -- NEW: widget tests for happy path, missing specs, out of stock, image fallback, deep link cached/not cached, back navigation preserves catalog state, three states, add-to-cart toast, compare navigation
- [ ] `test/features/catalog/product_catalog_page_test.dart` -- Add test: tapping product card navigates to detail page; back navigation preserves search and sort

**Acceptance Criteria:**
- Given a product with all five specs, tapping its card shows detail page with image, name, brand, price, stock, and five-row spec sheet populated
- Given a product with missing specs (null cpu, ram, etc.), the spec rows show `—` not empty or "null"
- Given a product with stock == 0, the stock indicator shows "Out of Stock" and add-to-cart is disabled
- Given an image URL that fails to load, the fallback tile shows the product's initial
- Given a deep link to `/product/:id` where the product is in the cache, the detail page renders immediately
- Given a deep link where the product is not in the cache, a loading state shows, then the detail page or an error state with retry
- Given detail page, pressing back returns to catalog with the previous search query and sort mode intact
- Given the detail page, tapping "Add to cart" shows a confirmation toast and stays on the page
- Given the detail page, tapping "Compare" navigates to the compare screen with this product as the first selection
- `flutter analyze` reports no issues in changed `lib/` files
- `flutter test` — all tests pass

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

- **Spec sheet layout**: Five rows in a `Column` with `ListTile`-like appearance — label on left (CPU, RAM, Storage, GPU, Battery), value on right. Missing value shows `—` in `onSurfaceVariant` color.
- **Image**: `AspectRatio(16/10)` with `Image.network` + `errorBuilder` for fallback initial, same as `ProductCard`.
- **CTAs**: Two buttons in a `Row` at bottom — primary `AppButton.filled` ("Add to cart"), secondary `AppButton.outlined` ("Compare"). Full width on mobile, side-by-side with gap on wider screens.
- **App bar**: Standard catalog app bar with title "Computer Shop", actions (admin, sort hidden, login/logout) — detail page doesn't need search/sort.
- **Loading state**: Full-screen `LoadingView` or skeleton matching detail layout (image placeholder + shimmer rows).
- **Error state**: `ErrorState` with message and retry button that re-triggers fetch.
- **Not-found state**: `EmptyState` with "Product not found" and "Back to catalog" action.
- **Route parameter**: `GoRouter` provides `state.pathParameters['productId']` — parse and use to find product in cached stream.

## Verification

**Commands:**
- `flutter analyze` -- expected: no errors or warnings from changed files
- `flutter test` -- expected: all pass
- `flutter test test/features/product` -- expected: new detail tests pass

**Manual checks (if no CLI):**
- Tap a product card in catalog → detail page opens with correct data
- Deep link to `/product/:id` works from cold start
- Back button preserves catalog search/sort
- Missing specs show `—`
- Out of stock disables add-to-cart
- Image fallback works