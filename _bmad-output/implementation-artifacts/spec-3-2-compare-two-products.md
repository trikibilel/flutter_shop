---
title: 'Story 3.2: Compare Two Products'
type: 'feature'
created: '2026-11-26'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'b53eebc5c1f2a8e4b9d7c6a5f4e3d2c1b0a9f8e7'
context:
  - '_bmad-output/implementation-artifacts/epic-3-context.md'
  - '_bmad-output/implementation-artifacts/spec-3-1-product-detail.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Shoppers can view individual product specs (Story 3.1) but cannot place two machines side-by-side to see differences. They must mentally compare specs by switching tabs, which is error-prone and tedious.

**Approach:** Add a compare screen that shows two products in a side-by-side layout with five aligned spec rows (CPU, RAM, Storage, GPU, Battery). Differing values are visually emphasized. Users can start comparison from catalog or detail, replace either product, and clear selections.

## Boundaries & Constraints

**Always:**
- Compare screen at `/compare` (public route, no auth guard)
- Shows two product columns side-by-side with aligned five-row spec sheet
- Missing specs render as `—` — never empty or "null"
- Differing spec values visually emphasized (primary color + bold)
- At most two products; same product cannot be selected twice
- Either product can be replaced (tap column → pick new) or cleared
- Entry points: from catalog (long-press → "Add to compare") and from detail page ("Compare" CTA)
- Back navigation returns to catalog with search and sort intact
- Reuse ProductRepository cached list — zero Firestore reads for compare
- Reuse `AppTokens`, `PriceTag`, `formatPriceTND`, `EmptyState`, `ErrorState`, `LoadingView`
- State managed via `CompareController` (ChangeNotifier) — not in ProductRepository

**Never:**
- Query Firestore directly for compare data
- Add new Firestore collections or fields
- Store compare state in `ProductRepository` or `shared_preferences`
- Require auth for compare screen (public per D9)
- Allow more than two products in comparison
- Allow same product twice

**Decisions:** The compare screen is a `GoRoute` at `/compare` with query parameters `?productId1=...&productId2=...` for deep linking. State is held in `CompareController` (provided above `MaterialApp`). Products are looked up from `ProductRepository.productsStream` by ID. If a product is not in cache, that column shows a loading skeleton until fetched, then error if still not found.

- **Replace flow**: Tap column header replace button (swap_horiz) → modal bottom sheet with filtered catalog grid (excludes other product) → on pick, updates that column
- **Clear flow**: Each column header has clear button (×) → reverts to "Add product to compare" placeholder
- **Empty state**: When 0 or 1 products selected, show placeholder with "Add product to compare" action → navigates to catalog
- **Catalog entry**: Long-press product card shows "Add to compare" action (snackbar confirms, navigates to compare with that product as first selection)
- **Responsive layout**: Row with two Expanded columns on wide screens (≥600px); single Column with horizontal scroll on narrow screens
- **Difference highlight**: Both differing values use `TextStyle(color: colors.primary, fontWeight: FontWeight.w600)`; no highlight if one/both missing (`—`)

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_2 | Two products in compare, both in cache | Side-by-side columns with aligned specs, differences highlighted | N/A |
| HAPPY_PATH_1 | One product in compare, in cache | Left column shows product, right shows "Add product to compare" placeholder | N/A |
| EMPTY_COMPARE | Zero products in compare | Both columns show "Add product to compare" placeholder | N/A |
| DEEP_LINK_BOTH_CACHED | `/compare?productId1=a&productId2=b`, both in cache | Compare screen shows both immediately | N/A |
| DEEP_LINK_ONE_MISSING | `/compare?productId1=a&productId2=b`, b not in cache | Left shows a, right shows loading → product or error | If fetch fails: error in that column with retry |
| SAME_PRODUCT_TWICE | User tries to add same product to both slots | Second add ignored / shows toast "Already in comparison" | N/A |
| REPLACE_PRODUCT | Tap column header → pick new product | Column updates to new product, specs re-align | N/A |
| CLEAR_PRODUCT | Tap clear (×) on column header | Column reverts to "Add product to compare" placeholder | N/A |
| BACK_NAVIGATION | From compare, pop back | Catalog preserves search query and sort mode | N/A |
| DIFF_HIGHLIGHT | Two products with different CPU/RAM/etc. | Differing rows use highlight color (e.g., `colors.primary`) and/or bold | N/A |
| MISSING_SPECS_BOTH | Both products have null for same spec | Both show `—`, no highlight (values are equal) | N/A |

</frozen-after-approval>

## Code Map

