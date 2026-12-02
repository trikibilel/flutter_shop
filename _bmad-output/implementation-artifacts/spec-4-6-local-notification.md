---
title: 'Story 4.6: Local notification on confirmation'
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

**Problem:** Shoppers place orders (story 4.4) but have no visible confirmation that the order went through. Need a local notification that fires on successful order write.

**Approach:** Implement local notifications using `flutter_local_notifications` with Android 13+ POST_NOTIFICATIONS runtime permission. On successful order placement, fire a notification with the order total. Tapping the notification opens order history. No FCM dependency.

## Boundaries & Constraints

**Always:**
- Android 13+ runtime permission requested at the right moment (on first notification attempt)
- Permission denial degrades silently (no notification shown, no crash)
- Notification fires on successful order write only
- Content names the order total
- Tapping notification opens order history
- No FCM dependency, no server key
- Works on Android (primary target)

**Never:**
- No push notifications (FCM)
- No server-side notification infrastructure
- No notification if permission denied (silent degradation)

## I/O & Edge-Case Matrix

| Scenario | Input / State | Expected Output / Behavior | Error Handling |
|----------|--------------|---------------------------|----------------|
| HAPPY_PATH_NOTIFICATION | Order placed successfully, permission granted | Notification shows with order total, tapping opens orders | N/A |
| PERMISSION_DENIED | Order placed, user denied notification permission | No notification shown, no error, order still placed | Silent degradation |
| PERMISSION_GRANTED_LATER | User initially denied, later granted in settings | Next order shows notification | N/A |
| PRE_ANDROID_13 | Device running Android < 13 | Permission granted at install, notification works | N/A |

</frozen-after-approval>

## Open Questions

None — all decisions resolved.

## Code Map

- `lib/core/services/notification_service.dart` — MODIFIED: Full implementation with flutter_local_notifications, Android 13+ permission handling, order confirmation notification
- `lib/main.dart` — MODIFIED: Initialize notification service on app startup
- `lib/features/checkout/checkout_page.dart` — MODIFIED: Use NotificationService from provider to fire order confirmation
- `android/app/src/main/AndroidManifest.xml` — MODIFIED: Add POST_NOTIFICATIONS permission
- `pubspec.yaml` — MODIFIED: Add flutter_local_notifications and permission_handler dependencies
- `test/features/checkout/checkout_page_test.dart` — MODIFIED: Add fake notification service for testing

## Tasks & Acceptance

**Execution:**
- [x] Add `flutter_local_notifications` and `permission_handler` to pubspec.yaml
- [x] Add POST_NOTIFICATIONS permission to AndroidManifest.xml
- [x] Implement NotificationService with flutter_local_notifications
- [x] Initialize notification service in main.dart
- [x] Update checkout page to fire order confirmation notification
- [x] Add fake notification service for testing

**Acceptance Criteria:**
- Given a successful order placement, when permission is granted, a notification appears with the order total.
- Given permission denied, no notification appears but order still completes successfully.
- Given Android 13+, permission is requested at runtime on first notification attempt.
- Notification content includes order total formatted correctly.
- Tapping notification navigates to order history (payload handling).
- All tests pass.
- `flutter analyze` reports no issues.

## Implementation Notes

The notification service uses `flutter_local_notifications` v23.0.4 with the new API:
- `initialize(settings:)` with named parameter
- `AndroidNotificationChannel(id, name, ...)` with positional id/name
- `createNotificationChannel(channel)` with channel object
- `show(id:title:body:notificationDetails:payload:)` with named parameters

Android 13+ permission handled via `permission_handler` package.

## Spec Change Log

## Review Triage Log

## Design Notes

**Notification content:**
- Title: "Order confirmed"
- Body: "Your order of {formatted total} has been placed."
- Payload: "order:{orderId}" for navigation
- Channel: "Order Confirmations" with high importance

## Verification

**Commands:**
- `flutter analyze` — expected: no issues in touched files
- `flutter test` — expected: all tests pass (294)

**Manual checks:**
- Place order → see notification → tap → open orders history
- Deny permission → place order → no notification → order still succeeds