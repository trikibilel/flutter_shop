---
title: 'Story 6.4: Cheap tests'
type: 'feature'
created: '2026-12-02'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'ca40744'
---

<!-- Target: 900–1300 tokens. Above 1600 = high risk of context rot.
     Never over-specify "how" — use boundaries + examples instead.
     Cohesive cross-layer stories (DB+BE+UI) stay in ONE file.
     IMPORTANT: Remove all HTML comments when filling this template. -->

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Need a few high-value, low-cost tests that catch regressions in core business logic.

**Approach:** Add 3 cheap tests: cart total with quantities, price formatter, and empty cart widget test.

## Boundaries & Constraints

**Always:**
- Cart total with quantities and rounding
- Price formatter test
- One widget test: empty cart shows empty state and disabled checkout

**Never:**
- No expensive integration tests
- No redundant tests already covered

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output |
|----------|--------------|-----------------|
| CART_TOTAL | Cart with qty 2 @ 1000, qty 3 @ 500 | Total = 3500 |
| CART_ROUNDING | Cart with prices that round | Correct rounding to 3 decimals |
| PRICE_FORMAT | 1299.0 | "1 299,000 DT" |
| PRICE_ZERO | 0 | "0,000 DT" |
| PRICE_NEGATIVE | -1 | "—" |
| EMPTY_CART_WIDGET | Empty cart | Shows EmptyState, checkout disabled |

</frozen-after-approval>

## Open Questions

None.

## Code Map

- `test/features/cart/cart_page_test.dart` — ADD: empty cart widget test
- `test/core/widgets/price_tag_test.dart` — ADD: price formatter tests
- `test/features/cart/cart_controller_test.dart` — ADD: cart total with quantities/rounding

## Tasks & Acceptance

**Execution:**
- [ ] Add cart total with quantities/rounding test
- [ ] Add price formatter tests
- [ ] Add empty cart widget test (if not exists)

**Acceptance Criteria:**
- Cart total with quantities test passes
- Price formatter tests pass
- Empty cart widget test passes
- All tests pass
- `flutter analyze` reports no issues

## Spec Change Log

## Review Triage Log

## Design Notes

**Test Locations:**
- `test/features/cart/cart_controller_test.dart` — Cart total, rounding
- `test/core/widgets/price_tag_test.dart` — Price formatting
- `test/features/cart/cart_page_test.dart` — Empty cart widget (already exists)

**Price Format:** TND (Tunisian Dinar) with 3 decimals, space thousands separator, comma decimal: "1 299,000 DT"

## Verification

**Commands:**
- `flutter test test/features/cart/cart_controller_test.dart`
- `flutter test test/core/widgets/price_tag_test.dart`
- `flutter test test/features/cart/cart_page_test.dart`
- `flutter test` — all pass

**Manual checks:**
- Run specific tests above