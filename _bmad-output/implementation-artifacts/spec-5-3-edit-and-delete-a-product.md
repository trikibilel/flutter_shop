---
title: 'Story 5.3 — Edit and Delete a Product'
type: 'feature'
created: '2026-11-26'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: '13b8c623ef53c88e698505edf27cbafab81b486c'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Admins can add products (US-5.2) but cannot edit existing products or remove them from the catalog. The admin products list is a placeholder with no edit or delete actions.

**Approach:** Complete the `ProductFormPage` edit mode by fetching and pre-filling product data. Replace the placeholder `AdminProductsPage` with a full list showing all products with edit/delete actions. Add `deleteProduct` to `ProductRepository`. Delete requires a confirmation dialog naming the product; orders are unaffected because they carry price snapshots (architecture D5).

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Admin-only access: route guarded by router redirect checking `currentAppUser?.isAdmin` (already implemented).
- Form uses `AppButton`, `AppTokens`, `AppTheme` shared widgets.
- Price and stock accept numbers only with inline validation.
- Empty, loading, and error states present per architecture D8.
- Firebase config remains placeholder (architecture D7) — no provisioning in this story.
- Orders carry price snapshots; product edits/deletes do not affect order history (architecture D5).
- Delete confirmation dialog names the product being deleted.

**Never:**
- Do not bypass Firestore security rules — UI hiding is UX only; rules are the source of truth (architecture D3).
- Do not add admin UI for customers.
- Do not implement image upload — only image URL text field.
- Do not allow delete without confirmation.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Admin opens edit form | Signed-in admin at `/admin/products/:productId/edit` | Form pre-filled with product data, Update button enabled | If product not found: show error, navigate back to list |
| Admin edits valid form and saves | All required fields valid, price/stock numeric | Product updated in Firestore, navigates to `/admin/products`, updated product appears in list | N/A |
| Admin submits edit with empty name | Name field empty | Inline error on name field, Update disabled | "Name is required" |
| Admin submits edit with invalid price | Price field non-numeric or negative | Inline error on price field, Update disabled | "Price must be a positive number" |
| Admin submits edit with invalid stock | Stock field non-integer or negative | Inline error on stock field, Update disabled | "Stock must be a non-negative integer" |
| Update succeeds | Valid form, Firestore write OK | Navigate to `/admin/products`, snackbar "Product updated" | N/A |
| Update fails (network/rules) | Valid form, Firestore rejects | Stay on form, snackbar "Failed to update product: <error>", values preserved | Human-readable error from repository |
| Admin taps delete on product | On admin products list, taps delete icon for a product | Confirmation dialog shows "Delete [Product Name]?" with Cancel/Delete buttons | N/A |
| Admin confirms delete | Confirmation dialog, taps Delete | Product removed from Firestore, list refreshes, snackbar "Product deleted" | N/A |
| Admin cancels delete | Confirmation dialog, taps Cancel | Dialog closes, no changes | N/A |
| Delete succeeds | Valid product ID, Firestore write OK | Product removed from list, snackbar "Product deleted" | N/A |
| Delete fails (network/rules) | Valid product ID, Firestore rejects | Stay on list, snackbar "Failed to delete product: <error>" | Human-readable error from repository |
| Admin opens products list | Signed-in admin at `/admin/products` | List of all products with edit/delete actions, loading/empty/error states | Error state shows readable message with retry |
| Customer accesses `/admin/products` | Signed-in customer | Redirected to `/catalog` by router | N/A |
| Unauthenticated accesses `/admin/products` | Not signed in | Redirected to `/login?returnTo=/admin/products` | N/A |
| Empty product list | No products in Firestore | Empty state with "No products yet" and Add Product button | N/A |

</frozen-after-approval>

## Open Questions

- DELETE_CONFIRMATION_STYLE — options: AlertDialog (standard, accessible) / Material Banner with undo (modern, allows quick undo) — AlertDialog is simpler and matches existing dialog patterns in the app
- LIST_REFRESH_STRATEGY — options: Stream-based auto-refresh via productsStream (reactive, no manual refresh needed) / Manual pull-to-refresh + stream (gives user control) — Stream-based auto-refresh is already implemented in ProductRepository and matches the add/edit behavior

