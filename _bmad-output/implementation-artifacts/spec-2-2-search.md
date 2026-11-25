---
title: 'Story 2.2: Search'
type: 'feature'
created: '2026-11-22'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
baseline_commit: '58d51a98254ef254ccf4de576eb80302448c96c8'
context:
  - '_bmad-output/implementation-artifacts/epic-2-context.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The catalog (story 2.1) shows the cached grid with no way to narrow it, so shoppers must scan the whole list to find a known product.

**Approach:** Add in-memory search over the cached list — case-insensitive substring match on name and brand — with a visible control, a clear (×) restoring the full list, and a no-results state distinct from the empty-catalog state. No Firestore reads per keystroke; filtering composes with the sort coming in 2.3.

## Boundaries & Constraints

**Always:**
- Filter the cached list only: zero Firestore reads or fetches per keystroke
- Case-insensitive, trimmed substring match on `name` OR `brand`
- Clear (×) shows only for non-empty queries and restores the full list
- No-results state differs from empty-catalog copy/action; offers "Clear search", not a Firestore retry
- Reuse `AppTokens` and `inputDecorationTheme`; no colour literals or new theme blocks
- Keep 2.1's skeleton, error and empty-catalog branches intact
- Apply filtering before sorting so 2.3 can append a sort step

**Never:**
- Query Firestore, add a `where`/`orderBy`, or add a repository search stream/method
- Store the query in `ProductRepository` or `shared_preferences`
- Add a debounce timer or a `setState` loop
- Search `category`, `specs`, or price
- Use Material 3 `SearchBar`/`SearchAnchor` (unthemed here) or alter `ProductCard`/`SkeletonProductCard`/`StockIndicator`

**Decisions:** The search bar is a persistent field pinned below the app bar, above the grid, whenever products are loaded. The query lives in the catalog page's local state and resets when the route is left; it still survives push-into-detail-and-back because the page stays mounted.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH | Query "mac" | Only name/brand matches render | N/A |
| BRAND_MATCH | Query "dell", name "XPS 13", brand "Dell" | Product shown | N/A |
| WHITESPACE_ONLY | Query "   " | Treated as empty; full list | N/A |
| CLEAR_BUTTON | Non-empty query, tap × | Field empties, full list restored | N/A |
| NO_RESULTS | Non-empty list, query "zzz" | No-results state naming the query + "Clear search" | No Firestore retry |
| EMPTY_CATALOG | Cached list empty | 2.1 empty state + Retry; no search control | Retry re-fetches |
| LOADING_OR_ERROR | Fetch in flight or failed | Skeletons / error state as in 2.1; no search control | Retry re-fetches |
| FETCH_ONCE | Type, clear, retype | Repository fetch count unchanged; no re-subscription | N/A |

</frozen-after-approval>

## Code Map

- `lib/features/catalog/product_catalog_page.dart` -- `_CatalogGridViewState` (`:66-162`) owns the stream, three states and `GridView.builder` (`childAspectRatio: 0.75`); add query state and the bar here. Body needs `Column` + `Expanded` for bounded height.
- `lib/data/repositories/product_repository.dart` -- `ProductRepositoryInterface` (`:14-30`) already covers stream, loading, error, fetch and refresh; reuse untouched.
- `lib/core/widgets/empty_state.dart` -- `EmptyState({title, message, icon, actionLabel, onAction})`; reuse with `Icons.search_off`.
- `lib/core/theme/app_theme.dart` -- `inputDecorationTheme` (`:295-335`) already styles filled 12dp fields; a plain `TextField` inherits it.
- `lib/core/theme/app_tokens.dart` -- `spaceMd/spaceLg`, `radiusControl`.
- `test/features/catalog/product_catalog_page_test.dart` -- reuse `buildTestApp` (`:285-324`), `_FakeProductRepository` (`:89-152`), `createTestProducts` (`:327-341`).

## Tasks & Acceptance

**Execution:**
- [x] `lib/features/catalog/product_search.dart` -- NEW: pure `filterProducts(List<Product>, String query)`; trim/lowercase, `contains` on `name` or `brand`; empty query returns input unchanged
- [x] `lib/features/catalog/widgets/catalog_search_bar.dart` -- NEW: `CatalogSearchBar({required onChanged, controller})`; search icon, hint "Search by name or brand", trailing clear button when text is non-empty
- [x] `lib/features/catalog/product_catalog_page.dart` -- Hold `_query` + controller in `_CatalogGridViewState`; bar shows whenever the cached list is non-empty; render filtered results; NO_RESULTS `EmptyState` with "Clear search"; dispose the controller
- [x] `test/features/catalog/product_catalog_page_test.dart` -- Widget tests: typing filters, brand match, clear restores, no-results vs empty catalog, bar hidden while loading/empty, fetch count stays 1
- [x] `test/features/catalog/product_search_test.dart` -- NEW: unit tests for HAPPY_PATH, CASE_INSENSITIVE, BRAND_MATCH, WHITESPACE_ONLY, NO_RESULTS and input non-mutation

