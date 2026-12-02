---
title: 'Story 6.2: README setup'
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

**Problem:** The app has minimal README. Users need clear setup instructions to run the project.

**Approach:** Create comprehensive README with 5-step setup process as specified in US-6.2.

## Boundaries & Constraints

**Always:**
- 5 steps: create project → enable Email/Password + Firestore → `flutterfire configure` → drop `google-services.json` → deploy rules
- Placeholder config files named and explained
- "Register first account to become admin" step stated

**Never:**
- No assumption of existing Firebase project
- No missing steps

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior |
|----------|--------------|---------------------------|
| FRESH_CLONE | Developer clones repo | Can follow README to run app |
| MISSING_FIREBASE_CONFIG | No google-services.json | Clear error, knows to add file |
| MISSING_FIREBASE_OPTIONS | No firebase_options.dart | Knows to run flutterfire configure |
| FIRST_ACCOUNT | First user registers | Becomes admin automatically |

</frozen-after-approval>

## Open Questions

None.

## Code Map

- `README.md` — MODIFY: Complete rewrite with setup instructions

## Tasks & Acceptance

**Execution:**
- [ ] Write comprehensive README.md with 5-step setup
- [ ] Document placeholder config files
- [ ] State "first account becomes admin" step

**Acceptance Criteria:**
- README has 5 clear steps
- Placeholder config files named and explained
- "Register first account to become admin" stated
- `flutter analyze` reports no issues

## Spec Change Log

## Review Triage Log

## Design Notes

**README Structure:**
1. Project overview
2. Prerequisites (Flutter, Firebase CLI)
3. Step 1: Create Firebase project, enable Email/Password + Firestore
4. Step 2: `flutterfire configure` (generates firebase_options.dart)
5. Step 3: Download google-services.json to android/app/
6. Step 4: Deploy firestore.rules
7. Step 5: Run app, register first account → becomes admin
8. Placeholder files explained
8. Troubleshooting/common issues

## Verification

**Commands:**
- `flutter analyze` — no issues

**Manual checks:**
- Follow README from fresh clone → app runs
- First account registration → becomes admin