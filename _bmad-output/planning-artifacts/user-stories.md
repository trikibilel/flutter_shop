# User Stories — Computer Shop App

Source: `briefs/brief-flutter_shop-2026-11-21/brief.md` + `architecture.md`
Author: Mary (Business Analyst) · 2026-11-21 · Status: ready to implement

Every story traces to a scope line in the brief or a decision in the architecture. Nothing here invents a feature.

**Story ID convention:** `US-<epic>.<n>`. Epics match the architecture's build slices, so an epic finishing = a runnable slice.

---

## Definition of Done (applies to all stories)

- Runs on an Android device or emulator — not just compiles.
- `flutter analyze` reports no issues in touched files.
- Any screen that reads data has **empty**, **loading**, and **error** states.
- Committed with the story ID in the message.

---

## Epic 1: Foundation & Identity *(Slice 1)*

### Story 1.1: App shell and design tokens
**ID:** US-1.1

**As a** developer, **I want** one themed shell, **so that** every screen shares the flat visual language without per-screen styling.

- Material 3, single seed colour, no gradients, elevation ≤ 1.
- Radius tokens: 12 (controls), 16 (cards). Spacing tokens: 4/8/12/16/24.
- Shared widgets exist: `AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`.
- No colour literal appears outside `app_theme.dart` / `app_tokens.dart`.
- App launches to a splash → auth decision, no white flash.

### Story 1.2: Register with email and password
**ID:** US-1.2

**As a** new shopper, **I want** to create an account, **so that** I can order and see my history.

- Given an invalid email, when I submit, then an inline error appears and no request is sent.
- Given a password under 6 characters or a mismatched confirmation, when I submit, then the form blocks with a specific message.
- Given a valid form, when I submit, then a loading state shows and the button is disabled.
- Given a duplicate email, when Firebase rejects, then I see "That email is already registered" — not a raw error code.
- Given success, then I land on the catalog as an authenticated user.

### Story 1.3: Login, logout, and session persistence
**ID:** US-1.3

**As a** returning shopper, **I want** to stay signed in, **so that** I don't re-authenticate every launch.

- Given valid credentials, then I reach the catalog.
- Given wrong credentials, then one readable message (no distinction between "no such user" and "wrong password").
- Given a signed-in user who kills and relaunches the app, then they are still signed in.
- Given logout, then the session ends, the cart is cleared, and I land on the catalog as a guest.
- Given a network failure, then the error state offers retry.

### Story 1.4: First registered account becomes admin
**ID:** US-1.4

**As the** store owner, **I want** the first account to be the admin, **so that** I can manage the catalog without console surgery.

- Given no `config/bootstrap` document exists, when I register, then the client creates it with my uid and my `users/{uid}` document is written with `role: 'admin'`.
- Given the bootstrap document already exists, when I register, then my role is `'customer'` and no admin UI is reachable.
- Given the bootstrap create fails (network or rules), then I become a customer — the failure mode is never "accidental admin".
- Given a customer account, when it attempts to write a product directly, then Firestore rejects it (verified, not assumed).
- Given the console, then promoting any user by editing `role` still works.

### Story 1.5: Auth-guarded routing
**ID:** US-1.5

**As a** visitor, **I want** to browse without an account, **so that** I can see the shop before deciding to register.

- Unauthenticated → catalog as a guest. Browsing, search, compare and the local cart are open.
- Guest navigating to a guarded route (checkout, order history, admin) → login, then returned to the intended route after signing in.
- Customer: no admin entry point visible anywhere.
- Customer navigating to an admin route by deep link → redirected, not crashed.
- Admin sees an "Admin" entry in the app bar or drawer.

---

## Epic 2: Catalog *(Slice 2)*

### Story 2.1: Product grid
**ID:** US-2.1

**As a** shopper, **I want** to see the catalogue, **so that** I know what's for sale.

- Two-column grid; card shows image, name, brand, price, and a stock indicator.
- Broken or missing image → fallback tile with the product's initial (never a broken-image icon).
- Loading → skeleton cards, not a spinner over blank space.
- Empty collection → empty state with copy that says the store has no products yet, plus a retry.
- Read error → error state with retry; the app stays usable.
- Products are read once into a repository cache; scrolling does not re-query.

### Story 2.2: Search
**ID:** US-2.2

**As a** shopper, **I want** to search by name or brand, **so that** I can find a specific machine.

- Case-insensitive match on name and brand, filtering the cached list — no Firestore read per keystroke.
- Clear (×) button restores the full list.
- "No results for *query*" is a distinct state from "catalogue is empty".
- Search composes with the active sort.

