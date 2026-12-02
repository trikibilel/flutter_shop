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

/// Route path constants for type-safe navigation.
class AppRoutes {
  AppRoutes._();

  // Public routes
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
  static const String admin = '/admin';
  static const String adminProducts = '/admin/products';
  static const String adminProductNew = '/admin/products/new';
  static const String adminProductEdit = '/admin/products/:productId/edit';
static const String adminSeed = '/admin/seed';
static const String adminOrders = '/admin/orders';

  /// Returns true if the route is a public route (accessible without auth).
  static bool isPublicRoute(String path) {
    // Check exact matches first
    if (path == splash || path == catalog || path == cart || path == login || path == register || path == compare) {
      return true;
    }
    // Check if it's a product detail route (starts with /product/)
    if (path.startsWith('/product/')) {
      return true;
    }
    return false;
  }

  /// Returns true if the route is a guarded route (requires authentication).
  static bool isGuardedRoute(String path) {
    return path == checkout || path == orders || path == admin ||
        path.startsWith('/admin/');
  }

  /// Returns true if the route is an admin-only route.
  static bool isAdminRoute(String path) {
    return path == admin || path.startsWith('/admin/');
  }
}

/// Creates the [GoRouter] instance with all app routes and auth-based redirect.
///
/// Requires [authController] as [refreshListenable] so the redirect hook
/// re-evaluates when authentication state changes (e.g., sign in, sign out).
GoRouter createAppRouter({required AuthController authController}) {
  return GoRouter(
    refreshListenable: authController,
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const _SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        name: 'catalog',
        builder: (context, state) => const ProductCatalogPage(),
      ),
      GoRoute(
        path: AppRoutes.productDetail,
        name: 'productDetail',
        builder: (context, state) {
          final productId = state.pathParameters['productId'] ?? '';
          return ProductDetailPage(productId: productId);
        },
      ),
      GoRoute(
        path: AppRoutes.compare,
        name: 'compare',
        builder: (context, state) {
          final productId1 = state.uri.queryParameters['productId1'];
          final productId2 = state.uri.queryParameters['productId2'];
          return ComparePage(
            productId1: productId1,
            productId2: productId2,
          );
        },
      ),
      GoRoute(
        path: AppRoutes.cart,
        name: 'cart',
        builder: (context, state) => const CartPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
      // Placeholder routes for future stories — redirect will handle auth gating
      GoRoute(
        path: AppRoutes.checkout,
        name: 'checkout',
        builder: (context, state) => const CheckoutPage(),
      ),
      GoRoute(
        path: AppRoutes.orders,
        name: 'orders',
        builder: (context, state) => const OrdersPage(),
      ),
      GoRoute(
        path: '${AppRoutes.orders}/:orderId',
        name: 'orderDetail',
        builder: (context, state) => const OrderDetailPage(),
      ),
      GoRoute(
        path: AppRoutes.admin,
        name: 'admin',
        builder: (context, state) => const AdminHomePage(),
      ),
      GoRoute(
        path: AppRoutes.adminProducts,
        name: 'adminProducts',
        builder: (context, state) => const AdminProductsPage(),
      ),
      GoRoute(
        path: AppRoutes.adminProductNew,
        name: 'adminProductNew',
        builder: (context, state) => const ProductFormPage(),
      ),
      GoRoute(
        path: AppRoutes.adminProductEdit,
        name: 'adminProductEdit',
        builder: (context, state) {
          final productId = state.pathParameters['productId'] ?? '';
          return ProductFormPage(productId: productId);
        },
      ),
      GoRoute(
        path: AppRoutes.adminSeed,
        name: 'adminSeed',
        builder: (context, state) => const SeedDemoPage(),
      ),
      GoRoute(
        path: AppRoutes.adminOrders,
        name: 'adminOrders',
        builder: (context, state) => const AdminOrdersPage(),
      ),
    ],
    // Auth-based redirect hook for story 1.5
    redirect: (context, state) {
      final authController = context.read<AuthController>();
      final isSignedIn = authController.isSignedIn;
      final appUser = authController.currentAppUser;
      final isAdmin = appUser?.isAdmin == true;

      final location = state.uri.path;
      final returnTo = state.uri.queryParameters['returnTo'];

      // Handle returnTo parameter on login page for unauthenticated users
      if (location == AppRoutes.login && returnTo != null && !isSignedIn) {
        return null; // Allow login page to handle returnTo after successful auth
      }

      // Authenticated users on login page: redirect to returnTo or catalog
      if (location == AppRoutes.login && isSignedIn) {
        if (returnTo != null && AppRoutes.isGuardedRoute(returnTo)) {
          if (AppRoutes.isAdminRoute(returnTo) && !isAdmin) {
            return AppRoutes.catalog;
          }
          return returnTo;
        }
        return AppRoutes.catalog;
      }

      // Splash page: always redirect to catalog (or returnTo for authenticated users)
      if (location == AppRoutes.splash) {
        if (!isSignedIn) {
          return AppRoutes.catalog;
        }
        // Authenticated: go to returnTo if valid guarded route, else catalog
        if (returnTo != null && AppRoutes.isGuardedRoute(returnTo)) {
          if (AppRoutes.isAdminRoute(returnTo) && !isAdmin) {
            return AppRoutes.catalog; // Customer can't access admin
          }
          return returnTo;
        }
        return AppRoutes.catalog;
      }

      // Unauthenticated users
      if (!isSignedIn) {
        // Allow public routes (catalog, login, register)
        if (AppRoutes.isPublicRoute(location)) {
          return null;
        }
        // Redirect guarded routes to login with returnTo
        if (AppRoutes.isGuardedRoute(location)) {
          final encodedReturnTo = Uri.encodeComponent(location);
          return '${AppRoutes.login}?returnTo=$encodedReturnTo';
        }
        // Unknown route: default-deny for security
        throw AssertionError('Unclassified route: $location');
      }

      // Authenticated users
      // Admin routes: only admins allowed
      if (AppRoutes.isAdminRoute(location)) {
        if (isAdmin) {
          return null; // Admin can access
        }
        // Customer (or role fetch failed — fail closed to customer) redirected to catalog
        return AppRoutes.catalog;
      }

      // All other known routes allowed for authenticated users
      // Unknown route: default-deny for security
      if (!AppRoutes.isPublicRoute(location) && !AppRoutes.isGuardedRoute(location) && !AppRoutes.isAdminRoute(location)) {
        throw AssertionError('Unclassified route: $location');
      }
      return null;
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

/// Placeholder page for guarded routes (checkout, orders, admin).
///
/// This is shown when an authenticated user with correct role accesses
/// a guarded route. In future stories, these will be replaced with
/// real implementations.
class _GuardedPlaceholderPage extends StatelessWidget {
  const _GuardedPlaceholderPage({required this.routeName});

  final String routeName;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // Use context.select to avoid rebuilds on auth state changes unrelated to isSignedIn
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);

    return Scaffold(
      appBar: AppBar(
        title: Text(routeName[0].toUpperCase() + routeName.substring(1)),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.catalog),
        ),
        actions: [
          if (isSignedIn)
            IconButton(
              icon: const Icon(Icons.logout_outlined),
              tooltip: 'Logout',
              onPressed: () {
                context.read<AuthController>().signOut();
                context.read<CartController>().clear();
              },
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                routeName == 'admin'
                    ? Icons.admin_panel_settings_outlined
                    : routeName == 'checkout'
                        ? Icons.shopping_cart_checkout_outlined
                        : Icons.receipt_long_outlined,
                size: 64,
                color: colors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                '${routeName[0].toUpperCase() + routeName.substring(1)} Page',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Implementation coming in a future story.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}