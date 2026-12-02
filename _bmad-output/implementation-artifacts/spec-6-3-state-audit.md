---
title: 'Story 6.3: State audit and polish'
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

**Problem:** The app may have screens missing empty/loading/error states, "null" text, raw exception text, or tap targets < 48dp.

**Approach:** Audit every data screen against the three-state rule, fix copy issues, and verify tap targets and text scaling.

## Boundaries & Constraints

**Always:**
- Every data screen has empty, loading, and error states
- No "null", no raw exception text, no lorem
- Tap targets ≥ 48dp
- Text scales without overflow at 1.3×

**Never:**
- No screen without three states
- No raw error text shown to user
- No overflow at 1.3× text scale

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior |
|----------|--------------|---------------------------|
| EMPTY_STATE | Screen with no data | Shows EmptyState widget with action |
| LOADING_STATE | Data fetching | Shows LoadingView |
| ERROR_STATE | Fetch fails | Shows ErrorState with retry |
| TEXT_SCALING | 1.3× text scale | No overflow, text readable |
| TAP_TARGET | Any button | ≥ 48dp |
| NULL_TEXT | Any text | Never shows "null" |

</frozen-after-approval>

## Open Questions

None.

## Code Map

- All screen files in `lib/features/` — AUDIT: Check three states, copy, tap targets
- `lib/core/widgets/` — CHECK: EmptyState, ErrorState, LoadingView, AppButton meet standards

## Tasks & Acceptance

**Execution:**
- [ ] Audit all data screens for three states
- [ ] Fix any "null", raw exception text, lorem
- [ ] Verify tap targets ≥ 48dp
- [ ] Test text scaling at 1.3×

**Acceptance Criteria:**
- All data screens have empty, loading, error states
- No "null", raw exception text, lorem
- Tap targets ≥ 48dp
- Text scales without overflow at 1.3×
- `flutter analyze` reports no issues

## Spec Change Log

## Review Triage Log

## Design Notes

**Screens to Audit:**
- ProductCatalogPage (catalog)
- ProductDetailPage (product)
- ComparePage (compare)
- CartPage (cart)
- CheckoutPage (checkout)
- OrdersPage (orders)
- OrderDetailPage (order detail)
- AdminProductsPage (admin)
- AdminProductsPage (admin products)
- ProductFormPage (admin product form)
- AdminHomePage (admin)
- LoginPage, RegisterPage (auth)

**Common Fixes:**
- Replace "null" with "—" or EmptyState
- Replace raw exceptions with ErrorState
- Ensure AppButton minHeight ≥ 48dp
- Test with `MediaQuery.textScalerOf(context).scale(1.3)`

## Verification

**Commands:**
- `flutter analyze` — no issues
- `flutter run` — test at 1.3× text scale

**Manual checks:**
- Each data screen: empty, loading, error visible
- No "null" text anywhere
- Buttons ≥ 48dp height
- Text no overflow at 1.3×