### Story 2.3: Price sort
**ID:** US-2.3

**As a** shopper, **I want** to sort by price, **so that** I can shop my budget.

- Toggle: price ascending / descending, with the active direction visible.
- Applies to the filtered (searched) list.
- Survives navigation into a product and back within the session.

---

## Epic 3: Product & Compare *(Slice 3)*

### Story 3.1: Product detail
**ID:** US-3.1

**As a** shopper, **I want** the full spec sheet, **so that** I can judge the machine.

- Shows image, name, brand, price, stock, and a five-row spec sheet: CPU, RAM, storage, GPU, battery.
- A missing spec renders `—`, never an empty row or "null".
- Primary CTA adds to cart; secondary CTA starts a comparison.
- Back navigation returns to the catalog with search and sort intact.

### Story 3.2: Compare two products
**ID:** US-3.2

**As a** shopper, **I want** two machines side by side, **so that** I can choose on hardware rather than vibes.

- Selection holds at most two products; the same product cannot be selected twice.
- Compare screen shows both products with the five rows aligned row-by-row.
- Rows where the two values differ are visually emphasised.
- Either product can be replaced or cleared from the comparison.
- Reachable from the catalog and from a product detail.

---

## Epic 4: Cart & Orders *(Slice 4)*

### Story 4.1: Add to cart
**ID:** US-4.1

**As a** shopper, **I want** to add a product, **so that** I can buy it later in the session.

- Available from the product card and the detail page.
- Adding an existing product increments quantity rather than duplicating the line.
- Quantity is capped at the product's stock.
- Confirmation feedback appears; the cart badge count updates.

### Story 4.2: Cart screen
**ID:** US-4.2

**As a** shopper, **I want** to review and adjust my cart, **so that** I don't order the wrong thing.

- Each line shows name, unit price, quantity controls, line total.
- Quantity decrement to zero removes the line, with no confirmation prompt.
- Remove action available per line.
- Order total updates immediately.
- Empty cart → empty state with a "browse products" action.
- Checkout is disabled when the cart is empty.

### Story 4.3: Cart persistence
**ID:** US-4.3

**As a** shopper, **I want** my cart to survive a restart, **so that** I don't lose my basket.

- Cart is serialised to `shared_preferences` and restored on launch.
- Restored lines whose product no longer exists are dropped silently, and the total recalculates.
- Corrupt stored JSON is discarded and the app starts with an empty cart — never a crash.
- Cart is cleared on logout.

### Story 4.4: Place an order
**ID:** US-4.4

**As a** shopper, **I want** to place my order, **so that** the store receives it.

- Requires an authenticated user; a guest is sent to login and returned to checkout once signed in.
- Writes one `orders` document: `userId`, `userEmail`, item snapshots (`productId`, `name`, `price`, `qty`), `total`, `status: 'pending'`, timestamps.
- Prices are snapshotted from the cart, not re-read at write time.
- Success → confirmation screen, cart cleared, notification fired.
- Failure → readable error, cart preserved, retry offered. No half-written order.

### Story 4.5: Order history
**ID:** US-4.5

**As a** shopper, **I want** my past orders, **so that** I can check what I bought and its status.

- Lists only the signed-in user's orders, newest first.
- Each entry shows date, total, item count, and a status chip.
- Tapping opens the order with its line items and snapshot prices.
- No orders → empty state pointing at the catalog.
- A customer cannot read another user's order (verified against rules).

### Story 4.6: Local notification on confirmation
**ID:** US-4.6

**As a** shopper, **I want** a notification when the order is placed, **so that** I have visible proof it went through.

- Android 13+ runtime permission is requested at the right moment; denial degrades silently.
- Notification fires on successful order write only.
- Content names the order total; tapping opens order history.
- No FCM dependency, no server key.

---

## Epic 5: Admin *(Slice 5)*

### Story 5.1: Admin entry
**ID:** US-5.1

**As an** admin, **I want** a clear way in, **so that** I can manage the store from my phone.

- Visible only when `role == 'admin'`.
- Leads to a home with three actions: products, orders, seed demo data.

### Story 5.2: Add a product
**ID:** US-5.2

**As an** admin, **I want** to add a product, **so that** it appears in the shop.

- Fields: name, brand, category, price, stock, image URL, and the five specs (all optional).
- Price and stock accept numbers only, with inline validation.
- Save writes to `products` and returns to the list; the new product appears without a manual refresh.
- Save failure shows a readable error and keeps the entered values.

