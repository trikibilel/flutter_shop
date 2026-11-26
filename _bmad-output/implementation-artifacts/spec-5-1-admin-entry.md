---
title: 'Story 5.1 — Admin Entry'
type: 'feature'
created: '2026-11-26'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'b53eebc'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app has authentication and catalog functionality, but no admin interface. The first registered user becomes admin (US-1.4), but there's no way for them to access admin functions from the app. Admins need a clear entry point to manage products, orders, and seed demo data.

**Approach:** The admin entry in the app bar is already implemented in `ProductCatalogPage` (shows for admins only, navigates to `/admin`). The router already has the `/admin` route with a placeholder and redirect logic that checks `currentAppUser?.isAdmin`. The work is to replace the placeholder with a real `AdminHomePage` widget showing three action buttons: Products, Orders, Seed Demo Data.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Admin entry only renders when `currentAppUser?.isAdmin == true` (already implemented in ProductCatalogPage).
- Admin home screen shows exactly three actions: Products, Orders, Seed Demo Data.
- Route `/admin` guarded by redirect in `app_router.dart`; non-admin users redirected to `/catalog` (already implemented).
- Use shared widgets: `AppButton`, `AppTheme`, `AppTokens`.
- Empty, loading, and error states present per architecture D8.
- Firebase config remains placeholder (architecture D7) — no provisioning in this story.

**Never:**
- Do not implement product CRUD, order queue, or seed logic in this story (separate stories US-5.2 through US-5.6).
- Do not bypass Firestore security rules — UI hiding is UX only; rules are the source of truth (architecture D3).
- Do not add admin UI for customers.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Admin accesses /admin | Signed-in admin user | AdminHomePage with 3 action buttons | N/A |
| Customer accesses /admin | Signed-in customer user | Redirected to /catalog by router | N/A |
| Unauthenticated accesses /admin | Not signed in | Redirected to /login?returnTo=/admin | N/A |
| Admin taps Products | On AdminHomePage | Navigate to /admin/products (placeholder) | N/A |
| Admin taps Orders | On AdminHomePage | Navigate to /admin/orders (placeholder) | N/A |
| Admin taps Seed Demo Data | On AdminHomePage | Navigate to /admin/seed (placeholder) | N/A |

</frozen-after-approval>

## Open Questions

- ACTION_BUTTON_STYLE — options: primary (brand color, most prominent) / secondary (tonal, less prominent) — both use AppButton; primary is standard for main actions
- SEED_BUTTON_CONFIRMATION — options: navigate to seed page with confirmation dialog there / show confirmation dialog on tap then trigger seed directly — story says seed button shows confirmation (US-5.4), so navigate to seed page is correct

## Code Map

- `lib/routing/app_router.dart` — Router with `/admin` route (currently `_GuardedPlaceholderPage`), redirect logic checking `authController.currentAppUser?.isAdmin`. REPLACE placeholder builder with `AdminHomePage`.
- `lib/features/catalog/product_catalog_page.dart` — Already has admin entry in AppBar (lines 146-152): shows `Icons.admin_panel_settings_outlined` when `isAdmin == true`, navigates to `AppRoutes.admin`.
- `lib/features/auth/auth_controller.dart` — Exposes `currentAppUser` (AppUser?) with `isAdmin` getter. Already complete.
- `lib/data/models/app_user.dart` — `AppUser` with `role` String and `isAdmin` getter. Already complete.
- `lib/core/widgets/app_button.dart` — Shared `AppButton` with primary/secondary/outline/text styles and loading state. USE for action buttons.
- `lib/core/widgets/empty_state.dart` — Shared `EmptyState` for empty/error/loading. USE if needed.
- `lib/core/widgets/loading_view.dart` — Shared `LoadingView`. USE if needed.
- `lib/core/theme/app_tokens.dart` — `spaceXs/Sm/Md/Lg/Xl`, `radiusControl` (12), `radiusCard` (16), `elevationLow` (1). USE for layout.
- `lib/core/theme/app_theme.dart` — Material 3 theme with seed color. USE via `Theme.of(context)`.

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/admin/admin_home_page.dart` -- CREATE -- New AdminHomePage widget with three AppButtons (Products, Orders, Seed Demo Data), each navigating to their respective placeholder routes. Use AppTokens for spacing/radius, AppButton for actions, EmptyState for empty state.
- [ ] `lib/routing/app_router.dart` -- MODIFY -- Replace `_GuardedPlaceholderPage(routeName: 'admin')` builder with `AdminHomePage()` for the `/admin` route.
- [ ] `lib/features/admin/admin_home_page_test.dart` -- CREATE -- Widget test: AdminHomePage renders three action buttons with correct labels; tapping each navigates to expected route; admin-only visibility verified via AuthController mock.

**Acceptance Criteria:**
- Given an authenticated admin user, when they tap the Admin entry in the app bar, then the Admin Home screen at `/admin` is displayed with three action buttons: Products, Orders, Seed Demo Data.
- Given an authenticated customer user, when they navigate directly to `/admin`, then they are redirected to `/catalog`.
- Given the Admin Home screen loads, when data is ready, then empty/loading/error states are handled per D8.
- Given the app runs on Android, when `flutter analyze` runs on touched files, then no issues are reported.

## Implementation Notes

- Created `lib/features/admin/admin_home_page.dart` with AdminHomePage widget showing three action buttons (Products, Orders, Seed Demo Data) using AppButton with primary style for Products/Orders and secondary for Seed.
- Updated `lib/routing/app_router.dart` to import AdminHomePage and replace the `_GuardedPlaceholderPage` with `AdminHomePage()` for the `/admin` route.
- Created `lib/features/admin/admin_home_page_test.dart` with 7 widget tests covering: rendering three action buttons, navigation to each sub-route, back button navigation, placeholder notice, and button styles.
- All tests pass: `flutter test test/features/admin/admin_home_page_test.dart` — 7/7 passed.
- `flutter analyze` shows no new issues in touched files (only pre-existing warnings).
- Admin entry in app bar was already implemented in ProductCatalogPage (lines 146-152).
- Router redirect logic for admin routes was already implemented in app_router.dart.
- Decisions made: ACTION_BUTTON_STYLE = primary for Products/Orders, secondary for Seed (per design tokens). SEED_BUTTON_CONFIRMATION = navigate to `/admin/seed` page (future story US-5.4 will handle confirmation dialog).

## Spec Change Log

## Review Triage Log

## Design Notes

AdminHomePage layout: centered column with three full-width primary AppButtons. Each button has an icon (Icons.inventory_2_outlined for Products, Icons.receipt_long_outlined for Orders, Icons.auto_awesome_outlined for Seed) and label. Buttons navigate to `/admin/products`, `/admin/orders`, `/admin/seed` respectively (placeholder routes for future stories). Screen wrapped in Scaffold with AppBar titled "Admin" and back button.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in touched files
- `flutter test lib/features/admin/admin_home_page_test.dart` -- expected: all tests pass

**Manual checks (if no CLI):**
- Run app on Android emulator, register first account (becomes admin), verify Admin icon appears in catalog app bar, tap it, verify AdminHomePage shows three buttons, tap each button to verify navigation.