## Code Map

- `lib/features/admin/product_form_page.dart` — MODIFY — Add product fetching and pre-filling in `initState` for edit mode. Reuse existing controllers and validation.
- `lib/features/admin/admin_products_page.dart` — REPLACE — Full implementation: StreamBuilder on `productsStream`, ListView with product cards showing name, brand, price, stock, and edit/delete actions. Empty, loading, error states.
- `lib/data/repositories/product_repository.dart` — MODIFY — Add `deleteProduct(String productId)` to interface and implementation with cache update (remove from cached list).
- `lib/features/admin/admin_products_page_test.dart` — CREATE — Widget tests: list renders products; edit navigates to edit form; delete shows confirmation and calls repository; empty/loading/error states; admin-only access.
- `lib/features/admin/product_form_page_test.dart` — MODIFY — Add tests for edit mode pre-filling, product not found handling.
- `lib/routing/app_router.dart` — VERIFY — Routes `/admin/products`, `/admin/products/new`, `/admin/products/:productId/edit` already exist. No changes needed.

## Tasks & Acceptance

**Execution:**
- [x] `lib/data/repositories/product_repository.dart` -- MODIFY -- Add `deleteProduct(String productId)` to interface and implementation with cache update
- [x] `lib/features/admin/product_form_page.dart` -- MODIFY -- Fetch and pre-fill product data in edit mode (initState), handle product not found
- [x] `lib/features/admin/admin_products_page.dart` -- REPLACE -- Full product list with StreamBuilder, product cards, edit/delete actions, empty/loading/error states
- [x] `lib/features/admin/admin_products_page_test.dart` -- CREATE -- Widget tests for list rendering, edit navigation, delete confirmation, empty/loading/error states, admin-only access
- [x] `lib/features/admin/product_form_page_test.dart` -- MODIFY -- Add tests for edit mode pre-filling and product not found

**Acceptance Criteria:**
- Given an authenticated admin user, when they navigate to `/admin/products`, then a list of all products is displayed with edit and delete actions.
- Given an admin taps edit on a product, then they are navigated to `/admin/products/:productId/edit` with the form pre-filled with that product's data.
- Given an admin edits a product with valid data and taps Update, then the product is updated in Firestore and the user is navigated back to `/admin/products`.
- Given an admin taps delete on a product, then a confirmation dialog appears naming the product.
- Given an admin confirms delete, then the product is removed from Firestore and the list refreshes.
- Given a delete fails due to network or rules, then a readable error is shown.
- Given a customer or unauthenticated user navigates to `/admin/products`, then they are redirected appropriately by the router.
- Given the app runs on Android, when `flutter analyze` runs on touched files, then no issues are reported.

## Implementation Notes

## Spec Change Log

## Review Triage Log

## Design Notes

ProductFormPage edit mode: In `initState`, if `widget.isEditMode`, call `repository.fetchProducts()` (or a new `getProductById` method) to fetch the product, then populate all controllers. If product not found, show error and navigate back.

AdminProductsPage: StreamBuilder on `productsStream`. Each product row: name, brand, price (PriceTag), stock, edit icon (navigates to edit), delete icon (shows AlertDialog confirmation). Empty state: "No products yet" with Add Product button. Loading: circular progress. Error: error message with retry button.

ProductRepository.deleteProduct: Add to interface and implementation. Remove from cache if available, emit updated list via stream.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in touched files
- `flutter test test/features/admin/admin_products_page_test.dart` -- expected: all tests pass
- `flutter test test/features/admin/product_form_page_test.dart` -- expected: all tests pass

**Manual checks (if no CLI):**
- Run app on Android emulator, register first account (becomes admin), navigate to Admin → Products, verify list loads.
- Tap edit on a product, verify form pre-filled, make changes, save, verify update.
- Tap delete on a product, verify confirmation dialog names product, confirm, verify deletion.
- Test validation on edit form: empty name, invalid price, negative stock.
- Test error handling: disconnect network, attempt delete/update, verify error shown.
- Verify customer/unauthenticated redirect.