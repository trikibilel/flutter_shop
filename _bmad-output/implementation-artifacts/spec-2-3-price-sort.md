---
title: 'Story 2.3: Price Sort'
type: 'feature'
created: '2026-11-25'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: 'c2f8cef3c1f2a8e4b9d7c6a5f4e3d2c1b0a9f8e7'
context:
  - '_bmad-output/implementation-artifacts/epic-2-context.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The catalog (story 2.1) shows products in createdAt order (newest first) with no way to reorder by price, so shoppers cannot quickly find the cheapest or most expensive options.

**Approach:** Add an in-memory price sort toggle (ascending/descending) that operates on the filtered list from story 2.2. The sort direction is shown in the UI, persists while the catalog page is mounted (survives push-into-detail-and-back), and composes with search — zero Firestore reads per toggle.

## Boundaries & Constraints

**Always:**
- Sort the filtered list only: zero Firestore reads or fetches per toggle
- Toggle cycles through: default (createdAt desc) → price asc → price desc → default
- Active sort direction is visibly indicated in the UI
- Sort state lives in `_CatalogGridViewState` and resets when the route is left; survives push-into-detail-and-back because the page stays mounted
- Reuse `AppTokens` and theme; no colour literals or new theme blocks
- Keep 2.1's skeleton, error and empty-catalog branches intact
- Apply sorting after filtering so search + sort compose
- Sort is stable for equal prices (preserve filtered order)

**Never:**
- Query Firestore, add an `orderBy`, or add a repository sort stream/method
- Store the sort state in `ProductRepository` or `shared_preferences`
- Add a debounce timer or a `setState` loop
- Sort by `name`, `brand`, `category`, or `stock`
- Alter `ProductCard`, `SkeletonProductCard`, `StockIndicator`, `PriceTag`

**Decisions:** The sort control is a dropdown/menu button in the app bar (next to search/admin actions) labeled with the current direction: "Newest", "Price ↑", "Price ↓". Tapping cycles the sort. The control appears only when products are loaded (same visibility as the search bar).

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_ASC | Products loaded, tap sort → "Price ↑" | Grid reorders lowest price first | N/A |
| HAPPY_PATH_DESC | Products loaded, tap sort → "Price ↓" | Grid reorders highest price first | N/A |
| HAPPY_PATH_DEFAULT | Products loaded, tap sort → "Newest" | Grid restores createdAt desc order | N/A |
| SEARCH_COMPOSE | Query "mac", tap "Price ↑" | Only MacBooks shown, sorted by price asc | N/A |
| EQUAL_PRICES | Two products same price, any sort | Stable order (filtered order preserved) | N/A |
| EMPTY_CATALOG | Cached list empty | 2.1 empty state + Retry; no sort control | Retry re-fetches |
| LOADING_OR_ERROR | Fetch in flight or failed | Skeletons / error state as in 2.1; no sort control | Retry re-fetches |
| TOGGLE_NO_FETCH | Cycle sort while query active | Repository fetch count unchanged | N/A |
| SURVIVES_PUSH | Sort "Price ↑", push detail, pop back | Sort still "Price ↑", grid order preserved | N/A |

</frozen-after-approval>

## Code Map

- `lib/features/catalog/product_catalog_page.dart` -- `_CatalogGridViewState` (`:74-220`) owns the stream, three states, search query, and grid; add sort state + control here. Body needs `Column` + `Expanded` for bounded height (already done for search).
- `lib/features/catalog/product_search.dart` -- `filterProducts(List<Product>, String query)` (`:15-25`); reuse untouched, then chain sort after filtering.
- `lib/core/widgets/price_tag.dart` -- `PriceTag` / `CompactPriceTag`; reuse for display, not sorting logic.
- `lib/core/theme/app_tokens.dart` -- `spaceMd/spaceLg`, `radiusControl`; reuse for spacing.
- `lib/core/utils/formatters.dart` -- `formatPriceTND`; reuse for price formatting consistency.
- `test/features/catalog/product_catalog_page_test.dart` -- reuse `buildTestApp` (`:296-335`), `_FakeProductRepository` (`:100-163`), `createTestProducts` (`:338-352`), `createSearchTestProducts` (`:355-402`).
- `test/features/catalog/product_search_test.dart` -- unit tests for filter; add sort unit tests in new file.

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/catalog/product_sort.dart` -- NEW: pure `sortProducts(List<Product>, SortMode mode)`; `SortMode` enum (newest, priceAsc, priceDesc); stable sort; returns new list
- [ ] `lib/features/catalog/widgets/catalog_sort_button.dart` -- NEW: `CatalogSortButton({required mode, required onChanged})`; dropdown/menu button with "Newest", "Price ↑", "Price ↓" options; uses theme tokens
- [ ] `lib/features/catalog/product_catalog_page.dart` -- Add `_sortMode` state in `_CatalogGridViewState`; add sort button to app bar actions (visible when products loaded); chain `sortProducts(filterProducts(products, _query), _sortMode)` in build; dispose not needed for enum
- [ ] `test/features/catalog/product_sort_test.dart` -- NEW: unit tests for NEWEST, PRICE_ASC, PRICE_DESC, STABILITY, INPUT_NON_MUTATION, COMPOSE_WITH_FILTER
- [ ] `test/features/catalog/product_catalog_page_test.dart` -- Widget tests: sort cycles correctly, search+sort compose, sort survives push/pop, fetch count unchanged, control visibility matches search bar

**Acceptance Criteria:**
- Given products at prices 1999, 1299, 1499, 1199, tapping sort to "Price ↑" shows 1199, 1299, 1499, 1999
- Given the same list, tapping sort to "Price ↓" shows 1999, 1499, 1299, 1199
- Given "Price ↑" active, typing "mac" filters then sorts the matches by price asc
- Given sort "Price ↑", pushing to detail and popping back preserves "Price ↑" and grid order
- Given any sort toggle, repository fetch count stays 1
- Given loading, error, or empty catalog, no sort control appears and 2.1 state renders unchanged

## Implementation Notes

- Sort state is local to `_CatalogGridViewState`; no controller needed for enum. The button appears only for loaded results (including no-results view), never during loading, error, or empty catalog.
- Chain order: `products` → `filterProducts(products, _query)` → `sortProducts(filtered, _sortMode)`.
- Stable sort: use `List.sort((a, b) => cmp)` where equal keys return 0 to preserve order.
- App bar action: add sort button next to admin/login/logout, only when products are loaded (mirror search bar visibility).
- Verification: `flutter test` — all tests pass; `flutter analyze` reports no issues in changed `lib/` files.

## Design Notes

- Sort modes cycle: `newest` (default, createdAt desc) → `priceAsc` → `priceDesc` → `newest`.
- Button label shows current mode: "Newest", "Price ↑", "Price ↓".
- Body shape unchanged: `SafeArea(child: Column(children: [sortButtonIfVisible, searchBar, Expanded(child: stateBody)]))` — wait, sort button is in app bar, not body. The search bar stays in body. The sort button is an app bar action visible when products loaded.
- No-results copy unchanged from 2.2: title `No products match "<query>"`, action "Clear search".

## Verification

**Commands:**
- `flutter analyze` -- expected: no errors or warnings from changed files
- `flutter test` -- expected: all pass
- `flutter test test/features/catalog` -- expected: new sort tests pass