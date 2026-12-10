/// Router configuration for the Computer Shop app.
///
/// Defines routes for splash, catalog (guest landing), login, register,
/// and guarded routes (checkout, orders, admin). Implements auth-based
/// redirect logic for story 1.5.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../features/catalog/product_catalog_page.dart';
import '../features/product/product_detail_page.dart';
import '../features/compare/compare_page.dart';
import '../features/cart/cart_page.dart';
import '../features/cart/cart_controller.dart';
import '../features/checkout/checkout_page.dart';
import '../features/orders/orders_page.dart';
import '../features/orders/order_detail_page.dart';
import '../features/auth/login_page.dart';
import '../features/auth/register_page.dart';
import '../features/auth/auth_controller.dart';
import '../features/admin/admin_home_page.dart';
import '../features/admin/admin_products_page.dart';
import '../features/admin/product_form_page.dart';
import '../features/admin/seed_demo_page.dart';
import '../features/admin/admin_orders_page.dart';
import '../data/repositories/order_repository.dart' show OrderRepositoryInterface;
import '../core/widgets/error_state.dart';
import 'navigation_analytics.dart' show NavigationAnalytics, UserRole;
import 'page_transitions.dart' show createPageTransition, PageTransitionType, TransitionRecommendations;

/// Route path constants for type-safe navigation.
class AppRoutes {
  AppRoutes._();

  // Public routes (always accessible)
  static const String splash = '/splash';
  static const String catalog = '/catalog';
  static const String cart = '/cart';
  static const String login = '/login';
  static const String register = '/register';
  static const String productDetail = '/product/:productId';
  static const String compare = '/compare';

  // Guarded routes (require authentication)
  static const String checkout = '/checkout';
  static const String orders = '/orders';
  static const String orderDetail = '/orders/:orderId';

  // Admin routes (require authentication + admin role)
  static const String admin = '/admin';
  static const String adminProducts = '/admin/products';
  static const String adminProductNew = '/admin/products/new';
  static const String adminProductEdit = '/admin/products/:productId/edit';
  static const String adminSeed = '/admin/seed';
  static const String adminOrders = '/admin/orders';

  /// Route classification sets for clean redirect logic.
  /// These are the exact path patterns for each category.
  static const Set<String> _publicExactPaths = {
    splash,
    catalog,
    cart,
    login,
    register,
    compare,
  };

  static const Set<String> _guardedExactPaths = {
    checkout,
    orders,
  };

  static const Set<String> _adminExactPaths = {
    admin,
    adminProducts,
    adminProductNew,
    adminSeed,
    adminOrders,
  };

  /// Prefix patterns for dynamic routes.
  static const String _productDetailPrefix = '/product/';
  static const String _orderDetailPrefix = '/orders/';
  static const String _adminPrefix = '/admin/';

  /// Returns true if the route is a public route (accessible without auth).
  static bool isPublicRoute(String path) {
    // Exact match
    if (_publicExactPaths.contains(path)) {
      return true;
    }
    // Dynamic routes
    if (path.startsWith(_productDetailPrefix)) {
      return true;
    }
    return false;
  }

  /// Returns true if the route is a guarded route (requires authentication).
  static bool isGuardedRoute(String path) {
    // Exact match
    if (_guardedExactPaths.contains(path)) {
      return true;
    }
    // Order detail routes (requires auth + ownership check)
    if (path.startsWith(_orderDetailPrefix)) {
      return true;
    }
    return false;
  }

  /// Returns true if the route is an admin-only route (requires auth + admin role).
  static bool isAdminRoute(String path) {
    // Exact match
    if (_adminExactPaths.contains(path)) {
      return true;
    }
    // Dynamic admin routes
    if (path.startsWith(_adminPrefix)) {
      return true;
    }
    return false;
  }

  /// Returns the route classification for the given path.
  static RouteClassification classifyRoute(String path) {
    if (isPublicRoute(path)) return RouteClassification.public;
    if (isGuardedRoute(path)) return RouteClassification.guarded;
    if (isAdminRoute(path)) return RouteClassification.admin;
    return RouteClassification.unknown;
  }

