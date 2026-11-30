# Epic 4 Context: Cart & Orders

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Epic 4 delivers the complete purchase flow: a local cart that survives restarts, a checkout that writes a price-snapshotted order to Firestore, order history for the signed-in user, and a local notification confirming the order. This epic turns the catalog from a browse-only experience into a functioning shop. The cart works for guests (local-only, no auth required), but placing an order requires authentication — guests are redirected to login and returned to checkout. Orders are visible only to their owner (or admins via the admin panel in Epic 5).

## Stories

- Story 4.1: Add to cart
- Story 4.2: Cart screen
- Story 4.3: Cart persistence
- Story 4.4: Place an order
- Story 4.5: Order history
- Story 4.6: Local notification on confirmation

## Requirements & Constraints

- Cart is entirely local (`shared_preferences` JSON); no Firestore sync for cart items.
- Adding an existing product increments quantity; quantity capped at product's stock (UI courtesy only — stock is display-only, not reserved).
- Cart persists across app restarts; corrupt or stale stored JSON is discarded silently.
- Cart is cleared on logout (prevents cross-user basket inheritance on shared devices).
- Checkout requires an authenticated user; guests are sent to login with return-to-intent.
- Order document: `userId`, `userEmail`, item snapshots (`productId`, `name`, `price`, `qty`), `total`, `status: 'pending'`, timestamps.
- Prices are snapshotted from the cart at write time, not re-read from products.
- Order history lists only the signed-in user's orders, newest first; tapping shows line items with snapshot prices.
- Customers cannot read another user's orders (enforced by security rules, not just UI).
- Android 13+ `POST_NOTIFICATIONS` runtime permission requested at the right moment; denial degrades silently.
- Local notification fires only on successful order write; content names the order total and taps to order history.
- No FCM dependency, no server key — uses `flutter_local_notifications`.
- Every screen implements empty, loading, and error states from the first draft.

## Technical Decisions

- **D1 (Cart local, orders remote):** Cart = `ChangeNotifier` + `shared_preferences` JSON. Orders are Firestore documents. Never sync cart to Firestore.
- **D5 (Price snapshots):** Order items carry `price` from the cart at order time. Product price changes after an order must not affect history.
- **D9 (Guest access):** Catalog, search, detail, compare, and cart are public. Only checkout, order history, and admin routes require auth.
- **State:** `provider` + `ChangeNotifier` for cart controller. Cart loads from `shared_preferences` on app start.
- **Navigation:** `go_router` with redirect logic — unauthenticated users hitting checkout/order-history go to login with `extra` or query param for return route.
- **Data models:**
  - `orders/{orderId}`: `userId`, `userEmail`, `items[{productId, name, price, qty}]`, `total`, `status`, `createdAt`, `updatedAt`
  - Cart persisted as JSON in `shared_preferences` with product snapshots (id, name, price, imageUrl, stock, qty)
- **Security rules for orders:**
  - Create: signed in, `userId == auth.uid`, `status == 'pending'`
  - Read: admin OR (signed in AND `resource.data.userId == auth.uid`)
  - Update: admin only
  - Delete: never

## UX & Interaction Patterns

- Cart badge count in app bar updates immediately on add/remove.
- Add-to-cart available from product card (catalog) and detail page; shows confirmation feedback.
- Cart screen: each line shows name, unit price, quantity controls (±), line total. Decrement to zero removes line without confirmation. Remove action per line. Order total updates live.
- Empty cart: empty state with "browse products" action. Checkout disabled when empty.
- Checkout screen: order summary, place order button. On success → confirmation screen, cart cleared, notification fired. On failure → readable error, cart preserved, retry offered.
- Order history: list with date, total, item count, status chip. Tap → detail with line items and snapshot prices. Empty state points to catalog.
- Notification: requested at order time (Android 13+), content includes total, tap opens order history.

## Cross-Story Dependencies

- **4.1 → 4.2 → 4.3:** Add-to-cart feeds the cart controller; cart screen displays it; persistence saves/restores it.
- **4.3 → 4.4:** Checkout reads from the persisted cart (or in-memory controller).
- **4.4 → 4.5:** Order write creates the history entry.
- **4.4 → 4.6:** Successful order write triggers the local notification.
- **Depends on Epic 1 (Auth):** Login/logout/session persistence, auth-guarded routing, first-account admin bootstrap.
- **Depends on Epic 2 (Catalog):** Product reads (name, price, stock, image) for cart display and order snapshots.
- **Depends on Epic 5 (Admin):** Admin order queue and status changes (Epic 5 stories 5.5, 5.6) operate on orders created here.