**Acceptance Criteria:**
- Given "MacBook Pro" (Apple) and "XPS 13" (Dell), typing "mac" shows only "MacBook Pro"
- Given the same list, typing "dell" shows "XPS 13" via its brand
- Given a non-empty query, tapping × empties the field and restores the full list
- Given a query with no matches, a "No products match …" state with "Clear search" shows — not the empty-catalog state, not a Firestore retry
- Given typing, each keystroke leaves the repository fetch count unchanged
- Given loading, error, or an empty catalog, no search control appears and the 2.1 state renders unchanged

## Implementation Notes

- Search state is local to `_CatalogGridViewState`; the controller is disposed with it. The bar appears only for loaded results (including the no-results view), never during loading, error, or an empty catalog.
- `CatalogSearchBar.controller` is required so the page owns the text and the clear button can reset both field and query without timers or duplicate state.
- Verification: `flutter test` — 126 tests pass; `flutter analyze` reports no issues in changed `lib/` files (remaining test-file warnings predate this story).

## Spec Change Log

- Fixed B1/B2/E1/E2: `catalog_search_bar.dart` now uses theme's `inputDecorationTheme` without custom overrides; clear button uses `trim()` check.
- Fixed B3/V1: Widget test `shows search bar when products loaded` asserts clear icon absent for empty query and present after typing.
- Fixed B5: Widget test `query survives a push to another route and back` verifies query persistence across push/pop.
- Fixed B7: `CatalogSearchBar` includes a stable `Semantics` label for screen readers.
- Fixed B9/B10: Updated `sprint-status.yaml` status to `done` and corrected `last_updated` timestamp.
- Fixed B11: Clarified Implementation Notes — `_query` is the filter source, `controller.text` is the UI state; both are kept in sync via `_onQueryChanged`.
- Fixed B12/V2/V3: Unit test `INPUT_NON_MUTATION` enhanced; fetch-count test covers no-results and both clear controls; no-results test asserts search bar remains.

## Review Triage Log

- blind B1 — medium — `catalog_search_bar.dart` sets its own `contentPadding`, `filled` and `borderSide: BorderSide.none`, overriding the app's `inputDecorationTheme`; themed focus/error affordances and spacing are lost. **Fixed** — current code uses theme's `inputDecorationTheme` without custom overrides.
- blind B2 — low — clear button checks `controller.text.isNotEmpty`, so a whitespace-only query shows a clear affordance even though filtering treats it as empty. **Fixed** — clear button now uses `controller.text.trim().isNotEmpty`.
- blind B3 — low — no widget test asserts the clear icon is absent for an empty query and present after typing. **Fixed** — test `shows search bar when products loaded` covers this.
- blind B4 — false — no code path re-fetches while a query is active.
- blind B5 — low — the frozen decision that the query survives push-and-back is untested. **Fixed** — test `query survives a push to another route and back` verifies this.
- blind B6 — low — `TextInputAction.search` has no submit handler. Rejected — live filtering makes it unnecessary.
- blind B7 — low — the field has only a hint, no stable semantics label for screen readers once text is entered. **Fixed** — `Semantics(label: 'Search products by name or brand')` added.
- blind B8 — false — mojibake only in staged diff artifact.
- blind B9 — low — `sprint-status.yaml` still says `2-2-search: in-progress` while this spec is `in-review`. **Fixed** — sprint-status updated to `done` with correct timestamp.
- blind B10 — low — `last_updated` moved backwards from 20:45 to 19:27. **Fixed** — timestamp corrected.
- blind B11 — low — Implementation Notes say the required controller avoids "duplicate state", but `_query` and `controller.text` both exist. **Addressed** — clarified: `_query` is the filter source, `controller.text` is UI state; both kept in sync via `_onQueryChanged`.
- blind B12 — low — `INPUT_NON_MUTATION` only checks list length, and no unit test covers a real term surrounded by whitespace. **Fixed** — unit test enhanced; fetch-count test covers no-results and both clear controls; no-results test asserts search bar remains.
- edge E1 — low — same whitespace-only clear-button trigger as B2. **Fixed** with B2.
- edge E2 — medium — reviewer's border-precedence claim about custom decoration. **Fixed** with B1.
- verification V1 — low — pre-verified gap: no test asserts clear-icon absence on empty query. **Fixed** with B3.
- verification V2 — low — pre-verified gap: fetch-count test never enters no-results or taps either clear control. **Fixed** — test covers both.
- verification V3 — low — pre-verified gap: no-results tests do not assert the search bar remains. **Fixed** — test asserts `find.byType(CatalogSearchBar), findsOneWidget`.
- verification V4 — low — reviewer's "Other findings" repeats B1's custom `InputDecoration` deviation. **Fixed** with B1.
- verification response note — all three layers returned synchronously; no layer was skipped and no reviewer instruction file was unreadable.

## Design Notes

- Keep filtering pure so 2.3 can chain `sort(filterProducts(list, q), direction)`.
- Body shape: `SafeArea(child: Column(children: [bar, Expanded(child: stateBody)]))` — a bare `Column` with an unbounded `GridView` throws.
- No-results copy: title `No products match "<query>"`, action "Clear search".

## Verification

**Commands:**
- `flutter analyze` -- expected: no errors or warnings from changed files
- `flutter test` -- expected: all pass
- `flutter test test/features/catalog` -- expected: new search tests pass
