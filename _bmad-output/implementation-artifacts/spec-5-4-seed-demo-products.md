---
title: 'Story 5.4: Seed demo products'
type: 'feature'
created: '2026-12-01'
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

**Problem:** The admin panel has a "Seed Demo Data" button that navigates to `/admin/seed`, but the route and implementation don't exist. The admin needs a way to load 20-30 realistic products with specs and image URLs so the app doesn't look empty during development.

**Approach:** Create a seed demo products feature at `/admin/seed` route that:
1. Shows a confirmation dialog before seeding
2. Seeds 20-30 realistic computer products with specs and image URLs
3. Is idempotent - running twice doesn't duplicate rows (checks by name/brand)
4. Shows progress and result ("18 added, 6 skipped")
5. Only accessible to admins (enforced by router and security rules)

## Boundaries & Constraints

**Always:**
- Route at `/admin/seed` (guarded, admin-only)
- Shows confirmation dialog before seeding
- Seeds 20-30 products with realistic data (names, brands, categories, prices, specs, image URLs)
- Idempotent - checks existing products by name+brand before adding
- Shows progress during seeding and result summary
- Security rules enforce admin-only access (not just UI)

**Never:**
- No duplicate products on repeated runs
- No seeding without explicit confirmation
- No customer access to seed route
- No hardcoded IDs - let Firestore generate IDs

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_SEED | Admin clicks "Seed Demo Data", confirms | Progress shown, 20-30 products added, result summary shown | N/A |
| IDEMPOTENT_SEED | Seed run twice | Second run shows "X added, Y skipped" with skipped > 0 | N/A |
| CANCEL_SEED | Admin clicks button, cancels confirmation | Nothing happens, no products added | N/A |
| NETWORK_ERROR | Firestore write fails during seed | Error shown, partial progress preserved, retry offered | Network error, permission denied |
| NON_ADMIN_ACCESS | Customer navigates to `/admin/seed` | Redirected to catalog (router guard) | Security rules deny write |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/data/seed/demo_products.dart` — NEW: Demo product data (20-30 realistic products with specs and image URLs)
- `lib/data/repositories/product_repository.dart` — EXISTING: Add `seedDemoProducts()` method for idempotent seeding
- `lib/features/admin/seed_demo_page.dart` — NEW: SeedDemoPage at `/admin/seed` with confirmation, progress, result
- `lib/routing/app_router.dart` — MODIFY: Add `/admin/seed` route (guarded, admin-only)
- `test/data/seed/demo_products_test.dart` — NEW: Unit tests for demo data
- `test/features/admin/seed_demo_page_test.dart` — NEW: Widget tests for seed page

## Tasks & Acceptance

**Execution:**
- [ ] `lib/data/seed/demo_products.dart` — Create 20-30 realistic computer products with specs and image URLs — RATIONALE: Demo data source
- [ ] `lib/data/repositories/product_repository.dart` — Add `seedDemoProducts()` method — RATIONALE: Idempotent seeding logic
- [ ] `lib/features/admin/seed_demo_page.dart` — Create SeedDemoPage with confirmation, progress, result — RATIONALE: Admin UI for seeding
- [ ] `lib/routing/app_router.dart` — Add `/admin/seed` route (guarded, admin-only) — RATIONALE: Wire seed page into navigation
- [ ] Tests for all new files — RATIONALE: Verify behavior

**Acceptance Criteria:**
- Admin clicks "Seed Demo Data" → confirmation dialog → confirm → progress shown → result "X added, Y skipped"
- Running seed twice shows "0 added, N skipped" (all skipped)
- Products have realistic names, brands, categories, prices, specs, image URLs
- Non-admin cannot access `/admin/seed` (redirected to catalog)
- Security rules enforce admin-only write to products
- `flutter analyze` reports no issues in touched files
- All tests pass

## Implementation Notes

Product data should use realistic computer product images from placeholder services (e.g., via `https://picsum.photos/seed/{name}/400/300` or similar). Categories: Laptop, Desktop, Monitor, Accessory. Brands: Dell, HP, Lenovo, ASUS, Acer, Apple, MSI, Razer, Samsung, LG.

Idempotency: Check if product with same name+brand exists before adding.

## Spec Change Log

## Review Triage Log

## Design Notes

**Seed Demo Page Layout:**
- AppBar: "Seed Demo Data" with back button
- Body: Centered card with:
  - If not started: Description + "Start Seeding" button (secondary style)
  - If confirming: Dialog "This will add 20-30 demo products. Continue?"
  - If in progress: LoadingView with "Seeding products... X/Y"
  - If done: Result card with "X added, Y skipped" + "Done" button to go back
  - If error: ErrorState with retry

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test test/data/seed/demo_products_test.dart` — expected: all tests pass
- `flutter test test/features/admin/seed_demo_page_test.dart` — expected: all tests pass

**Manual checks:**
- Admin login → Admin home → "Seed Demo Data" → confirm → progress → result
- Run seed twice → second run shows all skipped
- Customer login → navigate to `/admin/seed` → redirected to catalog