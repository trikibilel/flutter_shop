/// Navigation analytics service for the Computer Shop app.
///
/// Logs navigation events, errors, and warnings to console with structured format.
/// Designed as a ChangeNotifier for future extension with production analytics
/// (Firebase Analytics, Mixpanel, etc.). Currently console-only.
library;

import 'package:flutter/foundation.dart' show ChangeNotifier, kDebugMode, debugPrint;
import 'package:flutter/widgets.dart' show Route, NavigatorObserver, WidgetsBinding;
import 'package:meta/meta.dart' show immutable;

/// User role for analytics (no PII).
enum UserRole {
  guest,
  customer,
  admin,
}

/// Navigation event types.
enum NavEventType {
  push,
  replace,
  pop,
  redirect,
  error,
  warning,
  authChange,
}

/// Structured navigation event for logging.
@immutable
class NavEvent {
  const NavEvent({
    required this.type,
    required this.route,
    this.fromRoute,
    this.reason,
    this.role = UserRole.guest,
    this.metadata = const {},
    this.timestamp,
  });

  final NavEventType type;
  final String route;
  final String? fromRoute;
  final String? reason;
  final UserRole role;
  final Map<String, Object> metadata;
  final DateTime? timestamp;

  NavEvent copyWith({
    NavEventType? type,
    String? route,
    String? fromRoute,
    String? reason,
    UserRole? role,
    Map<String, Object>? metadata,
    DateTime? timestamp,
  }) {
    return NavEvent(
      type: type ?? this.type,
      route: route ?? this.route,
      fromRoute: fromRoute ?? this.fromRoute,
      reason: reason ?? this.reason,
      role: role ?? this.role,
      metadata: metadata ?? this.metadata,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  @override
  String toString() {
    final buffer = StringBuffer('[NAV] ');
    buffer.write('event=${type.name} route=$route');
    if (fromRoute != null) buffer.write(' from=$fromRoute');
    if (reason != null) buffer.write(' reason=$reason');
    buffer.write(' role=${role.name}');
    if (metadata.isNotEmpty) {
      buffer.write(' metadata=$metadata');
    }
    return buffer.toString();
  }
}

/// Navigation analytics service.
///
/// Logs navigation events to console with structured format.
/// Can be extended for production analytics providers.
class NavigationAnalytics extends ChangeNotifier {
  NavigationAnalytics._internal() : _events = [];

  static final NavigationAnalytics _instance = NavigationAnalytics._internal();
  static NavigationAnalytics get instance => _instance;

  final List<NavEvent> _events;
  static const int _maxEvents = 100;

  /// Timer for double navigation detection.
  DateTime? _lastNavigationTime;
  String? _lastNavigationRoute;

  /// Whether a post-frame notification is pending.
  bool _notifyPending = false;

  /// Gets the event history (most recent first).
  List<NavEvent> get events => List.unmodifiable(_events.reversed);

  /// Clears the event history.
  void clear() {
    _events.clear();
    _lastNavigationTime = null;
    _lastNavigationRoute = null;
    _scheduleNotify();
  }

  /// Logs a navigation event.
  void logEvent(NavEvent event) {
    final timestamped = event.copyWith(timestamp: DateTime.now());
    _events.add(timestamped);
    if (_events.length > _maxEvents) {
      _events.removeAt(0);
    }
    _logToConsole(timestamped);
    _scheduleNotify();
  }

  /// Schedules a notifyListeners call after the current build frame.
  void _scheduleNotify() {
    if (!_notifyPending) {
      _notifyPending = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _notifyPending = false;
        if (hasListeners) {
          notifyListeners();
        }
      });
    }
  }

  /// Disposes the analytics service (no-op for singleton, but satisfies Provider dispose callback).
  @override
  void dispose() {
    _notifyPending = false;
    super.dispose();
    // Singleton is not actually disposed; this satisfies the Provider dispose callback.
  }

