/// Spec row widget for product comparison.
///
/// Displays a label and two values side by side, highlighting differences.
library;

import 'package:flutter/material.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';

/// A spec row comparing two optional string values.
///
/// If both values are non-null and different, both are highlighted
/// with primary color and bold weight.
/// Missing values render as `—` in onSurfaceVariant color.
/// No highlight if one/both values are missing (equal or not comparable).
class CompareSpecRow extends StatelessWidget {
  /// Creates a [CompareSpecRow].
  ///
  /// [label] is the spec label (e.g., "CPU", "RAM").
  /// [value1] is the first product's value (nullable).
  /// [value2] is the second product's value (nullable).
  const CompareSpecRow({
    super.key,
    required this.label,
    required this.value1,
    required this.value2,
  });

  /// The spec label.
  final String label;

  /// First product's value.
  final String? value1;

  /// Second product's value.
  final String? value2;

  static const String _missingValue = '—';

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final displayValue1 = (value1?.isNotEmpty == true) ? value1! : _missingValue;
    final displayValue2 = (value2?.isNotEmpty == true) ? value2! : _missingValue;

    final bool isMissing1 = value1?.isNotEmpty != true;
    final bool isMissing2 = value2?.isNotEmpty != true;

    // Highlight if both present and different
    final bool shouldHighlight = !isMissing1 && !isMissing2 && value1 != value2;

    final TextStyle valueStyle = theme.textTheme.bodyMedium!.copyWith(
      color: isMissing1 ? colors.onSurfaceVariant : colors.onSurface,
      fontWeight: isMissing1 ? FontWeight.w400 : FontWeight.w500,
    );

    final TextStyle highlightedStyle = valueStyle.copyWith(
      color: colors.primary,
      fontWeight: FontWeight.w600,
    );

    final TextStyle finalStyle1 = shouldHighlight ? highlightedStyle : valueStyle;
    final TextStyle finalStyle2 = shouldHighlight ? highlightedStyle : valueStyle;

    // For missing values, use the non-highlighted style with onSurfaceVariant
    final TextStyle missingStyle = valueStyle;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          // First value
          Expanded(
            child: Text(
              displayValue1,
              style: isMissing1 ? missingStyle : finalStyle1,
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          // Second value
          Expanded(
            child: Text(
              displayValue2,
              style: isMissing2 ? missingStyle : finalStyle2,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}