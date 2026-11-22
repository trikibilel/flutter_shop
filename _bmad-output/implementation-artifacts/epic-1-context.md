# Epic 1 Context: Foundation & Identity

<!-- Compiled from planning artifacts. Edit freely. Regenerate with compile-epic-context if planning docs change. -->

## Goal

Stand up the runnable skeleton every later slice sits on: one themed Material 3 shell with shared design tokens and widgets, email/password accounts backed by Firebase Auth, a first-account-becomes-admin bootstrap, and routing that gates screens by identity and role. This epic matters because the catalog, cart, and admin surfaces all consume the same theme, auth state, and role resolution — if this slice is loose, every later slice inherits the looseness. The epic is done when it runs on an Android device and an authenticated user reaches the catalog with the right role.

## Stories

- Story 1.1: App shell and design tokens
- Story 1.2: Register with email and password
- Story 1.3: Login, logout, and session persistence
- Story 1.4: First registered account becomes admin
- Story 1.5: Auth-guarded routing

## Requirements & Constraints

- Android-first and Android only. "Done" means it runs on a device or emulator, `flutter analyze` is clean in touched files, and the commit carries the story ID.
- Email/password is the only auth method. No social login, no anonymous sign-in.
- Registration validates email format, password length (minimum 6), and confirmation match before any network call; invalid input shows an inline message and sends nothing.
- Auth failures are presented as human copy, never raw Firebase error codes. Duplicate email reads "That email is already registered". Wrong credentials produce one message that does not reveal whether the account exists.
- Session persists across app kill and relaunch; logout ends the session, clears the cart, and lands on login.
- Admin bootstrap is create-once and fails closed: if the bootstrap write fails for any reason, the account becomes a customer. There is no path to accidental admin. Console promotion by editing `role` must keep working.
- Visitors browse without an account: catalog, search, product detail and comparison are public, and the cart is local so it works for guests. Only checkout, order history and admin routes require a session; a guest hitting one is sent to login and returned to the intended route afterwards.
- Admin UI must be unreachable for customers — hidden entry points and redirect (not crash) on a deep-linked admin route.
- Visual rules: Material 3, one seed colour, no gradients, elevation ≤ 1, corner radii 12 (controls) / 16 (cards), spacing scale 4/8/12/16/24. No colour literal outside the theme files.
- Explicitly out of scope: payments, stock reservation, reviews, wishlist, FCM, image upload, multi-language, offline sync, dynamic spec attributes.

## Technical Decisions

- Stack: Flutter 3.47.5 / Dart 3.13.4, Material 3. State via `provider` + `ChangeNotifier`; navigation via `go_router` (declarative redirects for auth and role guards); `firebase_auth`, `cloud_firestore`, `shared_preferences`, `flutter_local_notifications`, `intl`. No `google_fonts` — system font with a tight type scale.
- Layout: `lib/app.dart` holds `MaterialApp.router` + theme; tokens and theme under `core/theme/`; shared widgets under `core/widgets/` (`AppButton`, `EmptyState`, `ErrorState`, `LoadingView`, `PriceTag`); auth feature under `features/auth/`; router at `routing/app_router.dart`; repositories under `data/repositories/`.
- Identity data: `users/{uid}` holds `email`, `name`, `role` (`admin` | `customer`), `createdAt`. `config/bootstrap` holds `adminUid` and `createdAt` and is create-only, never read or updated by the client.
- Admin decision: on signup the client attempts a `create` on `config/bootstrap` with `{adminUid: uid}`. The create succeeds exactly once; that winner's user document gets `role: 'admin'`, everyone else `role: 'customer'`.
- Authorization is enforced in Firestore rules, not Flutter. Rules read the role from `users/{uid}` with `get()`; user creation is allowed for self as `customer`, or as `admin` only when `bootstrap.adminUid` matches the caller. Bootstrap allows create only when signed in and `adminUid == request.auth.uid`; read/update/delete are denied.
- Firebase config is committed with placeholder values (`lib/firebase_options.dart`, `android/app/google-services.json`) so the project compiles before the owner provisions the project; `flutterfire configure` replaces them.
- Cart is local, orders are remote — never sync cart items to Firestore. This is why logout clearing the cart is a client concern.
- Every data screen ships with empty, loading, and error states from its first draft rather than retrofitted.

## UX & Interaction Patterns

- Launch flows splash → auth decision with no white flash.
- Forms validate inline; the submit button enters a disabled loading state while a request is in flight.
- Network failure surfaces an error state with a retry action; the app stays usable.
- The visual language is flat and rounded, with no decorative elements that cost build time.
- Role is invisible to customers — no disabled or teaser admin controls; admins get a visible "Admin" entry in the app bar or drawer.

## Cross-Story Dependencies

- 1.1's tokens and shared widgets are consumed by every later screen; land them before other feature work.
- 1.4 depends on 1.2: the bootstrap write happens inside the registration path, and the user document must be written in the same flow.
- 1.5 depends on 1.3 (session/auth state) and 1.4 (role resolution); the router's redirect listens to auth state, so both feed one guard.
- Epics 2–4 need the router and auth state from 1.3/1.5; Epic 5 (Admin) additionally needs the role from 1.4.
