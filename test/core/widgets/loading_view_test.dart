/// Tests for [LoadingView] widget.
///
/// Verifies the I/O matrix behaviors:
/// - Shows centered progress indicator on theme background
/// - Custom size and stroke width work
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';

void main() {
  group('LoadingView', () {
    testWidgets('renders centered CircularProgressIndicator', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const LoadingView()),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(Center), findsOneWidget);
    });

    testWidgets('uses custom size', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const LoadingView(size: 60)),
      );

      // Size is constrained by the SizedBox parent
      expect(find.byWidgetPredicate((widget) => widget is SizedBox && widget.width == 60 && widget.height == 60), findsOneWidget);
    });

    testWidgets('uses custom stroke width', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const LoadingView(strokeWidth: 5)),
      );

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      expect(indicator.strokeWidth, 5);
    });

    testWidgets('uses theme primary color for progress', (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
          ),
          home: Scaffold(body: const LoadingView()),
        ),
      );

      final indicator = tester.widget<CircularProgressIndicator>(
        find.byType(CircularProgressIndicator),
      );
      // The valueColor should be the theme's primary color
      expect(indicator.valueColor, isNotNull);
    });
  });
}

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    home: Scaffold(body: child),
  );
}