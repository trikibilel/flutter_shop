/// Root app widget with Material 3 theme, router, and auth configuration.
///
/// This replaces the default `MaterialApp` with `MaterialApp.router`
/// and wires the design system theme, go_router, and AuthController.
library;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'core/theme/app_theme.dart';
import 'data/repositories/auth_repository.dart' show AuthRepository, AuthRepositoryInterface;
import 'data/repositories/product_repository.dart' show ProductRepository, ProductRepositoryInterface;
import 'data/repositories/order_repository.dart' show OrderRepository, OrderRepositoryInterface;
import 'features/auth/auth_controller.dart' show AuthController;
import 'features/cart/cart_controller.dart' show CartController;
import 'features/compare/compare_controller.dart' show CompareController;
import 'routing/app_router.dart' show createAppRouter;
import 'routing/navigation_analytics.dart' show NavigationAnalytics;

/// The root application widget.
class ShopApp extends StatelessWidget {
  /// Creates the [ShopApp].
  const ShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<FirebaseAuth>(
          create: (_) => FirebaseAuth.instance,
        ),
        Provider<AuthRepositoryInterface>(
          create: (context) => AuthRepository(
            firebaseAuth: context.read<FirebaseAuth>(),
          ),
        ),
        ChangeNotifierProvider<ProductRepositoryInterface>(
          create: (_) => ProductRepository(),
        ),
        // OrderRepository provided as plain Provider (not ChangeNotifierProvider)
        // OrderRepository no longer extends ChangeNotifier (no observable state)
        Provider<OrderRepositoryInterface>(
          create: (_) => OrderRepository(),
        ),
        // CartController provided at app level so it survives route pushes/pops and logout
        // Must be before AuthController since AuthController depends on it
        ChangeNotifierProvider<CartController>(
          create: (_) => CartController(),
        ),
        ChangeNotifierProvider<AuthController>(
          create: (context) => AuthController(
            repository: context.read<AuthRepositoryInterface>(),
            cartController: context.read<CartController>(),
          ),
        ),
        // CompareController provided at app level so it survives route pushes/pops
        ChangeNotifierProvider<CompareController>(
          create: (_) => CompareController(),
        ),
        // NavigationAnalytics provided at app level for logging navigation events
        // Use ChangeNotifierProvider.value since it extends ChangeNotifier
        ChangeNotifierProvider<NavigationAnalytics>.value(
           value: NavigationAnalytics.instance,
        ),
      ],
      child: Consumer<AuthController>(
        builder: (context, authController, _) {
          return MaterialApp.router(
            title: 'Computer Shop',
            debugShowCheckedModeBanner: false,
            theme: buildAppTheme(),
            routerConfig: createAppRouter(
              authController: authController,
              navigationAnalytics: NavigationAnalytics.instance,
            ),
          );
        },
      ),
    );
  }
}