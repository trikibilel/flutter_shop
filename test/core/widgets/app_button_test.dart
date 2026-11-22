/// Tests for [AppButton] widget.
///
/// Verifies the I/O matrix behaviors:
/// - Loading state shows spinner and ignores taps
/// - Different styles render correctly
/// - Full width option works
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';

void main() {
  group('AppButton', () {
    testWidgets('renders label when not loading', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(label: 'Test Button', onPressed: () {}),
        ),
      );

      expect(find.text('Test Button'), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets('shows spinner and disables tap when loading', (WidgetTester tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Test Button',
            onPressed: () => tapped = true,
            isLoading: true,
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Test Button'), findsNothing);

      // Tap should not trigger callback
      await tester.tap(find.byType(AppButton));
      expect(tapped, isFalse);
    });

    testWidgets('primary style uses FilledButton', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Primary',
            onPressed: () {},
            style: AppButtonStyle.primary,
          ),
        ),
      );

      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('secondary style uses FilledButton.tonal', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Secondary',
            onPressed: () {},
            style: AppButtonStyle.secondary,
          ),
        ),
      );

      expect(find.byType(FilledButton), findsOneWidget);
    });

    testWidgets('outline style uses OutlinedButton', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Outline',
            onPressed: () {},
            style: AppButtonStyle.outline,
          ),
        ),
      );

      expect(find.byType(OutlinedButton), findsOneWidget);
    });

    testWidgets('text style uses TextButton', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Text',
            onPressed: () {},
            style: AppButtonStyle.text,
          ),
        ),
      );

      expect(find.byType(TextButton), findsOneWidget);
    });

    testWidgets('isFullWidth expands to full width', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'Full Width',
            onPressed: () {},
            isFullWidth: true,
          ),
        ),
      );

      // Find the SizedBox that wraps the button when isFullWidth is true
      final SizedBox sizedBox = tester.widget(find.byWidgetPredicate(
        (widget) => widget is SizedBox && widget.width == double.infinity,
      ));
      expect(sizedBox.width, double.infinity);
    });

    testWidgets('shows icon when provided', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(
            label: 'With Icon',
            onPressed: () {},
            icon: const Icon(Icons.add),
          ),
        ),
      );

      expect(find.byIcon(Icons.add), findsOneWidget);
    });

    testWidgets('disabled when onPressed is null', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          AppButton(label: 'Disabled', onPressed: null),
        ),
      );

      final FilledButton button = tester.widget(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });
  });
}

/// Helper to wrap widget in MaterialApp with router for context.go()
Widget _buildTestApp(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}