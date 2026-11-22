---
title: 'Story 2.1: Product Grid'
type: 'feature'
created: '2026-11-22'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context:
  - '_bmad-output/implementation-artifacts/epic-2-context.md'
  - '_bmad-output/implementation-artifacts/sprint-status.yaml'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The catalog route currently shows a placeholder page with an empty state. Shoppers cannot browse products, which is the core entry point to the store.

**Approach:** Replace the placeholder with a real product grid backed by a cached Firestore repository. The grid displays products in a two-column layout with images, names, brands, prices, and stock indicators. All three data states (loading, empty, error) are handled with shared widgets. Products are fetched once and cached; search and sort (future stories) will operate on the cached list.

## Boundaries & Constraints

**Always:**
- Use Material 3 with single seed color (deep blue #1E3A8A), elevation ≤ 1, no gradients, no color literals outside theme tokens
- Two-column grid with 16dp card radius, 12dp control radius, 4dp base spacing unit
- Skeleton cards for loading state (not a spinner over blank space)
- Empty state: "store has no products yet" + retry action
- Error state: human-readable message + retry action; app stays usable
- Image fallback: tile with product's initial letter (never broken-image icon)
- Products read once into repository cache; scrolling/search/sort operate on cached list
- Public read access to products collection (security rule: allow read: if true)
- Follow existing patterns: provider + ChangeNotifier, go_router, shared widgets from core/

**Never:**
- Re-query Firestore on scroll, keystroke, or navigation back from detail
- Use google_fonts package (system font only)
- Add color literals in widget code
- Exceed elevation 1 anywhere
- Show spinners for content loading (use skeletons)
- Skip empty/error states

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH | Repository returns product list | Two-column grid with product cards showing image, name, brand, price (TND), stock indicator | N/A |
| LOADING | Repository fetching initial data | Skeleton cards matching grid layout (same count as expected products or 6 placeholders) | N/A |
| EMPTY_CATALOG | Repository returns empty list | EmptyState with "store has no products yet", retry button | Retry re-fetches from Firestore |
| NETWORK_ERROR | Repository throws on fetch | ErrorState with friendly message, retry button | Retry re-fetches from Firestore |
| BROKEN_IMAGE | Product imageUrl fails to load | Fallback tile showing product name's first letter, themed background | No error UI; graceful fallback |
| MISSING_IMAGE | Product has no imageUrl | Fallback tile showing product name's first letter | No error UI; graceful fallback |
| SIGNED_IN_USER | User authenticated, visits catalog | Grid shows; app bar shows logout + admin button (if admin) | N/A |
| GUEST_USER | User not authenticated, visits catalog | Grid shows; app bar shows login button | N/A |

</frozen-after-approval>

## Open Questions

- STOCK_DISPLAY — options: TEXT_BADGE (e.g., "In Stock", "Low Stock", "Out of Stock" with color coding) / NUMERIC (show exact count like "12 left") / ICON_ONLY (green/amber/red dot). Consequence: Text badge is most informative but takes space; numeric is precise but less scannable; icon-only is minimal but ambiguous without legend.
  - **Decision: TEXT_BADGE** — Most informative for shoppers; color coding (green/amber/red) adds quick visual scan.
- SKELETON_COUNT — options: FIXED_SIX (always show 6 skeleton cards) / DYNAMIC_BASED_ON_VIEWPORT (calculate based on screen height). Consequence: Fixed is simpler and consistent; dynamic feels more natural but adds complexity.
  - **Decision: FIXED_SIX** — Simpler, consistent, matches typical grid layouts.
- PULL_TO_REFRESH — options: YES (add RefreshIndicator on grid) / NO (rely on retry buttons in empty/error states only). Consequence: Pull-to-refresh is standard UX but adds implementation complexity; retry buttons already cover the error/empty cases.
  - **Decision: NO** — Retry buttons in empty/error states suffice; keeps implementation simpler for v1.

## Code Map

- `lib/app.dart` -- Root app providers; add ProductRepository to provider tree
- `lib/routing/app_router.dart` -- Replace CatalogPlaceholderPage with ProductCatalogPage at /catalog route
- `lib/data/models/product.dart` -- NEW: Product model matching Firestore schema (name, brand, category, price, imageUrl, stock, specs, createdAt)
- `lib/data/repositories/product_repository.dart` -- NEW: ProductRepository with cached list, single fetch, ChangeNotifier
- `lib/features/catalog/product_catalog_page.dart` -- NEW: Main catalog page replacing placeholder; consumes ProductRepository, renders grid with three-state handling
- `lib/features/catalog/widgets/product_card.dart` -- NEW: Individual product card with image fallback, name, brand, PriceTag, stock indicator
- `lib/features/catalog/widgets/skeleton_product_card.dart` -- NEW: Skeleton matching product card layout for loading state
- `lib/features/catalog/widgets/stock_indicator.dart` -- NEW: Stock indicator widget (badge/icon based on stock level)
- `lib/core/widgets/empty_state.dart` -- REUSE: Empty state for empty catalog
- `lib/core/widgets/error_state.dart` -- REUSE: Error state for fetch failures
- `lib/core/widgets/price_tag.dart` -- REUSE: CompactPriceTag for product card price
- `lib/core/theme/app_tokens.dart` -- REUSE: Spacing, radii, elevation tokens
- `lib/core/theme/app_theme.dart` -- REUSE: Card theme, color scheme
- `test/features/catalog/product_catalog_page_test.dart` -- NEW: Widget tests for three states + interactions
- `test/data/repositories/product_repository_test.dart` -- NEW: Repository tests (cache, error, empty)

## Tasks & Acceptance

**Execution:**
- [x] `lib/data/models/product.dart` -- Create Product model with fromFirestore/toFirestore, copyWith, equality
- [x] `lib/data/repositories/product_repository.dart` -- Create ProductRepository with cached list, fetchProducts(), stream getter, ChangeNotifier
- [x] `lib/features/catalog/widgets/stock_indicator.dart` -- Create stock indicator widget (badge/icon based on resolution of STOCK_DISPLAY)
- [x] `lib/features/catalog/widgets/skeleton_product_card.dart` -- Create skeleton card matching product card dimensions
- [x] `lib/features/catalog/widgets/product_card.dart` -- Create product card with image fallback, name, brand, price, stock indicator
- [x] `lib/features/catalog/product_catalog_page.dart` -- Create catalog page with three-state handling (loading/empty/error/grid), app bar with auth actions
- [x] `lib/routing/app_router.dart` -- Replace CatalogPlaceholderPage import and builder with ProductCatalogPage
- [x] `lib/app.dart` -- Add ProductRepository provider to MultiProvider tree
- [x] `test/features/catalog/product_catalog_page_test.dart` -- Widget tests for loading, empty, error, happy path, image fallback, auth states
- [x] `test/data/repositories/product_repository_test.dart` -- Repository tests for cache behavior, error handling, empty list

**Acceptance Criteria:**
- Given app launches unauthenticated, when navigated to /catalog, then product grid loads from Firestore and displays two-column grid with product cards
- Given products exist in Firestore, when catalog page builds, then each card shows image (or initial fallback), name, brand, formatted TND price, stock indicator
- Given network error on fetch, when catalog page builds, then ErrorState shows with retry button; tapping retry re-fetches
- Given empty products collection, when catalog page builds, then EmptyState shows "store has no products yet" with retry
- Given initial fetch in progress, when catalog page builds, then skeleton cards show (not spinner)
- Given signed-in user, when on catalog page, then app bar shows logout button (and admin button if admin)
- Given guest user, when on catalog page, then app bar shows login button
- Given ProductRepository.fetchProducts() called twice, when second call executes, then Firestore is not re-queried (cached list returned)
- Given imageUrl is invalid or missing, when product card renders, then fallback tile with product initial shows

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

**Product Card Layout:**
- Card: 16dp radius, elevation 1, surfaceContainerLow background
- Image: 16:10 aspect ratio, clipped to card top corners
- Fallback: colored tile (primaryContainer) with white initial letter (headlineMedium)
- Content padding: 12dp (spaceMd)
- Name: titleMedium, max 2 lines, ellipsis
- Brand: bodySmall, onSurfaceVariant
- Price row: CompactPriceTag (primary, w600) + StockIndicator (trailing)

**Skeleton Card:**
- Same dimensions as product card
- Shimmer animation on placeholder blocks (surfaceContainerHighest → surfaceContainerLow)
- Blocks: image area (16:10), name (2 lines), brand (1 line), price+stock row

**Repository Caching:**
- Private `List<Product>? _cachedProducts`
- `fetchProducts()` returns cached list if available, else fetches from Firestore, caches, notifies
- `productsStream` emits cached list on subscription, then updates on notify
- Error/exception during fetch: cache remains null, error propagated, retry calls fetch again

## Verification

**Commands:**
- `flutter analyze` -- expected: no errors
- `flutter test` -- expected: all tests pass
- `flutter test test/features/catalog/product_catalog_page_test.dart` -- expected: catalog page tests pass
- `flutter test test/data/repositories/product_repository_test.dart` -- expected: repository tests pass

**Manual checks (if no CLI):**
- Launch app, verify catalog loads products in two-column grid
- Verify skeleton shows during initial load
- Verify empty state shows when collection empty (test by temporarily clearing products)
- Verify error state shows on network failure (test by disconnecting network)
- Verify image fallback works for broken/missing images
- Verify stock indicator displays correctly per STOCK_DISPLAY decision
- Verify app bar shows correct auth actions for signed-in/guest/admin users
- Verify pull-to-refresh works if PULL_TO_REFRESH=YES
- Verify navigation back from future product detail preserves scroll position (cache)