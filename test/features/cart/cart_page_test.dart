/// Widget tests for CartPage.
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_shop/features/cart/cart_page.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/features/cart/cart_item.dart';
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart';
import 'package:go_router/go_router.dart';

/// Test page for catalog route
class _TestCatalogPage extends StatelessWidget {
  const _TestCatalogPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Catalog')));
  }
}

/// Test page for checkout route
class _TestCheckoutPage extends StatelessWidget {
  const _TestCheckoutPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Checkout')));
  }
}

/// Test page for login route
class _TestLoginPage extends StatelessWidget {
  const _TestLoginPage({required this.returnTo});

  final String? returnTo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text('Login Page - returnTo: $returnTo')));
  }
}

void main() {
  group('CartPage', () {
    late CartController cartController;
    late GoRouter router;

    setUp(() {
      // Initialize SharedPreferences with empty values for each test
      SharedPreferences.setMockInitialValues({});
      cartController = CartController();

      router = GoRouter(
        initialLocation: AppRoutes.cart,
        routes: [
          GoRoute(
            path: AppRoutes.catalog,
            name: 'catalog',
            builder: (context, state) => const _TestCatalogPage(),
          ),
          GoRoute(
            path: AppRoutes.cart,
            name: 'cart',
            builder: (context, state) => const CartPage(),
          ),
          GoRoute(
            path: AppRoutes.checkout,
            name: 'checkout',
            builder: (context, state) => const _TestCheckoutPage(),
          ),
          GoRoute(
            path: AppRoutes.login,
            name: 'login',
            builder: (context, state) => _TestLoginPage(returnTo: state.uri.queryParameters['returnTo']),
          ),
        ],
      );
    });

    tearDown(() {
      cartController.dispose();
    });

    Widget buildTestWidget() {
      return ChangeNotifierProvider<CartController>.value(
        value: cartController,
        child: MaterialApp.router(
          routerConfig: router,
        ),
      );
    }

    testWidgets('empty cart shows empty state with Browse products button',
        (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify empty state
      expect(find.text('Your cart is empty'), findsOneWidget);
      expect(find.text('Add products from the catalog to get started'), findsOneWidget);
      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);

      // Verify Browse products button
      final browseButton = find.widgetWithText(AppButton, 'Browse products');
      expect(browseButton, findsOneWidget);

      // Tap Browse products - should navigate to catalog
      await tester.tap(browseButton);
      await tester.pumpAndSettle();
      expect(find.byType(_TestCatalogPage), findsOneWidget);
    });

    testWidgets('cart with items renders lines correctly', (tester) async {
      // Add items to cart
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: 'https://example.com/laptop.jpg',
        stock: 10,
      );
      cartController.add(
        productId: 'prod-2',
        name: 'Test Mouse',
        brand: 'TestBrand',
        price: 50,
        imageUrl: null,
        stock: 20,
      );
      // Increment laptop quantity to 2
      cartController.increment('prod-1');

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify both items are shown
      expect(find.text('Test Laptop'), findsOneWidget);
      expect(find.text('TestBrand'), findsAtLeastNWidgets(2));
      expect(find.text('Test Mouse'), findsOneWidget);

      // Verify quantities
      expect(find.text('2'), findsWidgets); // qty for laptop
      expect(find.text('1'), findsWidgets); // qty for mouse

      // Verify CompactPriceTag widgets exist (2 per line = 4 total):
      // Line 1 (laptop): unit price "1 000,000 DT" + line total "2 000,000 DT"
      // Line 2 (mouse): unit price "50,000 DT" + line total "50,000 DT"
      expect(find.byType(CompactPriceTag), findsNWidgets(4));

      // Verify order total - uses PriceTag (titleMedium style)
      expect(find.text('Order total'), findsOneWidget);
      expect(find.widgetWithText(PriceTag, '2 050,000 DT'), findsOneWidget);
    });

    testWidgets('increment button increases quantity and updates totals',
        (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Initially: 2 CompactPriceTag widgets (unit price + line total)
      expect(find.byType(CompactPriceTag), findsNWidgets(2));

      // Find and tap increment button for the first item
      final incrementButton = find.byIcon(Icons.add).first;
      await tester.tap(incrementButton);
      await tester.pumpAndSettle();

      // Verify quantity increased to 2
      expect(find.text('2'), findsWidgets);
      // Still 2 CompactPriceTag widgets but line total changed
      expect(find.byType(CompactPriceTag), findsNWidgets(2));
      // Order total updated
      expect(find.widgetWithText(PriceTag, '2 000,000 DT'), findsOneWidget);
    });

    testWidgets('decrement to zero removes line immediately', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Find and tap decrement button
      final decrementButton = find.byIcon(Icons.remove).first;
      await tester.tap(decrementButton);
      await tester.pumpAndSettle();

      // Verify line removed - should show empty state
      expect(find.text('Your cart is empty'), findsOneWidget);
    });

    testWidgets('remove button removes line immediately', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );
      cartController.increment('prod-1'); // qty = 2

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Find and tap remove button (delete_outline icon)
      final removeButton = find.byIcon(Icons.delete_outline).first;
      await tester.tap(removeButton);
      await tester.pumpAndSettle();

      // Verify line removed - should show empty state
      expect(find.text('Your cart is empty'), findsOneWidget);
    });

    testWidgets('checkout button disabled when cart is empty', (tester) async {
      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify checkout button is not present (empty cart shows no bottom bar)
      expect(find.widgetWithText(AppButton, 'Proceed to checkout'), findsNothing);
    });

    testWidgets('checkout button enabled when cart has items', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify checkout button is present and enabled
      final checkoutButton = find.widgetWithText(AppButton, 'Proceed to checkout');
      expect(checkoutButton, findsOneWidget);

      // Tap checkout - should navigate to login page with returnTo
      await tester.tap(checkoutButton);
      await tester.pumpAndSettle();
      expect(find.textContaining('Login Page'), findsOneWidget);
      expect(find.textContaining('returnTo:'), findsOneWidget);
    });

    testWidgets('cart page shows cart title', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 10,
      );

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Verify cart page title
      expect(find.text('Cart'), findsOneWidget);
    });

    testWidgets('increment disabled at stock cap', (tester) async {
      cartController.add(
        productId: 'prod-1',
        name: 'Test Laptop',
        brand: 'TestBrand',
        price: 1000,
        imageUrl: null,
        stock: 2,
      );
      cartController.increment('prod-1'); // qty = 2 (at stock cap)

      await tester.pumpWidget(buildTestWidget());
      await tester.pumpAndSettle();

      // Find increment button - should be disabled (no onPressed)
      // The Icon is inside IconButton, so find the IconButton ancestor
      final incrementIcon = find.byIcon(Icons.add).first;
      final incrementButton = find.ancestor(
        of: incrementIcon,
        matching: find.byType(IconButton),
      ).first;
      final iconButton = tester.widget<IconButton>(incrementButton);
      expect(iconButton.onPressed, isNull);
    });
  });
}