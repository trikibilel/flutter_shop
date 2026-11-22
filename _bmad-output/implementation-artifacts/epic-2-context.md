# Epic 2 Context: Catalog

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Deliver a browsable, searchable, sortable product catalog backed by Firestore — the shopper's entry point to the store. This epic matters because it's the first slice that consumes shared data (products), introduces repository caching patterns, and establishes the three-state (empty/loading/error) discipline every data screen must follow. When done, an unauthenticated visitor lands on a two-column grid showing real products with images, names, brands, prices, and stock indicators; they can search by name/brand and toggle price sort, and every state (empty, loading, error) is handled gracefully without re-querying Firestore on scroll or keystroke.

## Stories

- Story 2.1: Product grid
- Story 2.2: Search
- Story 2.3: Price sort

## Requirements & Constraints

- Android-first, Material 3, single seed colour (deep blue), elevation ≤ 1, no gradients, no colour literals outside theme tokens.
- Two-column grid; card shows image, name, brand, price, stock indicator.
- Broken/missing image → fallback tile with product's initial (never broken-image icon).
- Loading → skeleton cards, not a spinner over blank space.
- Empty collection → empty state with copy "store has no products yet" plus retry.
- Read error → error state with retry; app stays usable.
- Products read once into repository cache; scrolling does not re-query.
- Search: case-insensitive match on name and brand, filters cached list — no Firestore read per keystroke.
- Clear (×) button restores full list.
- "No results for query" is distinct from "catalogue is empty".
- Search composes with active sort.
- Price sort: toggle ascending/descending, active direction visible.
- Sort applies to filtered (searched) list.
- Sort survives navigation into product and back within session.
- Every data screen has empty, loading, error states from first draft (D8).
- Cart is local, orders remote (D1) — catalog is read-only for shoppers.
- Visitors browse without account (D9) — catalog, search, compare are public.
- Firebase config is placeholder; `flutterfire configure` replaces it (D7).
- Seed data is a button in admin panel, not a script (D6) — catalog may start empty.

## Technical Decisions

- **Stack:** Flutter 3.47.5 / Dart 3.13.4, Material 3. State: `provider` + `ChangeNotifier`. Navigation: `go_router`. Data: `cloud_firestore`. Local: `shared_preferences`. No `google_fonts`.
- **Layout:** `lib/app.dart` holds `MaterialApp.router` + theme; tokens/theme in `core/theme/`; shared widgets in `core/widgets/` (`AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`); catalog feature under `features/catalog/`; router at `routing/app_router.dart`; repositories under `data/repositories/`.
- **Data model:** `products/{productId}` with `name`, `brand`, `category`, `price` (num), `imageUrl`, `stock` (int), `specs: { cpu, ram, storage, gpu, battery }` (strings, may be null), `createdAt` (Timestamp).
- **Security rules:** `products/{id}` allow read: if true; allow write: if isAdmin(). Public read for catalog.
- **Repository caching:** Product list fetched once, cached in `ProductRepository`; search/sort operate on cached list in-memory.
- **Image handling:** Network URLs from seed data; every image widget needs fallback tile with product's initial.
- **Free tier reads:** Cache product list, avoid rebuilding streams on keystroke (debounce search locally).

## UX & Interaction Patterns

- Launch flows splash → auth decision → catalog (guest or signed-in) with no white flash.
- Forms validate inline; submit button enters disabled loading state while request in flight.
- Network failure surfaces error state with retry action; app stays usable.
- Visual language: flat, rounded (12 controls, 16 cards), spacing scale 4/8/12/16/24.
- Role is invisible to customers — no disabled/teaser admin controls; admins get visible "Admin" entry in app bar.
- Skeleton cards for loading, not spinners.
- Empty state: clear copy + retry action.
- Error state: human copy + retry.

## Cross-Story Dependencies

- Depends on Epic 1 (Skeleton): router, auth state, theme tokens, shared widgets (`AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`), Firebase init, `go_router` auth guards.
- Epic 2 stories are sequential: 2.1 (grid) establishes repository and UI; 2.2 (search) filters the cached list; 2.3 (sort) operates on filtered list.
- Epic 3 (Product & Compare) depends on 2.1: product detail and compare read from the same repository/cache.
- Epic 4 (Cart & Orders) depends on 2.1: add-to-cart from product card/detail.
- Epic 5 (Admin) can be built in parallel after Epic 1 — shares repositories but not UI.