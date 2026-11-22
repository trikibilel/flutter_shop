---
title: 'Story 2.2: Search'
type: 'feature'
created: '2026-11-22'
status: 'done'
route: 'oneshot'
review_loop_iteration: 0
context:
  - '_bmad-output/implementation-artifacts/epic-2-context.md'
  - '_bmad-output/implementation-artifacts/spec-2-2-search.md'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Sprint 2.2 search must be remade and verified as the shopper-facing way to narrow the cached catalog without extra Firestore reads.

**Approach:** Re-establish name-and-brand, case-insensitive substring search over the already loaded product list, preserve loading, error, empty-catalog, no-results, and clear behavior, and verify it with focused catalog tests.

## Implementation Notes

- Baseline `flutter test test/features/catalog test/data/repositories/product_repository_test.dart` passes 42 tests.
- Existing implementation already contains `filterProducts`, `CatalogSearchBar`, local query state, and no-results handling.
- No migration, deployment, external side effect, or repository change is required.
- No source-code change was needed because the existing Sprint 2.2 implementation already satisfies its search behavior.

## Review Triage Log

- false — The remake being marked `in-progress` during implementation is correct; the final workflow moves it to `review`, and the sprint status now does so after completion.
- false — Search composition with sorting is an Epic 2 requirement for Story 2.3, not a missing Story 2.2 implementation; the existing filter is designed to run before the future sort step.
- false — Edge-case and acceptance coverage is already specified in `spec-2-2-search.md` and exercised by `product_search_test.dart` and `product_catalog_page_test.dart`; duplicating that matrix in this one-shot remake spec would add context rot.
