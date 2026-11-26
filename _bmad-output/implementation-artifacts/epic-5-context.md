# Epic 5 Context: Admin

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 5 delivers the complete admin interface for the computer shop app. The first registered user automatically becomes admin via the bootstrap mechanism (Epic 1). This epic provides that admin with a way to manage the product catalog (CRUD), seed realistic demo data, view and filter all orders, and advance orders through their lifecycle (pending → shipped → delivered, or pending → cancelled). All admin actions are guarded by Firestore security rules — the Flutter UI hides admin entry points for non-admins, but the rules are the actual authorization boundary.

## Stories

- Story 5.1: Admin entry — visible app bar/drawer entry for admins only, leading to a home screen with three actions
- Story 5.2: Add a product — form with name, brand, category, price, stock, image URL, and five optional specs
- Story 5.3: Edit and delete a product — pre-filled edit form, confirmation dialog for delete, orders unaffected
- Story 5.4: Seed demo products — one button, idempotent, 20–30 realistic products with specs and images
- Story 5.5: Order queue — list all orders newest first, filter by status, customer email visible
- Story 5.6: Change order status — forward-only transitions (pending→shipped→delivered, pending→cancelled), delivered is terminal

## Requirements & Constraints

- Admin features are only accessible to users with `role == 'admin'` in their `users/{uid}` document
- First account becomes admin via bootstrap document create (D2); subsequent accounts are customers
- Authorization enforced in Firestore security rules (D3); UI hiding is UX only
- Seed data is a button in the admin panel, not a script (D6)
- Every screen has empty, loading, and error states (D8)
- Placeholder Firebase config ships with the app (D7); no config provisioning in these stories
- Product specs are five fixed fields: CPU, RAM, storage, GPU, battery (D4)
- Order items carry price snapshots (D5); product changes don't affect history
- Admin routes require authentication; guests redirected to login then returned (D9)

## Technical Decisions

- **State**: `provider` + `ChangeNotifier` for all admin controllers
- **Navigation**: `go_router` with declarative redirects for admin guards
- **Data**: `cloud_firestore` for products and orders; admin writes go directly to Firestore
- **Auth**: `firebase_auth` email/password; role stored in `users/{uid}` document
- **UI**: Material 3, single seed colour, elevation ≤ 1, no gradients, system font
- **Design tokens**: `app_theme.dart` (colours, typography, shapes) and `app_tokens.dart` (spacing, radius, elevation)
- **Shared widgets**: `AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`
- **Project structure**: `lib/features/admin/` contains `admin_home`, `product_form_page`, `admin_orders_page`
- **Security rules**: `isAdmin()` function reads role from `users/{uid}` via `get()`; product write and order update require admin
- **Build order**: Slice 5 (Admin) can be built in parallel with slices 2–4 after slice 1 lands

## UX & Interaction Patterns

- Admin entry in app bar or drawer, visible only for admins (US-1.5)
- Admin home is a simple screen with three primary action buttons
- Product form uses inline validation for price/stock (numbers only)
- Delete actions require confirmation dialog naming the product
- Seed button shows confirmation, then progress/result ("18 added, 6 skipped")
- Order queue: newest first, filter by status chips, loading/empty/error states
- Status changes: dropdown or action menu with only valid forward transitions
- All screens follow the flat visual language: radius 12 (controls), 16 (cards); spacing 4/8/12/16/24

## Cross-Story Dependencies

- **Story 5.1 (Admin Entry)** is the prerequisite for all other stories in this epic — provides the route guard and entry point
- **Stories 5.2 & 5.3 (Product CRUD)** share the same form page and product repository
- **Story 5.4 (Seed)** uses the same product repository and data model as 5.2/5.3
- **Stories 5.5 & 5.6 (Order Queue & Status)** share the order repository and admin_orders_page
- **Epic 1 (Foundation)** must be complete: AuthController with role, router with guards, AppUser model
- **Epic 4 (Cart & Orders)** provides the order data model and repository that admin reads
- Firestore security rules must be deployed for admin writes to work (Epic 6, but rules sketch exists in architecture)