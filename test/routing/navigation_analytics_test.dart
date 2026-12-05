/// Unit tests for NavigationAnalytics service.
///
/// Tests the structured logging of navigation events, errors, warnings,
/// and auth state changes.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/routing/navigation_analytics.dart'
    show NavigationAnalytics, NavEvent, NavEventType, UserRole;
import 'package:flutter_shop/data/models/app_user.dart' show AppUser;

void main() {
  group('NavigationAnalytics', () {
    late NavigationAnalytics analytics;

    setUp(() {
      analytics = NavigationAnalytics.instance;
      analytics.clear();
    });

    test('logPush adds push event to history', () {
      analytics.logPush(route: '/catalog', fromRoute: '/splash', role: UserRole.guest);

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.push);
      expect(events.first.route, '/catalog');
      expect(events.first.fromRoute, '/splash');
      expect(events.first.role, UserRole.guest);
    });

    test('logReplace adds replace event to history', () {
      analytics.logReplace(route: '/checkout', fromRoute: '/cart', role: UserRole.customer);

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.replace);
      expect(events.first.route, '/checkout');
      expect(events.first.fromRoute, '/cart');
      expect(events.first.role, UserRole.customer);
    });

    test('logPop adds pop event to history', () {
      analytics.logPop(route: '/checkout', toRoute: '/cart', role: UserRole.customer);

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.pop);
      expect(events.first.route, '/checkout');
      expect(events.first.fromRoute, '/cart');
      expect(events.first.role, UserRole.customer);
    });

    test('logRedirect adds redirect event to history', () {
      analytics.logRedirect(
        fromRoute: '/checkout',
        toRoute: '/login?returnTo=%2Fcheckout',
        reason: 'unauthenticated',
        role: UserRole.guest,
      );

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.redirect);
      expect(events.first.route, '/login?returnTo=%2Fcheckout');
      expect(events.first.fromRoute, '/checkout');
      expect(events.first.reason, 'unauthenticated');
      expect(events.first.role, UserRole.guest);
    });

    test('logError adds error event to history', () {
      analytics.logError(
        route: '/unknown',
        error: 'unknown_route',
        attemptedRoute: '/unknown',
        role: UserRole.guest,
      );

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.error);
      expect(events.first.route, '/unknown');
      expect(events.first.reason, 'unknown_route');
      expect(events.first.metadata['attemptedRoute'], '/unknown');
      expect(events.first.role, UserRole.guest);
    });

    test('logWarning adds warning event to history', () {
      analytics.logWarning(
        route: '/checkout',
        warning: 'double_nav',
        role: UserRole.guest,
        metadata: {'withinMs': 200},
      );

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.warning);
      expect(events.first.route, '/checkout');
      expect(events.first.reason, 'double_nav');
      expect(events.first.metadata['withinMs'], 200);
      expect(events.first.role, UserRole.guest);
    });

    test('logAuthChange adds auth change event to history', () {
      analytics.logAuthChange(fromRole: UserRole.guest, toRole: UserRole.customer);

      final events = analytics.events;
      expect(events.length, 1);
      expect(events.first.type, NavEventType.authChange);
      expect(events.first.reason, 'auth_change');
      expect(events.first.role, UserRole.customer);
      expect(events.first.metadata['fromRole'], 'guest');
      expect(events.first.metadata['toRole'], 'customer');
    });

    test('double navigation detection logs warning', () {
      analytics.logPush(route: '/checkout', role: UserRole.guest);
      analytics.logPush(route: '/checkout', role: UserRole.guest);

      final events = analytics.events;
      expect(events.length, 3);
      // First is push, second is warning, third is push
      expect(events[1].type, NavEventType.warning);
      expect(events[1].reason, 'double_nav');
      expect(events[1].metadata['withinMs'], lessThan(500));
      expect(events[0].type, NavEventType.push);
      expect(events[2].type, NavEventType.push);
    });

    test('clear removes all events', () {
      analytics.logPush(route: '/catalog', role: UserRole.guest);
      analytics.clear();

      expect(analytics.events, isEmpty);
    });

    test('events are returned most recent first', () {
      analytics.logPush(route: '/first', role: UserRole.guest);
      analytics.logPush(route: '/second', role: UserRole.guest);
      analytics.logPush(route: '/third', role: UserRole.guest);

      final events = analytics.events;
      expect(events.length, 3);
      expect(events[0].route, '/third');
      expect(events[1].route, '/second');
      expect(events[2].route, '/first');
    });

    test('max events limit is respected', () {
      // Add more than max events (100)
      for (int i = 0; i < 105; i++) {
        analytics.logPush(route: '/route$i', role: UserRole.guest);
      }

      final events = analytics.events;
      expect(events.length, 100);
      // Should keep the most recent 100
      expect(events[0].route, '/route104');
      expect(events[99].route, '/route5');
    });

    test('getRoleFromAuthController returns guest for null', () {
      final role = analytics.getRoleFromAuthController(null);
      expect(role, UserRole.guest);
    });

    test('getRoleFromAuthController returns guest for unsigned user', () {
      final mockController = _MockAuthController(isSignedIn: false);
      final role = analytics.getRoleFromAuthController(mockController);
      expect(role, UserRole.guest);
    });

    test('getRoleFromAuthController returns customer for signed in user', () {
      final mockController = _MockAuthController(
        isSignedIn: true,
        isAdmin: false,
      );
      final role = analytics.getRoleFromAuthController(mockController);
      expect(role, UserRole.customer);
    });

    test('getRoleFromAuthController returns admin for admin user', () {
      final mockController = _MockAuthController(
        isSignedIn: true,
        isAdmin: true,
      );
      final role = analytics.getRoleFromAuthController(mockController);
      expect(role, UserRole.admin);
    });
  });
}

class _MockAuthController {
  _MockAuthController({
    required this.isSignedIn,
    this.isAdmin = false,
  });

  final bool isSignedIn;
  final bool isAdmin;

  dynamic get currentAppUser {
    if (!isSignedIn) return null;
    return _MockAppUser(isAdmin: isAdmin);
  }
}

class _MockAppUser {
  _MockAppUser({required this.isAdmin});
  final bool isAdmin;
}