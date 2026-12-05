---
status: draft
stepsCompleted: ["step-01-validate-prerequisites"]
inputDocuments:
  - _bmad-output/planning-artifacts/architecture.md
  - _bmad-output/planning-artifacts/user-stories.md
---

# flutter_shop - Epic Breakdown

## Overview

This document provides the complete epic and story breakdown for flutter_shop, decomposing the requirements from the PRD, UX Design if it exists, and Architecture requirements into implementable stories.

## Requirements Inventory

### Functional Requirements

FR1: Email/password authentication — register with validation, login, logout, session persistence across app restarts
FR2: First account admin bootstrap — first registered user automatically becomes admin via bootstrap document
FR3: Auth-guarded routing — guest browsing for catalog/search/compare/cart, protected routes for checkout/order history/admin with redirect after login
FR4: Product catalog — grid display with search and price sort, empty/loading/error states
FR5: Product detail — full spec sheet (CPU, RAM, storage, GPU, battery) with add-to-cart and compare CTAs
FR6: Product comparison — side-by-side comparison of two products with five aligned spec rows
FR7: Local cart — add/increment/remove items, quantity capped at stock, persists across restarts, cleared on logout
FR8: Place order — authenticated checkout writes order document with price snapshots, clears cart, fires notification
FR9: Order history — lists user's orders newest first with status, taps open detail with snapshot prices
FR10: Local notification — Android 13+ runtime permission, fires on successful order, taps open order history
FR11: Admin product CRUD — create/edit/delete products with validation, form with name/brand/category/price/stock/image URL/specs
FR12: Seed demo products — idempotent button creating 20-30 realistic products with specs and images
FR13: Admin order queue — list all orders newest first with filter by status, customer email visible
FR14: Change order status — forward-only transitions (pending→shipped→delivered, pending→cancelled), delivered terminal
FR15: Security rules finalised and deployable — Firestore rules matching architecture, denial cases verified
FR16: README setup — five-step setup documented with placeholder config explanation
FR17: State audit and polish — every data screen checked for three states, copy pass, tap targets ≥48dp, text scaling
FR18: Cheap tests — cart total, price formatter, empty cart widget test
FR19: Handle unknown routes gracefully — no AssertionError crash in production on unknown routes
FR20: Move order detail access control to router level — authorization check at router not just page level
FR21: Fix inconsistent push vs go for login navigation — standardize navigation method
FR22: Fix double navigation on login success — prevent duplicate navigation events
FR23: Fix admin redirect losing returnTo parameter — preserve intended destination after admin login
FR24: Standardize navigation patterns across all 15+ pages — consistent go_router usage
FR25: Add route guard tests for auth and admin routes — test coverage for routing guards
FR26: Implement proper deep link handling for protected routes — deep links work for guarded routes
FR27: Fix router redirect logic for guest vs authenticated flows — correct redirect behavior
FR28: Add navigation analytics/error boundary for routing issues — monitoring and error handling
FR29: Fix product detail page loading race condition — show loading until product found, not "not found" on deep links
FR30: Fix AuthController.signIn missing notifyListeners() on failure — button exits loading state after failed login
FR31: Add login/register success feedback (snackbar) before redirect — user sees confirmation
FR32: Ensure cart cleared on logout from AuthController — not dependent on UI layer
FR33: Fix router redirect: authenticated users on /login with returnTo → immediate redirect (no flash)
FR34: Add proper image loading states in product detail — skeleton → image/error, no flash
FR35: Disable "Add to cart" button when out of stock (not just visual) — prevent taps
FR36: Preserve sort mode across catalog → detail → back navigation
FR37: Add pull-to-refresh to catalog page
FR38: Add order confirmation dialog before placing — review step with totals
FR39: Ensure notification fires BEFORE clearing cart, show error if notification fails
FR40: Fix OrderDetailPage._fetchOrder to use getUserOrders for customers (not getAllOrders)
FR41: Debounce cart quantity buttons to prevent stock bypass on rapid taps
FR42: Remove redundant cart badge from Cart page AppBar
FR43: Handle single-product deep link in compare — show picker for empty slot automatically
FR44: Highlight spec differences when one value present, one missing in comparison
FR45: Show "Currently comparing: X" in product picker sheet
FR46: Reuse cached products in compare picker sheet (avoid re-subscribing to stream)
FR47: CRITICAL: Wire up admin order status dropdown to call updateOrderStatus — persist changes
FR48: Fetch single product in admin edit mode (not all products then filter)
FR49: Hide status dropdown for terminal statuses (delivered/cancelled) in order detail
FR50: Add real-time progress to seed demo (stream updates during seeding)
FR51: Fix _isAndroid13OrAbove to properly detect API level for notification permission
FR52: Handle notification tap navigation — open order detail from notification
FR53: Refactor router redirect into smaller testable functions
FR54: Replace try/catch control flow with firstWhereOrNull in product finders
FR55: Deduplicate AuthController.getCurrentUser / _fetchAndCacheAppUser logic
FR56: Add route guard tests for auth/admin routes (Epic 7)

