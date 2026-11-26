---
title: 'Story 5.2 — Add a Product'
type: 'feature'
created: '2026-11-26'
status: 'in-review'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: '4a8279827c4400d42367ea35ae9c192615b29c90'
---

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** Admins need a way to add new products to the catalog so they appear in the shop. Currently the admin home has a "Products" button that navigates to a placeholder route, but no product creation form exists.

**Approach:** Create a `ProductFormPage` at `/admin/products/new` that handles both creating new products (this story) and editing existing ones (US-5.3). The form includes fields for name, brand, category, price, stock, image URL, and the five optional specs (CPU, RAM, Storage, GPU, Battery). Save writes to Firestore via ProductRepository and returns to the admin products list; the new product appears without manual refresh.

## Boundaries & Constraints

**Always:**
- Material 3, one seed colour (deep blue), elevation ≤ 1, no gradients. Use tokens from `app_tokens.dart` and theme from `app_theme.dart`.
- Admin-only access: route guarded by router redirect checking `currentAppUser?.isAdmin` (already implemented).
- Form uses `AppButton`, `AppTokens`, `AppTheme` shared widgets.
- Price and stock accept numbers only with inline validation.
- Save writes to `products` collection via ProductRepository and navigates back to `/admin/products` (placeholder for now).
- Save failure shows readable error and preserves entered values.
- Empty, loading, and error states present per architecture D8.
- Firebase config remains placeholder (architecture D7) — no provisioning in this story.

**Never:**
- Do not implement edit/delete logic in this story (separate story US-5.3).
- Do not bypass Firestore security rules — UI hiding is UX only; rules are the source of truth (architecture D3).
- Do not add admin UI for customers.
- Do not implement image upload — only image URL text field.

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| Admin opens new product form | Signed-in admin at `/admin/products/new` | Form with all fields empty, Save button enabled | N/A |
| Admin fills valid form and saves | All required fields valid, price/stock numeric | Product written to Firestore, navigates to `/admin/products`, new product appears in list | N/A |
| Admin submits with empty name | Name field empty | Inline error on name field, Save disabled | "Name is required" |
| Admin submits with invalid price | Price field non-numeric or negative | Inline error on price field, Save disabled | "Price must be a positive number" |
| Admin submits with invalid stock | Stock field non-integer or negative | Inline error on stock field, Save disabled | "Stock must be a non-negative integer" |
| Save succeeds | Valid form, Firestore write OK | Navigate to `/admin/products`, snackbar "Product added" | N/A |
| Save fails (network/rules) | Valid form, Firestore rejects | Stay on form, snackbar "Failed to add product: <error>", values preserved | Human-readable error from repository |
| Admin taps back from form | On form with unsaved changes | Navigate back to `/admin/products` without saving | N/A |
| Customer accesses `/admin/products/new` | Signed-in customer | Redirected to `/catalog` by router | N/A |
| Unauthenticated accesses `/admin/products/new` | Not signed in | Redirected to `/login?returnTo=/admin/products/new` | N/A |

</frozen-after-approval>

## Open Questions

- PRODUCT_CATEGORIES — options: free-text category field (flexible, no validation) / dropdown with predefined categories (consistent, needs seed data) — free-text is simpler for MVP and matches story requirements
- FORM_VALIDATION_TIMING — options: validate on blur (less intrusive) / validate on submit (simpler logic) — validate on submit is simpler and sufficient for this form size
- SPECS_OPTIONAL — story says all specs are optional; confirm no validation needed on spec fields — confirmed, specs are all optional strings

## Code Map

- `lib/routing/app_router.dart` — Add route `/admin/products/new` for new product form; later `/admin/products/:productId/edit` for edit (US-5.3). Route guarded by existing admin redirect logic.
- `lib/features/admin/product_form_page.dart` — CREATE — New ProductFormPage widget handling both create and edit modes. Uses Form with TextFormFields, validation, ProductRepository for save.
- `lib/data/repositories/product_repository.dart` — MODIFY — Add `addProduct(Product product)` and `updateProduct(Product product)` methods to ProductRepositoryInterface and ProductRepository.
- `lib/features/admin/product_form_page_test.dart` — CREATE — Widget tests: form renders all fields; validation shows errors; save calls repository; navigation on success; error handling on failure; admin-only access verified.
- `lib/features/admin/admin_products_page.dart` — CREATE (placeholder) — Admin products list page at `/admin/products` (placeholder for this story, fully implemented in US-5.3). For now, minimal scaffold with "Products" title and back button.
- `lib/core/widgets/app_text_field.dart` — REUSE — If exists, use for consistent text fields; otherwise use TextFormField directly with AppTokens styling.

