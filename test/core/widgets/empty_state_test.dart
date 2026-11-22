/// Tests for [EmptyState] widget.
///
/// Verifies the I/O matrix behaviors:
/// - Shows icon, title, message
/// - Action button shown only when both actionLabel and onAction provided
/// - Action omitted when null
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';

void main() {
  group('EmptyState', () {
    testWidgets('renders icon, title, and message', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const EmptyState(
            title: 'No Items',
            message: 'Your cart is empty',
            icon: Icons.shopping_cart_outlined,
          ),
        ),
      );

      expect(find.byIcon(Icons.shopping_cart_outlined), findsOneWidget);
      expect(find.text('No Items'), findsOneWidget);
      expect(find.text('Your cart is empty'), findsOneWidget);
    });

    testWidgets('shows action button when both label and callback provided', (WidgetTester tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        _buildTestApp(
          EmptyState(
            title: 'No Items',
            message: 'Your cart is empty',
            actionLabel: 'Shop Now',
            onAction: () => tapped = true,
          ),
        ),
      );

      expect(find.text('Shop Now'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);

      await tester.tap(find.text('Shop Now'));
      expect(tapped, isTrue);
    });

    testWidgets('omits action button when actionLabel is null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          EmptyState(
            title: 'No Items',
            message: 'Your cart is empty',
            actionLabel: null,
            onAction: () {},
          ),
        ),
      );

      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('omits action button when onAction is null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const EmptyState(
            title: 'No Items',
            message: 'Your cart is empty',
            actionLabel: 'Shop Now',
            onAction: null,
          ),
        ),
      );

      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('omits action button when both are null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const EmptyState(
            title: 'No Items',
            message: 'Your cart is empty',
          ),
        ),
      );

      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('uses custom icon size and spacing', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const EmptyState(
            title: 'Title',
            message: 'Message',
            iconSize: 80,
            spacing: 32,
          ),
        ),
      );

      final Icon icon = tester.widget(find.byType(Icon));
      expect(icon.size, 80);
    });
  });
}

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}