### NonFunctional Requirements

NFR1: Android-first, Material 3, flat visual language with single seed colour
NFR2: No colour literals outside theme files (app_theme.dart, app_tokens.dart)
NFR3: Every screen has empty, loading, and error states from first draft
NFR4: flutter analyze reports no issues in touched files
NFR5: Runs on Android device or emulator
NFR6: System font only — no google_fonts runtime downloads
NFR7: Elevation ≤ 1, no gradients, corner radii 12 (controls) / 16 (cards)
NFR8: Authorization enforced in Firestore security rules, not Flutter UI
NFR9: Cart is local (shared_preferences), orders are remote (Firestore) — never sync cart to Firestore
NFR10: Placeholder Firebase config committed (lib/firebase_options.dart, android/app/google-services.json)
NFR11: Order items carry price snapshots — product changes don't affect history
NFR12: Forward-only order status transitions, delivered is terminal
NFR13: Spacing scale 4/8/12/16/24, no colour literals outside theme files
NFR14: First account bootstrap fails closed — network error makes customer, never admin
NFR15: Empty vs no-results are distinct states in catalog search

### Additional Requirements

- D1: Cart is local, orders are remote
- D2: First account is admin via bootstrap document create
- D3: Authorization lives in security rules, not in Flutter
- D4: Comparison is five fixed rows (CPU, RAM, storage, GPU, battery)
- D5: Order items carry price snapshot
- D6: Seed data is a button in the admin panel
- D7: Placeholder Firebase config is committed
- D8: Every screen has empty, loading, and error states
- D9: Visitors browse without an account
- Stack: Flutter 3.47.5 / Dart 3.13.4, provider + ChangeNotifier, go_router, firebase_auth, cloud_firestore, shared_preferences, flutter_local_notifications, intl
- Data models: products/{productId}, orders/{orderId}, users/{uid}, config/bootstrap
- Security rules sketch with isSignedIn() and isAdmin() functions
- Build order: Slice 1 (Foundation) → Slices 2-4 parallel with Slice 5 (Admin) → Slice 6 (Harden)
- Android 13+ POST_NOTIFICATIONS permission required in manifest and requested at runtime
- Images: network URLs from seed data may rot, fallback tile with product initial needed
- Free tier: reads dominate, cache product list, debounce search locally
- Empty Firestore mitigated by seed button

### UX Design Requirements

UX-DR1: Flat visual language — single seed colour (deep blue 0xFF1E3A8A), elevation ≤ 1, no gradients
UX-DR2: System font with tuned type scale — no custom fonts
UX-DR3: Design tokens — spacing 4/8/12/16/24, radii 12/16, elevation 0/1
UX-DR4: Shared widget library — AppButton (primary/secondary/outline/text, loading, full-width, icon), EmptyState, ErrorState, LoadingView, PriceTag/CompactPriceTag
UX-DR5: Launch screen — splash on theme surface, no white flash, app label "Computer Shop"
UX-DR6: Three-state pattern — every data screen implements empty, loading, error states
UX-DR7: Accessibility — semantic labels on buttons, proper contrast, text scales at 1.3× without overflow
UX-DR8: Tap targets ≥ 48dp
UX-DR9: Inline form validation with specific error messages
UX-DR10: Loading states on buttons during network requests
UX-DR11: Error states with retry actions, app stays usable
UX-DR12: Role visibility — admin entry only visible to admins, no teaser controls for customers
UX-DR13: Confirmation dialogs for destructive actions (delete)
UX-DR14: Progress/result feedback for async operations (seed button shows "18 added, 6 skipped")

### FR Coverage Map

