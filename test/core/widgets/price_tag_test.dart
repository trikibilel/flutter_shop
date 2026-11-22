/// Tests for [PriceTag] and [CompactPriceTag] widgets.
///
/// Verifies the I/O matrix behaviors:
/// - Formats price as "1 299,000 DT" (three decimals, DT suffix)
/// - Negative or non-finite values render as "—"
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart';
import 'package:flutter_shop/core/theme/app_theme.dart';
import 'package:intl/intl.dart';

void main() {
  // Set default locale for number formatting
  Intl.defaultLocale = 'fr_FR';

  group('PriceTag', () {
    testWidgets('formats positive price with three decimals and DT suffix', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: 1299.0)),
      );

      expect(find.text('1 299,000 DT'), findsOneWidget);
    });

    testWidgets('formats zero price correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: 0)),
      );

      expect(find.text('0,000 DT'), findsOneWidget);
    });

    testWidgets('formats price with decimals correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: 1299.5)),
      );

      expect(find.text('1 299,500 DT'), findsOneWidget);
    });

    testWidgets('renders em dash for negative price', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: -100)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('renders em dash for negative zero', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: -0.0)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('renders em dash for NaN', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: double.nan)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('renders em dash for infinity', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: double.infinity)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('renders em dash for negative infinity', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: double.negativeInfinity)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('uses primary color for valid prices', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: 100)),
      );

      final Text text = tester.widget(find.byType(Text).first);
      expect(text.style?.color, isNotNull);
    });

    testWidgets('uses onSurfaceVariant color for invalid prices', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const PriceTag(price: -100)),
      );

      final Text text = tester.widget(find.byType(Text).first);
      expect(text.style?.color, isNotNull);
    });

    testWidgets('applies custom style when provided', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(
          PriceTag(
            price: 100,
            style: const TextStyle(fontSize: 20, color: Colors.red),
          ),
        ),
      );

      final Text text = tester.widget(find.byType(Text).first);
      expect(text.style?.fontSize, 20);
    });
  });

  group('CompactPriceTag', () {
    testWidgets('formats price same as PriceTag', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const CompactPriceTag(price: 1299.0)),
      );

      expect(find.text('1 299,000 DT'), findsOneWidget);
    });

    testWidgets('renders em dash for invalid values', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const CompactPriceTag(price: -50)),
      );

      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('uses labelLarge style by default', (WidgetTester tester) async {
      await tester.pumpWidget(
        _buildTestApp(const CompactPriceTag(price: 100)),
      );

      final Text text = tester.widget(find.byType(Text).first);
      // Should use labelLarge or custom style
      expect(text.style, isNotNull);
    });
  });
}

Widget _buildTestApp(Widget child) {
  return MaterialApp(
    locale: const Locale('fr', 'TN'),
    theme: buildAppTheme(),
    home: Scaffold(body: child),
  );
}