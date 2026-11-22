/// Tests for [ErrorState] widget.
///
/// Verifies the I/O matrix behaviors:
/// - Shows error message and icon
/// - Retry button shown only when callback provided
/// - Retry button omitted when callback null
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';

void main() {
  group('ErrorState', () {
    testWidgets('renders icon and message', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const ErrorState(
            message: 'Something went wrong',
            icon: Icons.error_outline,
          ),
        ),
      );

      expect(find.byIcon(Icons.error_outline), findsOneWidget);
      expect(find.text('Something went wrong'), findsOneWidget);
    });

    testWidgets('shows retry button when onRetry provided', (WidgetTester tester) async {
      int retryCount = 0;
      await tester.pumpWidget(
        _buildTestApp(
          ErrorState(
            message: 'Error occurred',
            onRetry: () => retryCount++,
            retryLabel: 'Try Again',
          ),
        ),
      );

      expect(find.text('Try Again'), findsOneWidget);
      expect(find.byType(AppButton), findsOneWidget);

      await tester.tap(find.text('Try Again'));
      expect(retryCount, 1);

      // Tap again - should invoke callback again
      await tester.tap(find.text('Try Again'));
      expect(retryCount, 2);
    });

    testWidgets('omits retry button when onRetry is null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const ErrorState(
            message: 'Error occurred',
            onRetry: null,
          ),
        ),
      );

      expect(find.byType(AppButton), findsNothing);
    });

    testWidgets('uses custom icon size', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          const ErrorState(
            message: 'Error',
            iconSize: 60,
          ),
        ),
      );

      final Icon icon = tester.widget(find.byType(Icon));
      expect(icon.size, 60);
    });

    testWidgets('uses custom retry label', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          ErrorState(
            message: 'Error',
            onRetry: () {},
            retryLabel: 'Custom Retry',
          ),
        ),
      );

      expect(find.text('Custom Retry'), findsOneWidget);
    });
  });
}

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}