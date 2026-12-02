---
title: 'Story 6.1: Security rules finalised and deployable'
type: 'feature'
created: '2026-12-02'
status: 'done'
route: 'dispatch'
review_loop_iteration: 0
context: []
baseline_commit: 'ca40744'
---

<!-- Target: 900–1300 tokens. Above 1600 = high risk of context rot.
     Never over-specify "how" — use boundaries + examples instead.
     Cohesive cross-layer stories (DB+BE+UI) stay in ONE file.
     IMPORTANT: Remove all HTML comments when filling this template. -->

<frozen-after-approval reason="human-owned intent — do not modify unless human renegotiates">

## Intent

**Problem:** The app has security rules in place, but they need to be verified against the architecture sketch, tested for denial cases, and prepared for deployment with proper documentation.

**Approach:** 
1. Review existing `firestore.rules` against architecture decisions (D1-D9)
2. Verify all denial cases by hand: non-admin product write, cross-user order read, second bootstrap create
3. Add deployment instructions to README
4. Ensure rules file is committed and ready for deployment

## Boundaries & Constraints

**Always:**
- Rules must match architecture sketch (D1-D9)
- Denial cases must be verified manually
- Rules file must be committed to repo
- README must include deploy instructions

**Never:**
- No rules that allow customer to write products
- No rules that allow cross-user order read
- No rules that allow second bootstrap create
- No read access to bootstrap document

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| NON_ADMIN_PRODUCT_WRITE | Customer (non-admin) attempts to write product | Write denied | Firestore permission denied |
| CROSS_USER_ORDER_READ | Customer A attempts to read Customer B's order | Read denied | Firestore permission denied |
| SECOND_BOOTSTRAP_CREATE | Any user attempts to create bootstrap when it exists | Create denied | Firestore permission denied |
| ADMIN_PRODUCT_WRITE | Admin writes product | Write allowed | N/A |
| ADMIN_ORDER_READ | Admin reads any order | Read allowed | N/A |
| FIRST_BOOTSTRAP_CREATE | First user registers | Create allowed, user becomes admin | N/A |
| USER_READ_OWN_ORDER | Customer reads their own order | Read allowed | N/A |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `firestore.rules` — EXISTING: Security rules to verify and finalize
- `README.md` — MODIFY: Add deployment instructions
- No new test files needed — manual verification only

## Tasks & Acceptance

**Execution:**
- [ ] Review `firestore.rules` against architecture decisions (D1-D9)
- [ ] Manually verify denial cases:
  - [ ] Non-admin product write denied
  - [ ] Cross-user order read denied
  - [ ] Second bootstrap create denied
- [ ] Update `README.md` with deployment instructions
- [ ] Commit `firestore.rules` to repo

**Acceptance Criteria:**
- `firestore.rules` matches architecture sketch
- All denial cases verified by hand
- Deploy instructions in README
- Rules file committed
- `flutter analyze` reports no issues

## Spec Change Log

## Review Triage Log

## Design Notes

**Security Rules Structure (from architecture):**
- `config/bootstrap`: Create-once, adminUid match, read-never
- `users/{uid}`: Self-read, self-create with role enforcement, admin read/update
- `products/{id}`: Public read, admin write
- `orders/{id}`: User create/read own, admin read all, create with userId match, no delete

**Verification Approach:**
Use Firebase console or `firebase firestore:rules` to test each denial case manually.

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files

**Manual checks:**
- Attempt non-admin product write → denied
- Attempt cross-user order read → denied  
- Attempt second bootstrap create → denied
- Admin product write → allowed
- First bootstrap create → allowed, user becomes admin

## Verification Steps (Manual)

1. Open Firebase Console → Firestore → Rules
2. Paste `firestore.rules` content
3. Test each denial case using test client or console
3. Deploy rules