  /// Returns true if the route is an order detail route.
  static bool isOrderDetailRoute(String path) {
    return path.startsWith(_orderDetailPrefix) && path != orders;
  }

  /// Extracts orderId from an order detail route path.
  static String? extractOrderId(String path) {
    if (!isOrderDetailRoute(path)) return null;
    final segments = path.split('/');
    return segments.length >= 3 ? segments[2] : null;
  }
}

/// Route classification enum for clean redirect logic.
enum RouteClassification {
  public,
  guarded,
  admin,
  unknown,
}

/// Creates the [GoRouter] instance with all app routes and auth-based redirect.
///
/// Requires [authController] as [refreshListenable] so the redirect hook
/// re-evaluates when authentication state changes (e.g., sign in, sign out).
/// [initialLocation] overrides the default splash screen for testing.
/// [navigationAnalytics] optional analytics service for logging navigation events.
GoRouter createAppRouter({
  required AuthController authController,
  String? initialLocation,
  NavigationAnalytics? navigationAnalytics,
}) {
  final analytics = navigationAnalytics ?? NavigationAnalytics.instance;
  final observer = analytics.createObserver();

  return GoRouter(
    refreshListenable: authController,
    initialLocation: initialLocation ?? AppRoutes.splash,
    debugLogDiagnostics: false,
    observers: [observer],
    errorBuilder: (context, state) {
      // Log unknown route error
      analytics.logError(
        route: state.uri.path,
        error: 'unknown_route',
        attemptedRoute: state.uri.path,
        role: analytics.getRoleFromAuthController(
          context.read<AuthController>(),
        ),
      );
      return ErrorState(
        message: "The page you're looking for doesn't exist.",
        icon: Icons.error_outline,
        onRetry: () => context.go(AppRoutes.catalog),
        retryLabel: 'Go to catalog',
      );
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const _SplashPage(),
          type: TransitionRecommendations.authFlow,
        ),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        name: 'catalog',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const ProductCatalogPage(),
          type: TransitionRecommendations.peerNavigation,
        ),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        name: 'productDetail',
        pageBuilder: (context, state) {
          final productId = state.pathParameters['productId'] ?? '';
          return createPageTransition(
            key: state.pageKey,
            child: ProductDetailPage(productId: productId),
            type: TransitionRecommendations.cardExpansion,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.compare,
        name: 'compare',
        pageBuilder: (context, state) {
          final productId1 = state.uri.queryParameters['productId1'];
          final productId2 = state.uri.queryParameters['productId2'];
          return createPageTransition(
            key: state.pageKey,
            child: ComparePage(
              productId1: productId1,
              productId2: productId2,
            ),
            type: TransitionRecommendations.peerNavigation,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cart,
        name: 'cart',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const CartPage(),
          type: TransitionRecommendations.peerNavigation,
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const LoginPage(),
          type: TransitionRecommendations.authFlow,
        ),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const RegisterPage(),
          type: TransitionRecommendations.authFlow,
        ),
      ),
      // Placeholder routes for future stories — redirect will handle auth gating
      GoRoute(
        path: AppRoutes.checkout,
        name: 'checkout',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const CheckoutPage(),
          type: TransitionRecommendations.peerNavigation,
        ),
      ),
      GoRoute(
        path: AppRoutes.orders,
        name: 'orders',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const OrdersPage(),
          type: TransitionRecommendations.peerNavigation,
        ),
      ),
      GoRoute(
        path: '${AppRoutes.orders}/:orderId',
        name: 'orderDetail',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const OrderDetailPage(),
          type: TransitionRecommendations.drillDown,
        ),
      ),
      GoRoute(
        path: AppRoutes.admin,
        name: 'admin',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const AdminHomePage(),
          type: TransitionRecommendations.adminFlow,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminProducts,
        name: 'adminProducts',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const AdminProductsPage(),
          type: TransitionRecommendations.adminFlow,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminProductNew,
        name: 'adminProductNew',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const ProductFormPage(),
          type: TransitionRecommendations.drillDown,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminProductEdit,
        name: 'adminProductEdit',
        pageBuilder: (context, state) {
          final productId = state.pathParameters['productId'] ?? '';
          return createPageTransition(
            key: state.pageKey,
            child: ProductFormPage(productId: productId),
            type: TransitionRecommendations.drillDown,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.adminSeed,
        name: 'adminSeed',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const SeedDemoPage(),
          type: TransitionRecommendations.adminFlow,
        ),
      ),
      GoRoute(
        path: AppRoutes.adminOrders,
        name: 'adminOrders',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: const AdminOrdersPage(),
          type: TransitionRecommendations.adminFlow,
        ),
      ),
      // Catch-all route for unknown paths (404 page)
      GoRoute(
        path: '/:path*',
        name: 'notFound',
        pageBuilder: (context, state) => createPageTransition(
          key: state.pageKey,
          child: ErrorState(
            message: "The page you're looking for doesn't exist.",
            icon: Icons.error_outline,
            onRetry: () => context.go(AppRoutes.catalog),
            retryLabel: 'Go to catalog',
          ),
          type: TransitionRecommendations.modal,
        ),
      ),
    ],
    // Auth-based redirect hook for story 1.5 / 7.9
    // Uses declarative route classification for clean, maintainable logic.
    redirect: (context, state) {
      // Wrap in try-catch to prevent crashes on routing errors
      try {
        final authController = context.read<AuthController>();

        // If an auth operation is in progress (e.g., signOut loading), skip redirect
        // to avoid flashing to login page on public routes during the transition.
        // The stream listener will trigger a proper redirect once the auth state settles.
        if (authController.isLoading) {
          return null;
        }

        final isSignedIn = authController.isSignedIn;
        final appUser = authController.currentAppUser;
        final isAdmin = appUser?.isAdmin == true;
        final role = isAdmin
            ? UserRole.admin
            : isSignedIn
                ? UserRole.customer
                : UserRole.guest;

        final location = state.uri.path;
        final returnTo = state.uri.queryParameters['returnTo'];

        // Classify the route once for clean logic
        final classification = AppRoutes.classifyRoute(location);

        // Determine redirect target and reason
        String? redirectTarget;
        String? redirectReason;

        // Handle returnTo parameter on login page for unauthenticated users
        if (location == AppRoutes.login && returnTo != null && !isSignedIn) {
          return null; // Allow login page to handle returnTo after successful auth
        }

        // Authenticated users on login page: allow them to stay if they want to switch accounts
        // (e.g., customer trying to access admin route -> login as admin)
        if (location == AppRoutes.login && isSignedIn) {
          final isReturnToGuarded = returnTo != null && AppRoutes.isGuardedRoute(returnTo);
          final isReturnToAdmin = returnTo != null && AppRoutes.isAdminRoute(returnTo);
          if (isReturnToGuarded || isReturnToAdmin) {
            // Allow non-admin users to access login page when returnTo is admin route
            // so they can log in as admin
            if (isReturnToAdmin && !isAdmin) {
              return null; // Stay on login page to allow account switch
            }
            redirectTarget = returnTo;
            redirectReason = 'post_login_redirect';
          } else {
            redirectTarget = AppRoutes.catalog;
            redirectReason = 'authenticated_login_redirect';
          }
        }

        // Splash page: always redirect to catalog (or returnTo for authenticated users)
        if (location == AppRoutes.splash) {
          if (!isSignedIn) {
            redirectTarget = AppRoutes.catalog;
            redirectReason = 'splash_unauthenticated';
          } else {
            // Authenticated: go to returnTo if valid guarded route, else catalog
            if (returnTo != null && AppRoutes.isGuardedRoute(returnTo)) {
              if (AppRoutes.isAdminRoute(returnTo) && !isAdmin) {
                redirectTarget = AppRoutes.catalog;
                redirectReason = 'customer_blocked_admin_returnTo';
              } else {
                redirectTarget = returnTo;
                redirectReason = 'splash_returnTo';
              }
            } else {
              redirectTarget = AppRoutes.catalog;
              redirectReason = 'splash_authenticated';
            }
          }
        }

        // Handle based on route classification
        if (redirectTarget == null) {
          switch (classification) {
            case RouteClassification.public:
              // Public routes always allowed
              break;

            case RouteClassification.guarded:
              // Guarded routes require authentication
              if (!isSignedIn) {
                // Unauthenticated: redirect to login with returnTo
                final encodedReturnTo = Uri.encodeComponent(location);
                redirectTarget = '${AppRoutes.login}?returnTo=$encodedReturnTo';
                redirectReason = 'unauthenticated';
              } else {
                // Authenticated: handle order detail ownership check
                if (AppRoutes.isOrderDetailRoute(location)) {
                  if (isAdmin) {
                    // Admin can access any order
                  } else {
                    // For authenticated non-admin users, check order ownership asynchronously
                    final userId = authController.user?.uid ?? '';
                    if (userId.isNotEmpty) {
                      final orderId = AppRoutes.extractOrderId(location);
                      if (orderId != null) {
                        final orderRepo = context.read<OrderRepositoryInterface>();
                        // Return a Future for the async ownership check
                        return orderRepo.isOrderOwner(orderId, userId).then((isOwner) {
                          if (isOwner) {
                            return null; // Owner can access
                          }
                          // Not owner: redirect to orders with unauthorized message
                          return '${AppRoutes.orders}?unauthorized=order_detail';
                        });
                      }
                    }
                    // If we can't determine ownership (no userId), redirect to orders
                    redirectTarget = '${AppRoutes.orders}?unauthorized=order_detail';
                    redirectReason = 'unauthorized_order_access';
                  }
                }
                // Other guarded routes (checkout, orders list) allowed for authenticated users
              }
              break;

            case RouteClassification.admin:
              // Admin routes require authentication + admin role
              if (!isSignedIn) {
                // Unauthenticated: redirect to login with returnTo
                final encodedReturnTo = Uri.encodeComponent(location);
                redirectTarget = '${AppRoutes.login}?returnTo=$encodedReturnTo';
                redirectReason = 'unauthenticated_admin';
              } else if (!isAdmin) {
                // Authenticated customer (or role fetch failed — fail closed to customer)
                // redirected to login with returnTo preserving the admin route,
                // and admin_required flag for snackbar
                final encodedReturnTo = Uri.encodeComponent(location);
                redirectTarget = '${AppRoutes.login}?returnTo=$encodedReturnTo&admin_required=true';
                redirectReason = 'customer_not_admin';
              }
              // Admin can access
              break;

            case RouteClassification.unknown:
              // Unknown routes: let catch-all route handle it (404)
              break;
          }
        }

        // FALLBACK: If we're on splash and somehow no redirect was set, force catalog
        // This handles edge cases where auth state isn't ready yet or an early return happened
        if (redirectTarget == null && location == AppRoutes.splash) {
          redirectTarget = AppRoutes.catalog;
          redirectReason = 'splash_fallback';
        }

        // Log redirect if one occurred
        if (redirectTarget != null) {
          analytics.logRedirect(
            fromRoute: location,
            toRoute: redirectTarget,
            reason: redirectReason ?? 'redirect',
            role: role,
          );
        }

        return redirectTarget;
      } catch (e, stackTrace) {
        // Log error but don't crash - return null to allow current route
        // FALLBACK: If error on splash, redirect to catalog instead of staying stuck
        final location = state.uri.path;
        if (location == AppRoutes.splash) {
          analytics.logError(
            route: location,
            error: e.toString(),
            attemptedRoute: location,
            role: UserRole.guest,
            metadata: {'stackTrace': stackTrace.toString()},
          );
          return AppRoutes.catalog;
        }
        final authController = context.read<AuthController>();
        final role = authController.isSignedIn
            ? (authController.currentAppUser?.isAdmin == true
                ? UserRole.admin
                : UserRole.customer)
            : UserRole.guest;
        analytics.logError(
          route: state.uri.path,
          error: e.toString(),
          attemptedRoute: state.uri.path,
          role: role,
          metadata: {'stackTrace': stackTrace.toString()},
        );
        return null;
      }
    },
  );
}

/// Splash page shown on cold start.
///
/// Paints on the theme surface and waits for the redirect hook to handle
/// initial routing based on auth state. No auto-navigation to avoid
/// overriding auth-based routing decisions.
class _SplashPage extends StatefulWidget {
  const _SplashPage();

  @override
  State<_SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<_SplashPage> {
  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.computer_outlined,
              size: 80,
              color: colors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Computer Shop',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