### Story 5.3: Edit and delete a product
**ID:** US-5.3

**As an** admin, **I want** to correct or remove a product, **so that** the catalogue stays truthful.

- Edit opens the same form pre-filled; save updates in place.
- Delete requires a confirmation dialog naming the product.
- Deleted product disappears from the shopper catalog on next load.
- Deleting a product does not corrupt existing orders (line snapshots survive).

### Story 5.4: Seed demo products
**ID:** US-5.4

**As an** admin, **I want** to load sample data, **so that** the app never looks broken while I build.

- One button, one confirmation, 20–30 realistic products with specs and image URLs.
- Idempotent: running it twice does not duplicate rows.
- Progress and result are visible ("18 added, 6 skipped").
- Available only to admins (rules enforce, not just the UI).

### Story 5.5: Order queue
**ID:** US-5.5

**As an** admin, **I want** to see every order, **so that** I can fulfil them.

- Lists all orders newest first with customer email, total, and status.
- Filter by status.
- Loading, empty, and error states present.
- Customer identity is never exposed to non-admins.

### Story 5.6: Change order status
**ID:** US-5.6

**As an** admin, **I want** to move an order through its lifecycle, **so that** the customer sees progress.

- Allowed transitions: `pending → shipped → delivered`; `pending → cancelled`.
- No backwards transitions; a delivered order is terminal.
- Status change updates `updatedAt`.
- The shopper's order history reflects the change on next load.

---

## Epic 6: Hardening *(Slice 6)*

### Story 6.1: Security rules finalised and deployable
**ID:** US-6.1

- `firestore.rules` matches the architecture sketch, including the bootstrap create-once rule.
- Denial cases verified by hand: non-admin product write, cross-user order read, second bootstrap create.
- Deploy instructions in the README; rules file committed.

### Story 6.2: README setup
**ID:** US-6.2

- Five steps: create project → enable Email/Password + Firestore → `flutterfire configure` → drop `google-services.json` → deploy rules.
- Placeholder config files are named and explained.
- The "register the first account to become admin" step is stated.

### Story 6.3: State audit and polish
**ID:** US-6.3

- Every data screen checked against the three-state rule.
- Copy pass: no "null", no raw exception text, no lorem.
- Tap targets ≥ 48dp; text scales without overflow at 1.3×.

### Story 6.4: Cheap tests
**ID:** US-6.4

- Cart total with quantities and rounding.
- Price formatter.
- One widget test: empty cart shows the empty state and a disabled checkout.

---

## Coverage matrix — brief scope → stories

| Brief scope item | Story |
|---|---|
| Email/password auth | US-1.2, US-1.3 |
| First account admin bootstrap | US-1.4 |
| Catalog, search, price sort | US-2.1, US-2.2, US-2.3 |
| Product detail | US-3.1 |
| Five-row comparison | US-3.2 |
| Local cart | US-4.1, US-4.2, US-4.3 |
| Checkout / Firestore order | US-4.4 |
| Order history | US-4.5 |
| Local notification | US-4.6 |
| Admin CRUD | US-5.2, US-5.3 |
| Demo data seeder | US-5.4 |
| Order queue + status | US-5.5, US-5.6 |
| Security rules | US-1.4, US-6.1 |

**Out of scope — deliberately absent:** payments, stock reservation, reviews, wishlist, FCM, image upload, multi-language, iOS polish, offline sync, dynamic spec attributes. No story references them. If one appears in code, it arrived without a requirement.

---

## Findings from the trace

Five gaps the brief and architecture left open. Each is now decided in a story; confirm or reverse before slice 4.

1. **Cart ownership on logout** — unspecified. Decided: cleared (US-1.3, US-4.3). Otherwise the next user on the device inherits a stranger's basket.
2. **Stock is display-only.** The brief excludes reservation, so "3 in stock" is a claim the app cannot keep. The cap in US-4.1 is a UI courtesy, not inventory. Keep the wording soft — "in stock", not "only 3 left".
3. **Status transitions** — the architecture defined statuses but not which moves are legal. Decided: forward-only, `delivered` terminal (US-5.6). Without this, an admin can un-ship an order and the history stops making sense.
4. **Android 13+ notification permission** — `POST_NOTIFICATIONS` must be in the manifest and requested at runtime. Miss it and the notification silently never appears — a demo failure that looks like a code bug.
5. **Empty vs. no-results** — two different states, routinely collapsed into one. US-2.2 keeps them distinct because "no products" and "nothing matched your search" demand different user actions.