- `lib/features/compare/compare_page.dart` -- NEW: compare screen widget; reads from CompareController; two-column layout with aligned spec rows; column headers with image/name/brand/price, replace/clear actions; difference highlighting
- `lib/features/compare/compare_controller.dart` -- NEW: ChangeNotifier holding selected product IDs (max 2); methods: add(productId), replace(slotIndex, productId), clear(slotIndex); loads products from ProductRepository.productsStream
- `lib/features/compare/compare_column.dart` -- NEW: reusable column widget for a single product in compare; handles loading/error/empty/product states; header with image, name, brand, price, replace/clear buttons
- `lib/features/compare/compare_spec_row.dart` -- NEW: spec row comparing two values; highlights differences
- `lib/routing/app_router.dart` -- Add `AppRoutes.compare = '/compare'`; add `GoRoute` with builder that extracts query params and initializes CompareController; public route (no auth guard)
- `lib/features/product/product_detail_page.dart` -- Update `_onCompare` to navigate with query param: `context.push('/compare?productId1=${product.id}')`
- `lib/features/catalog/product_catalog_page.dart` -- Add compare entry (e.g., long-press card or overflow menu) to start comparison with tapped product as first selection
- `test/features/compare/compare_page_test.dart` -- NEW: widget tests for happy path (2 products), 1 product, empty, deep link both cached, deep link one missing, same product twice, replace, clear, back nav, diff highlight, missing specs
- `test/features/compare/compare_controller_test.dart` -- NEW: unit tests for CompareController logic (add, replace, clear, max 2, no duplicates)

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/compare/compare_controller.dart` -- NEW: CompareController with ChangeNotifier, productIds list (max 2), add/replace/clear methods, product loading from ProductRepository
- [ ] `lib/features/compare/compare_spec_row.dart` -- NEW: Spec row comparing two optional strings, highlighting differences
- [ ] `lib/features/compare/compare_column.dart` -- NEW: Column widget with header (image, name, brand, price, replace/clear) and spec list
- [ ] `lib/features/compare/compare_page.dart` -- NEW: Compare screen with two CompareColumns side-by-side, empty state placeholders, public route
- [ ] `lib/routing/app_router.dart` -- Add compare route with query param handling, public route
- [ ] `lib/features/product/product_detail_page.dart` -- Update compare navigation to pass productId1
- [ ] `lib/features/catalog/product_catalog_page.dart` -- Add compare entry point (long-press or menu)
- [ ] `test/features/compare/compare_controller_test.dart` -- NEW: unit tests for controller logic
- [ ] `test/features/compare/compare_page_test.dart` -- NEW: widget tests for all scenarios

**Acceptance Criteria:**
- Given two products in comparison, the compare screen shows two columns with aligned five-row spec sheet
- Given differing spec values (e.g., CPU: "M2 Pro" vs "i7-1365U"), the differing rows are visually emphasized (highlight color and/or bold)
- Given a product with missing specs (null), the spec rows show `—` not empty or "null"
- Given deep link `/compare?productId1=a&productId2=b` with both cached, compare shows both immediately
- Given deep link with one product not cached, that column shows loading skeleton then product or error with retry
- Given user tries to add same product to both slots, second add is ignored with toast
- Given user taps column header to replace, product picker opens (excluding other product), selection updates column
- Given user taps clear (×) on column, column reverts to "Add product to compare" placeholder
- Given compare screen, pressing back returns to catalog with previous search query and sort mode intact
- Given compare screen with 0 or 1 products, shows appropriate empty placeholders
- `flutter analyze` reports no issues in changed `lib/` files
- `flutter test` — all tests pass

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

- **Layout**: `Row` with two `Expanded` `CompareColumn` widgets (or `Column` on narrow screens with horizontal scroll). Each column: header card (image, name, brand, price, replace/clear) + spec sheet card (5 rows).
- **Difference highlighting**: In `CompareSpecRow`, if both values non-null and different → `TextStyle(color: colors.primary, fontWeight: FontWeight.w600)` for both values. If one missing (`—`) and other present → no highlight (not a meaningful difference). If both missing → no highlight.
- **Header actions**: Replace button (icon: `swap_horiz`) opens product picker (reuse catalog grid with other product filtered out). Clear button (icon: `close`) clears that slot.
- **Empty placeholder**: `EmptyState` with icon `compare_arrows_outlined`, message "Add a product to compare", action "Browse catalog" → `context.go(AppRoutes.catalog)`.
- **Image fallback**: Same as detail page — product initial in primary container.
- **Route params**: `/compare?productId1=...&productId2=...` — on load, CompareController initializes with these IDs.
- **State persistence**: CompareController provided at app level (above MaterialApp) so it survives route pushes/pops.

## Verification

**Commands:**
- `flutter analyze` -- expected: no errors or warnings from changed files
- `flutter test` -- expected: all pass
- `flutter test test/features/compare` -- expected: new compare tests pass

**Manual checks (if no CLI):**
- From catalog, start compare → pick two products → compare screen shows aligned specs with differences highlighted
- From detail page, tap Compare → goes to compare with that product as first selection
- Deep link to `/compare?productId1=a&productId2=b` works from cold start
- Replace and clear work correctly
- Back button preserves catalog search/sort
- Same product cannot be added twice