  /// Logs a push navigation (router.push).
  void logPush({
    required String route,
    String? fromRoute,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    _checkDoubleNavigation(route);
    logEvent(NavEvent(
      type: NavEventType.push,
      route: route,
      fromRoute: fromRoute,
      role: role,
      metadata: metadata,
    ));
  }

  /// Logs a replace navigation (router.go, router.replace).
  void logReplace({
    required String route,
    String? fromRoute,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    _checkDoubleNavigation(route);
    logEvent(NavEvent(
      type: NavEventType.replace,
      route: route,
      fromRoute: fromRoute,
      role: role,
      metadata: metadata,
    ));
  }

  /// Logs a pop navigation (router.pop, back button).
  void logPop({
    required String route,
    required String toRoute,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    logEvent(NavEvent(
      type: NavEventType.pop,
      route: route,
      fromRoute: toRoute,
      role: role,
      metadata: metadata,
    ));
  }

  /// Logs a redirect.
  void logRedirect({
    required String fromRoute,
    required String toRoute,
    required String reason,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    logEvent(NavEvent(
      type: NavEventType.redirect,
      route: toRoute,
      fromRoute: fromRoute,
      reason: reason,
      role: role,
      metadata: metadata,
    ));
  }

  /// Logs an error.
  void logError({
    required String route,
    required String error,
    String? attemptedRoute,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    logEvent(NavEvent(
      type: NavEventType.error,
      route: route,
      reason: error,
      role: role,
      metadata: {
        ...metadata,
        'attemptedRoute': attemptedRoute ?? '',
      },
    ));
  }

  /// Logs a warning.
  void logWarning({
    required String route,
    required String warning,
    UserRole role = UserRole.guest,
    Map<String, Object> metadata = const {},
  }) {
    logEvent(NavEvent(
      type: NavEventType.warning,
      route: route,
      reason: warning,
      role: role,
      metadata: metadata,
    ));
  }

  /// Logs an auth state change.
  void logAuthChange({
    required UserRole fromRole,
    required UserRole toRole,
    Map<String, Object> metadata = const {},
  }) {
    logEvent(NavEvent(
      type: NavEventType.authChange,
      route: '',
      reason: 'auth_change',
      role: toRole,
      metadata: {
        ...metadata,
        'fromRole': fromRole.name,
        'toRole': toRole.name,
      },
    ));
  }

  /// Detects double navigation (same route within 500ms).
  void _checkDoubleNavigation(String route) {
    final now = DateTime.now();
    if (_lastNavigationRoute == route &&
        _lastNavigationTime != null &&
        now.difference(_lastNavigationTime!).inMilliseconds < 500) {
      logWarning(
        route: route,
        warning: 'double_nav',
        metadata: {'withinMs': now.difference(_lastNavigationTime!).inMilliseconds},
      );
    }
    _lastNavigationRoute = route;
    _lastNavigationTime = now;
  }

  /// Logs to console with structured format.
  void _logToConsole(NavEvent event) {
    // Only log in debug mode to avoid production noise
    if (kDebugMode) {
      debugPrint(event.toString());
    }
  }

  /// Creates a NavigatorObserver for GoRouter.
  NavigatorObserver createObserver() {
    return _AnalyticsObserver(this);
  }

  /// Gets the user role from an AuthController.
  UserRole getRoleFromAuthController(dynamic authController) {
    if (authController == null) return UserRole.guest;
    try {
      final isSignedIn = authController.isSignedIn;
      if (!isSignedIn) return UserRole.guest;
      final appUser = authController.currentAppUser;
      return appUser?.isAdmin == true ? UserRole.admin : UserRole.customer;
    } catch (_) {
      return UserRole.guest;
    }
  }
}

/// Internal NavigatorObserver that integrates with NavigationAnalytics.
class _AnalyticsObserver extends NavigatorObserver {
  _AnalyticsObserver(this.analytics);

  final NavigationAnalytics analytics;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    final routeName = _extractRouteName(route);
    final previousName = previousRoute != null ? _extractRouteName(previousRoute) : null;
    analytics.logPush(route: routeName, fromRoute: previousName);
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    final newName = newRoute != null ? _extractRouteName(newRoute) : null;
    final oldName = oldRoute != null ? _extractRouteName(oldRoute) : null;
    if (newName != null) {
      analytics.logReplace(route: newName, fromRoute: oldName);
    }
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    final routeName = _extractRouteName(route);
    final previousName = previousRoute != null ? _extractRouteName(previousRoute) : null;
    analytics.logPop(route: routeName, toRoute: previousName ?? '');
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didRemove(route, previousRoute);
    final routeName = _extractRouteName(route);
    final previousName = previousRoute != null ? _extractRouteName(previousRoute) : null;
    analytics.logPop(route: routeName, toRoute: previousName ?? '');
  }

  String _extractRouteName(Route<dynamic> route) {
    // Try to get the route name from GoRouter state via settings
    final settings = route.settings;
    // GoRouter stores location in settings.arguments or settings.name
    if (settings.arguments != null) {
      return settings.arguments.toString();
    }
    // Fallback to route settings name
    return settings.name ?? 'unknown';
  }
}