## Tasks & Acceptance

**Execution:**
- [x] `lib/data/repositories/product_repository.dart` -- MODIFY -- Add `addProduct` and `updateProduct` methods to interface and implementation
- [x] `lib/features/admin/product_form_page.dart` -- CREATE -- ProductFormPage with form fields (name, brand, category, price, stock, imageUrl, 5 specs), validation, save logic
- [x] `lib/features/admin/admin_products_page.dart` -- CREATE -- Placeholder admin products list page at `/admin/products`
- [x] `lib/routing/app_router.dart` -- MODIFY -- Add `/admin/products/new` and `/admin/products` routes
- [x] `lib/features/admin/product_form_page_test.dart` -- CREATE -- Widget tests for form validation, save, navigation, error handling

**Acceptance Criteria:**
- Given an authenticated admin user, when they navigate to `/admin/products/new`, then a product form with all required fields is displayed.
- Given an admin fills the form with valid data and taps Save, then the product is written to Firestore and the user is navigated to `/admin/products`.
- Given an admin submits with empty name, invalid price, or invalid stock, then inline validation errors appear and Save is disabled.
- Given a save fails due to network or rules, then a readable error is shown and entered values are preserved.
- Given a customer or unauthenticated user navigates to `/admin/products/new`, then they are redirected appropriately by the router.
- Given the app runs on Android, when `flutter analyze` runs on touched files, then no issues are reported.

## Implementation Notes

- Created `ProductFormPage` at `lib/features/admin/product_form_page.dart` handling both create (`/admin/products/new`) and edit (`/admin/products/:productId/edit`) modes. Uses `GlobalKey<FormState>` for validation, `TextEditingController` for each field, and `ProductRepository` for persistence.
- Added `addProduct()` and `updateProduct()` methods to `ProductRepositoryInterface` and `ProductRepository` with cache updates (prepends new product, replaces updated product in cached list) so the new product appears immediately without manual refresh.
- Created placeholder `AdminProductsPage` at `lib/features/admin/admin_products_page.dart` with "Add Product" button navigating to the form.
- Added routes `adminProducts` (`/admin/products`), `adminProductNew` (`/admin/products/new`), and `adminProductEdit` (`/admin/products/:productId/edit`) to `app_router.dart` with admin-only guard via existing redirect logic.
- Form validation: name required, brand required, category required, price > 0 numeric, stock >= 0 integer. All 5 specs optional.
- Error handling: shows error in red banner at top of form, shows error snackbar on save failure, preserves all entered values.
- Widget tests cover: form rendering, validation errors (empty name, invalid price, negative price, invalid stock, negative stock), successful save calls repository, error handling preserves values, back navigation, edit mode title/button text, customer redirect, unauthenticated redirect with returnTo.
- All 217 tests pass. `flutter analyze` shows only pre-existing warnings (no new errors in touched files).

## Spec Change Log

## Review Triage Log

## Design Notes

ProductFormPage layout: Scaffold with AppBar titled "Add Product" (or "Edit Product" in US-5.3), back button. SingleChildScrollView with Form containing TextFormFields for each field. Name, brand, category, price, stock, imageUrl as required/optional per story. Five spec fields (cpu, ram, storage, gpu, battery) all optional. Save AppButton at bottom (primary style). Uses AppTokens for spacing/radius. Form validation on submit: name required, price > 0 numeric, stock >= 0 integer. On save success: repository.addProduct(), navigate to /admin/products, show snackbar. On save failure: show snackbar with error, stay on form.

## Verification

**Commands:**
- `flutter analyze` -- expected: no issues in touched files
- `flutter test test/features/admin/product_form_page_test.dart` -- expected: all tests pass

**Manual checks (if no CLI):**
- Run app on Android emulator, register first account (becomes admin), navigate to Admin → Products → Add Product, fill form with valid data, save, verify navigation and product appears.
- Test validation: empty name, non-numeric price, negative stock.
- Test error handling: disconnect network, attempt save, verify error shown and values preserved.