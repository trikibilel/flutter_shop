# Architecture — Computer Shop App

Status: locked for tonight's build · 2026-11-21 · Flutter 3.47.5 / Dart 3.13.4

The contract between the two developers. If a decision here is wrong, change it here first, then in code — not the other way round.

## Stack

| Concern | Choice | Why |
|---|---|---|
| UI | Flutter, Material 3, Android-first | One codebase, the assignment's platform |
| State | `provider` + `ChangeNotifier` | Two devs, one night. Riverpod/Bloc buy nothing here |
| Navigation | `go_router` | Declarative redirect for auth/admin guards, no nested-Navigator pain |
| Auth | `firebase_auth` (email/password) | Accounts without hand-rolled security |
| Data | `cloud_firestore` | Admin writes must reach shoppers |
| Local persistence | `shared_preferences` (cart JSON) | Cart survives restarts, no server write storm |
| Notifications | `flutter_local_notifications` | Demo-visible confirmation, no FCM setup |
| Formatting | `intl` | Price and date formatting |

No `google_fonts` — runtime font downloads fail offline and slow the first frame. System font with a tight type scale carries the flat look.

## Decisions

- **D1 — Cart is local, orders are remote.** Cart = `ChangeNotifier` + `shared_preferences`. An order is a Firestore document. Never sync cart items to Firestore.
- **D2 — First account is admin, decided by a bootstrap document.** On signup the client attempts `create` on `config/bootstrap` with `{adminUid: uid}`. Create succeeds exactly once; the winner's user document is written with `role: 'admin'`. Everyone else gets `role: 'customer'`. Fails closed — a network error makes a customer, never an admin. Manual promotion stays possible in the console.
- **D3 — Authorization lives in security rules, not in Flutter.** The client hides admin UI for UX; the rules are what actually deny. `role` is read from `users/{uid}` inside the rules with `get()`.
- **D4 — Comparison is five fixed rows.** CPU, RAM, storage, GPU, battery. No dynamic attribute schema. Missing spec renders as `—`.
- **D5 — Order items carry a price snapshot.** Product prices can change after an order; history must not.
- **D6 — Seed data is a button in the admin panel**, not a script and not an empty catalog. An empty catalog makes every screen look broken.
- **D7 — Placeholder Firebase config is committed.** `lib/firebase_options.dart` and `android/app/google-services.json` ship with dummy values so the project compiles; replacing them is one documented step.
- **D8 — Every screen has empty, loading, and error states** from the first draft. Retrofitting them is what makes a project look unfinished.
- **D9 — Visitors browse without an account.** The catalog, search, product detail and comparison are public, matching `products` read access in the rules. The cart is local, so it works for a guest too. Only checkout, order history and admin routes require a session; a guest hitting one is sent to login and returned to the intended route afterwards. Registration is an upgrade, not a gate.

## Data model

```
products/{productId}
  name, brand, category, price (num), imageUrl, stock (int),
  specs: { cpu, ram, storage, gpu, battery }   // strings, may be null
  createdAt (Timestamp)

orders/{orderId}
  userId, userEmail,
  items: [{ productId, name, price, qty }],
  total (num), status ('pending' | 'shipped' | 'delivered' | 'cancelled'),
  createdAt, updatedAt (Timestamp)

users/{uid}
  email, name, role ('admin' | 'customer'), createdAt

config/bootstrap
  adminUid, createdAt        // exactly one document, create-only
```

## Security rules (sketch — final version in `firestore.rules`)

```
function isSignedIn() { return request.auth != null; }
function isAdmin() {
  return isSignedIn() &&
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
}

match /config/bootstrap/{doc} {
  allow create: if isSignedIn() && request.resource.data.adminUid == request.auth.uid;
  allow read, update, delete: if false;   // write-once, read-never
}

match /users/{uid} {
  allow read:   if isSignedIn() && request.auth.uid == uid;
  allow create: if isSignedIn() && request.auth.uid == uid && (
                  request.resource.data.role == 'customer' ||
                  (request.resource.data.role == 'admin' &&
                   get(/databases/$(database)/documents/config/bootstrap).data.adminUid == uid));
  allow update: if isAdmin();
}

match /products/{id} {
  allow read:  if true;
  allow write: if isAdmin();
}

match /orders/{id} {
  allow create: if isSignedIn()
                && request.resource.data.userId == request.auth.uid
                && request.resource.data.status == 'pending';
  allow read:   if isAdmin() || (isSignedIn() && resource.data.userId == request.auth.uid);
  allow update: if isAdmin();
  allow delete: if false;
}
```

## Project structure

```
lib/
  main.dart                     // init Firebase, local notifications, runApp
  app.dart                      // MaterialApp.router + theme
  core/
    theme/app_theme.dart        // color tokens, type scale, shapes (flat, rounded)
    theme/app_tokens.dart       // spacing / radius / elevation constants
    widgets/                    // AppButton, EmptyState, ErrorState, LoadingView, PriceTag
    utils/formatters.dart       // currency, date
  data/
    models/{product,order,app_user}.dart
    repositories/{auth,product,order}_repository.dart
    seed/demo_products.dart
  features/
    auth/                       // login_page, register_page, auth_controller
    catalog/                    // catalog_page, catalog_controller, widgets/product_card
    product/                    // product_detail_page, compare_page
    cart/                       // cart_controller, cart_page
    checkout/                   // checkout_page
    orders/                     // orders_page, order_detail_page
    admin/                      // admin_home, product_form_page, admin_orders_page
  routing/app_router.dart
firestore.rules
```

## Build order — vertical slices

Each slice ends **runnable and committed**. If the night dies at slice 3, slices 1–3 still demo.

| # | Slice | Contains |
|---|---|---|
| 0 | Freeze | This document + brief |
| 1 | Skeleton | Theme tokens, router, Firebase init, models, auth (register/login/bootstrap admin), auth guard |
| 2 | Catalog | Firestore products, grid, search, price sort, empty/loading/error |
| 3 | Product | Detail page, spec sheet, five-row compare |
| 4 | Cart → Order | Cart controller + persistence, cart page, checkout, order write, history, local notification |
| 5 | Admin | Product CRUD, seed button, order queue, status change |
| 6 | Harden | Rules deploy notes, polish pass, README setup |

**Parallel point:** after slice 1 lands, slice 5 (admin) can be built alongside slices 2–4 — they share only the repositories.

## Setup step for the owner (documented in README)

1. Create the Firebase project, enable Email/Password auth and Firestore.
2. Run `flutterfire configure` in the project root (overwrites `lib/firebase_options.dart`).
3. Download `google-services.json` into `android/app/`.
4. Deploy `firestore.rules` (console or `firebase deploy --only firestore:rules`).
5. Register the first account — it becomes the admin.

## Risks

- **Images.** Network URLs from the seed data may rot. Every image widget needs a fallback tile with the product's initial.
- **Free tier.** Reads dominate: cache product list in a repository, avoid rebuilding streams on every keystroke (debounce search locally).
- **Empty Firestore.** Mitigated by D6 — seed from the admin panel before judging the UI.
