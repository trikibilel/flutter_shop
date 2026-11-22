/// Formatting utilities for the Computer Shop app.
///
/// Keeps formatting logic out of widgets and provides a single source of
/// truth for number/currency formatting.
library;

/// Maximum safe integer for precise double conversion (2^53 - 1).
const int _kMaxSafeInt = 9007199254740991;

/// Formats a price in TND (Tunisian Dinar) with three decimal places
/// and the 'DT' suffix using Tunisian number format (space thousands,
/// comma decimal).
///
/// Examples:
/// - `1299.0` → `1 299,000 DT` (Tunisian format: space thousands, comma decimal)
/// - `0` → `0,000 DT`
/// - Negative or non-finite values → `—`
String formatPriceTND(num? value) {
  if (value == null || !value.isFinite) {
    return '—';
  }

  // Check for negative values including negative zero (-0.0)
  final double doubleValue = value.toDouble();
  if (doubleValue < 0 || (doubleValue == 0 && doubleValue.isNegative)) {
    return '—';
  }

  // Handle large integers that exceed safe double precision
  if (value is int && value > _kMaxSafeInt) {
    return '${_formatBigInt(value)},000 DT';
  }

  // Format with Tunisian conventions: space thousands separator, comma decimal
  return '${_formatNumberWithTunisianFormat(value)} DT';
}

/// Formats a number with Tunisian conventions: space as thousands separator,
/// comma as decimal separator (3 decimal places for prices).
String _formatNumberWithTunisianFormat(num value) {
  final String stringValue = value.toStringAsFixed(3);
  final List<String> parts = stringValue.split('.');
  final String integerPart = parts[0];
  final String decimalPart = parts.length > 1 ? parts[1] : '000';

  // Add space thousands separators to integer part
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < integerPart.length; i++) {
    final int posFromRight = integerPart.length - i;
    buffer.write(integerPart[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write(' ');
    }
  }

  return '${buffer.toString()},$decimalPart';
}

/// Formats a large integer with space thousands separators (no decimals).
String _formatBigInt(int value) {
  final String sign = value < 0 ? '-' : '';
  final String absValue = value.abs().toString();
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < absValue.length; i++) {
    final int posFromRight = absValue.length - i;
    buffer.write(absValue[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write(' ');
    }
  }
  return '$sign${buffer.toString()}';
}

/// Formats a number with thousand separators (no decimals) using Tunisian format.
String formatNumber(num value) {
  // Handle large integers that exceed safe double precision
  if (value is int && value > _kMaxSafeInt) {
    return _formatBigInt(value);
  }

  final String stringValue = value.toStringAsFixed(0);
  final StringBuffer buffer = StringBuffer();
  for (int i = 0; i < stringValue.length; i++) {
    final int posFromRight = stringValue.length - i;
    buffer.write(stringValue[i]);
    if (posFromRight > 1 && posFromRight % 3 == 1) {
      buffer.write(' ');
    }
  }
  return buffer.toString();
}