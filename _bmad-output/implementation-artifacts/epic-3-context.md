# Epic 3 Context: Product & Compare

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 3 delivers the product detail page and the side-by-side comparison feature — the core differentiation of this app. Shoppers can view a full spec sheet (CPU, RAM, storage, GPU, battery) for any product and place two machines next to each other with differing rows visually emphasized. This turns the catalog from a photo grid into a specification-driven decision tool, directly addressing the problem that "no single place lets them see what they are actually choosing between."

## Stories

- Story 3.1: Product detail
- Story 3.2: Compare two products

## Requirements & Constraints

- Product detail shows: image, name, brand, price, stock, and five-row spec sheet (CPU, RAM, storage, GPU, battery).
- Missing specs render as `—` — never an empty row or "null".
- Primary CTA on detail: add to cart. Secondary CTA: start comparison.
- Comparison holds at most two products; same product cannot be selected twice.
- Compare screen aligns five rows row-by-row; differing values are visually emphasized.
- Either product in comparison can be replaced or cleared.
- Comparison reachable from catalog and from product detail.
- Back navigation from detail returns to catalog with search and sort intact.
- All screens have empty, loading, and error states from first draft.
- Visitors browse without an account — product detail and comparison are public (catalog, search, detail, compare all readable without auth per security rules).
- Cart works for guests too (local only).

## Technical Decisions

- **Fixed five-row schema** (D4): CPU, RAM, storage, GPU, battery — no dynamic attributes. Missing specs are nullable strings in Firestore; render as `—`.
- **Data model**: `products/{productId}` includes `specs: { cpu, ram, storage, gpu, battery }` as strings, may be null.
- **State management**: `provider` + `ChangeNotifier` (consistent with Slices 1–2).
- **Navigation**: `go_router` — detail and compare are public routes; no auth guard needed.
- **Image handling**: Network URLs with fallback tile showing product's initial (never a broken-image icon).
- **Price formatting**: Reuse `formatPriceTND` from `lib/core/utils/formatters.dart`.
- **Theme tokens**: Reuse `AppTokens` (spacing, radius, elevation) and shared widgets (`PriceTag`, `AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `SkeletonProductCard`).

## UX & Interaction Patterns

- **Flat visual language**: Material 3, single seed colour, no gradients, elevation ≤ 1, radius tokens 12 (controls) / 16 (cards).
- **Detail page**: Spec sheet reads like a technical datasheet — clean, scannable rows.
- **Comparison**: Side-by-side layout (landscape-friendly), aligned rows, visual emphasis on differences (e.g., highlight color or weight).
- **Selection flow**: From catalog or detail, user picks first product → "Compare" → picks second product → compare screen. At most two; selecting a third replaces one.
- **Deep linking**: Comparison and detail reachable via routes; back navigation preserves catalog state (search query, sort mode).

## Cross-Story Dependencies

- **Depends on Epic 2 (Catalog)**: Product list, search, and price sort must work — detail and compare are entered from the catalog grid.
- **Depends on Epic 1 (Auth/Foundation)**: Theme tokens, shared widgets, routing, and public route access (no auth guard on detail/compare).
- **Enables Epic 4 (Cart & Orders)**: Detail page's primary CTA is "Add to cart" — requires cart controller and persistence from Epic 4.
- **Story 3.2 depends on 3.1**: Compare screen reuses the same five-row spec layout and product data; detail page provides the "start comparison" entry point.
- **Security rules**: `products` read is public (allow read: if true) — already defined in architecture.