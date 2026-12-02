---
title: 'Story 4.3: Cart persistence'
type: 'feature'
created: '2026-12-01'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'abbcaff74cb17d1630af1be34867faa49e98b576'
---

<!-- Target: 900–1300 tokens. Above 1600 = high risk of context rot.
     Never over-specify "how" — use boundaries + examples instead.
     Cohesive cross-layer stories (DB+BE+UI) stay in ONE file.
     IMPORTANT: Remove all HTML comments when filling this template. -->

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The cart screen (story 4.2) works but the cart is not fully persisted. The CartController already serializes to `shared_preferences` and restores on launch (implementation done), and tests pass. However, the cart is **not cleared on logout** — a requirement from the user stories (US-4.3) and architecture (D1).

**Approach:** Ensure the cart is cleared when the user signs out. The CartController already has a `clear()` method. Connect the AuthController's `signOut()` to call `CartController.clear()` so the cart is emptied when the user logs out.

## Boundaries & Constraints

**Always:**
- Cart persists across app restarts (already implemented via `shared_preferences` JSON)
- Restored lines whose product no longer exists are dropped silently (already implemented — `_load()` filters empty productId and quantity <= 0)
- Corrupt stored JSON is discarded silently, app starts with empty cart (already implemented — try/catch in `_load()`)
- Cart is cleared on logout (THIS IS THE MISSING PIECE)

**Never:**
- No Firestore reads/writes for cart (architecture D1 — cart is local-only)
- No stock reservation — stock cap is a UI courtesy only
- No price re-fetching on restore — prices come from cart snapshot

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| CART_PERSISTS_RESTART | Cart has items, kill app, reopen, open `/cart` | Items restored from `shared_preferences`, totals correct | Corrupt JSON → empty cart silently |
| CART_CLEARED_ON_LOGOUT | Cart has items, user logs out, opens `/cart` | Cart empty, empty state shown | N/A |
| RESTORED_PRODUCT_DELETED | Cart has item for productId that no longer exists in Firestore | Item dropped silently, total recalculates | N/A |
| RESTORED_STALE_STOCK | Cart restored with stock=5, but product now has stock=2 | Quantity capped at 2 on next increment/decrement | Stock cap enforced at UI interaction time |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/features/cart/cart_controller.dart` — EXISTING: Already has `_load()`, `_save()`, `clear()`, handles corrupt JSON, filters invalid items. No changes needed.
- `lib/features/auth/auth_controller.dart` — MODIFY: Call `context.read<CartController>().clear()` in `signOut()` after successful logout.
- `test/features/cart/cart_controller_test.dart` — EXISTING: Already has tests for persistence (save/load, corrupt JSON, stale data). May add test for `clear()` on logout.
- `test/features/auth/auth_controller_test.dart` — NEW: Add test that signOut clears the cart.

## Tasks & Acceptance

**Execution:**
- [ ] `lib/features/auth/auth_controller.dart` — In `signOut()`, after successful repository signOut, call `context.read<CartController>().clear()` — RATIONALE: Wire cart clearing to logout
- [ ] `test/features/auth/auth_controller_test.dart` — Add test verifying signOut clears the cart — RATIONALE: Verify logout clears cart

**Acceptance Criteria:**
- Given a cart with items, when I log out, then open the cart screen, the cart is empty and shows the empty state.
- Given a cart with items, when I kill and restart the app, then open the cart screen, the items are restored with correct totals.
- Given corrupt JSON in `shared_preferences`, when the app starts, the cart is empty (no crash).
- `flutter analyze` reports no issues in touched files.
- All tests pass.

## Implementation Notes

The CartController already implements all persistence logic (architecture D1). Only the logout integration is missing.

## Spec Change Log

## Review Triage Log

## Design Notes

No UI changes — this is purely a state management integration.

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test test/features/cart/cart_controller_test.dart` — expected: all tests pass
- `flutter test test/features/auth/auth_controller_test.dart` — expected: all tests pass

**Manual checks:**
- Add items to cart → logout → open cart → empty state shown
- Add items to cart → kill app → reopen → cart items restored