FR1: Epic 1 - Email/password authentication
FR2: Epic 1 - First account admin bootstrap
FR3: Epic 1 - Auth-guarded routing
FR4: Epic 2 - Product catalog
FR5: Epic 3 - Product detail
FR6: Epic 3 - Product comparison
FR7: Epic 4 - Local cart
FR8: Epic 4 - Place order
FR9: Epic 4 - Order history
FR10: Epic 4 - Local notification
FR11: Epic 5 - Admin product CRUD
FR12: Epic 5 - Seed demo products
FR13: Epic 5 - Admin order queue
FR14: Epic 5 - Change order status
FR15: Epic 6 - Security rules
FR16: Epic 6 - README setup
FR17: Epic 6 - State audit and polish
FR18: Epic 6 - Cheap tests
FR19: Epic 7 - Handle unknown routes gracefully
FR20: Epic 7 - Move order detail access control to router level
FR21: Epic 7 - Fix inconsistent push vs go for login navigation
FR22: Epic 7 - Fix double navigation on login success
FR23: Epic 7 - Fix admin redirect losing returnTo parameter
FR24: Epic 7 - Standardize navigation patterns
FR25: Epic 7 - Add route guard tests
FR26: Epic 7 - Implement proper deep link handling
FR27: Epic 7 - Fix router redirect logic
FR28: Epic 7 - Add navigation analytics/error boundary
FR29: Epic 3 - Fix product detail loading race condition
FR30: Epic 1 - Fix AuthController notifyListeners on login failure
FR31: Epic 1 - Add login/register success feedback
FR32: Epic 1 - Ensure cart cleared on logout from AuthController
FR33: Epic 7 - Fix router redirect flash on authenticated login
FR34: Epic 3 - Add proper image loading states in product detail
FR35: Epic 3 - Disable add-to-cart when out of stock
FR36: Epic 2 - Preserve sort mode across navigation
FR37: Epic 2 - Add pull-to-refresh to catalog
FR38: Epic 4 - Add order confirmation dialog before placing
FR39: Epic 4 - Ensure notification fires before clearing cart
FR40: Epic 4 - Fix OrderDetailPage fetch for customers
FR41: Epic 4 - Debounce cart quantity buttons
FR42: Epic 4 - Remove redundant cart badge from Cart page
FR43: Epic 3 - Handle single-product deep link in compare
FR44: Epic 3 - Highlight differences when one spec missing
FR45: Epic 3 - Show current product in compare picker
FR46: Epic 3 - Reuse cached products in compare picker
FR47: Epic 5 - Wire up admin order status dropdown
FR48: Epic 5 - Fetch single product in admin edit mode
FR49: Epic 5 - Hide status dropdown for terminal statuses
FR50: Epic 5 - Add real-time progress to seed demo
FR51: Epic 4 - Fix Android 13+ detection for notifications
FR52: Epic 4 - Handle notification tap navigation
FR53: Epic 7 - Refactor router redirect into testable functions
FR54: Epic 3 - Replace try/catch with firstWhereOrNull
FR55: Epic 1 - Deduplicate AuthController user fetch logic
FR56: Epic 7 - Add route guard tests for auth/admin routes

## Epic List

### Epic 1: Foundation & Identity
Users can register, login, stay signed in, and the first account becomes admin. Auth-guarded routing allows guest browsing while protecting checkout, orders, and admin areas.
**FRs covered:** FR1, FR2, FR3, FR30, FR31, FR32, FR55

### Epic 2: Catalog
Shoppers can browse products in a grid, search by name/brand, and sort by price with proper empty/loading/error states.
**FRs covered:** FR4, FR36, FR37

### Epic 3: Product & Compare
Shoppers view full spec sheets and compare two products side-by-side with aligned spec rows.
**FRs covered:** FR5, FR6, FR29, FR34, FR35, FR43, FR44, FR45, FR46, FR54

### Epic 4: Cart & Orders
Shoppers manage a local cart that persists, place orders with price snapshots, view history, and get local notifications.
**FRs covered:** FR7, FR8, FR9, FR10, FR38, FR39, FR40, FR41, FR42, FR51, FR52

### Epic 5: Admin
Admins manage products (CRUD), seed demo data, view all orders, and advance order status through forward-only transitions.
**FRs covered:** FR11, FR12, FR13, FR14, FR47, FR48, FR49, FR50

### Epic 6: Hardening
Security rules finalised and deployed, README setup documented, state audit completed, cheap tests added.
**FRs covered:** FR15, FR16, FR17, FR18

### Epic 7: Routing & Navigation Hardening
All routing issues resolved: unknown routes handled gracefully, authorization at router level, consistent navigation patterns, proper deep link handling, route guard tests, and navigation error monitoring.
**FRs covered:** FR19, FR20, FR21, FR22, FR23, FR24, FR25, FR26, FR27, FR28, FR33, FR53, FR56