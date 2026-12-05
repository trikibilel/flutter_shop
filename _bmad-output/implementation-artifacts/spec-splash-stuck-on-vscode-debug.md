---
status: ready-for-dev
title: "Fix splash screen stuck on VS Code debug launch"
epic: "7"
story: "11"
tags: ["bug", "routing", "auth", "hot-reload", "debug"]
---

# Fix splash screen stuck on VS Code debug launch

## Problem
When running the app from VS Code (F5 / debug / hot reload), the app gets stuck on the splash screen indefinitely. However, when the app is installed and launched directly from the phone (release/profile mode or fresh install), it works correctly and redirects to catalog.

## Root Cause Hypothesis
The GoRouter `redirect` hook runs during the initial build phase. In VS Code debug mode with hot reload:
1. The widget tree is rebuilt while preserving some state
2. `AuthController` may not have fully restored the Firebase auth state yet when the first redirect fires
3. `context.read<AuthController>()` or accessing `authController.currentAppUser` throws or returns stale data
4. The try-catch in redirect returns `null` (allowing current route), leaving user on splash
5. The fallback I added should handle this, but there may be a race condition where `WidgetsBinding.instance.addPostFrameCallback` in NavigationAnalytics interacts poorly

## Acceptance Criteria
- **AC1**: App launches from VS Code debug (F5) and redirects from splash to catalog within 3 seconds
- **AC2**: App works correctly when launched from phone (release/profile/fresh install)
- **AC3**: No "setState() or markNeedsBuild() called during build" errors in debug console
- **AC4**: Auth state persistence works - signed-in user stays signed in after hot reload

## Technical Notes
- The redirect hook at `lib/routing/app_router.dart` has fallbacks for splash
- NavigationAnalytics uses `WidgetsBinding.instance.addPostFrameCallback` for deferred notifyListeners
- AuthController subscribes to `authStateChanges` stream and caches AppUser
- The issue may be timing: redirect fires before `_fetchAndCacheAppUser()` completes

## Investigation Needed
1. Add debug logging to redirect hook to see what state it's reading
2. Check if `authController.isSignedIn` is false initially then becomes true
3. Verify the fallback logic executes correctly
4. Test with `flutter run --release` from VS Code to compare