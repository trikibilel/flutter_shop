/// Material 3 theme configuration for the Computer Shop app.
///
/// This is the single source of truth for all colours, typography, and
/// component themes. No colour literals should appear outside this file and
/// [app_tokens.dart].
library;

import 'package:flutter/material.dart';
import 'app_tokens.dart';

/// The seed colour for the app's colour scheme (deep blue).
const Color _kSeedColor = Color(0xFF1E3A8A);

/// Builds the light [ThemeData] for the app.
ThemeData buildAppTheme() {
  final ColorScheme colorScheme = ColorScheme.fromSeed(
    seedColor: _kSeedColor,
    brightness: Brightness.light,
  );

  final TextTheme textTheme = _buildTextTheme(colorScheme);

  return ThemeData(
    useMaterial3: true,
    colorScheme: colorScheme,
    textTheme: textTheme,
    scaffoldBackgroundColor: colorScheme.surface,
    appBarTheme: _buildAppBarTheme(colorScheme),
    cardTheme: _buildCardTheme(colorScheme),
    elevatedButtonTheme: _buildElevatedButtonTheme(colorScheme),
    filledButtonTheme: _buildFilledButtonTheme(colorScheme),
    outlinedButtonTheme: _buildOutlinedButtonTheme(colorScheme),
    textButtonTheme: _buildTextButtonTheme(colorScheme),
    inputDecorationTheme: _buildInputDecorationTheme(colorScheme),
    dividerTheme: _buildDividerTheme(colorScheme),
    chipTheme: _buildChipTheme(colorScheme),
    progressIndicatorTheme: _buildProgressIndicatorTheme(colorScheme),
  );
}

/// Builds a tuned text theme using the system font with Material 3 scale.
TextTheme _buildTextTheme(ColorScheme colorScheme) {
  const String fontFamily = 'Roboto'; // System font

  return TextTheme(
    displayLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 57,
      fontWeight: FontWeight.w400,
      letterSpacing: -0.25,
      height: 1.12,
      color: colorScheme.onSurface,
    ),
    displayMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 45,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.16,
      color: colorScheme.onSurface,
    ),
    displaySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 36,
      fontWeight: FontWeight.w400,
      letterSpacing: 0,
      height: 1.22,
      color: colorScheme.onSurface,
    ),
    headlineLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 32,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.25,
      color: colorScheme.onSurface,
    ),
    headlineMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 28,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.29,
      color: colorScheme.onSurface,
    ),
    headlineSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 24,
      fontWeight: FontWeight.w600,
      letterSpacing: 0,
      height: 1.33,
      color: colorScheme.onSurface,
    ),
    titleLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 22,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.27,
      color: colorScheme.onSurface,
    ),
    titleMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.15,
      height: 1.5,
      color: colorScheme.onSurface,
    ),
    titleSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
      height: 1.43,
      color: colorScheme.onSurface,
    ),
    bodyLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 16,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.5,
      height: 1.5,
      color: colorScheme.onSurface,
    ),
    bodyMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.25,
      height: 1.43,
      color: colorScheme.onSurface,
    ),
    bodySmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w400,
      letterSpacing: 0.4,
      height: 1.33,
      color: colorScheme.onSurfaceVariant,
    ),
    labelLarge: TextStyle(
      fontFamily: fontFamily,
      fontSize: 14,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.1,
      height: 1.43,
      color: colorScheme.onSurface,
    ),
    labelMedium: TextStyle(
      fontFamily: fontFamily,
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.5,
      height: 1.33,
      color: colorScheme.onSurface,
    ),
    labelSmall: TextStyle(
      fontFamily: fontFamily,
      fontSize: 11,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.5,
      height: 1.45,
      color: colorScheme.onSurfaceVariant,
    ),
  );
}

/// AppBar theme with flat look (elevation ≤ 1).
AppBarTheme _buildAppBarTheme(ColorScheme colorScheme) {
  return AppBarTheme(
    elevation: AppTokens.elevationLow,
    scrolledUnderElevation: AppTokens.elevationLow,
    surfaceTintColor: Colors.transparent,
    backgroundColor: colorScheme.surface,
    foregroundColor: colorScheme.onSurface,
    titleTextStyle: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 22,
      fontWeight: FontWeight.w500,
      letterSpacing: 0,
      height: 1.27,
      color: colorScheme.onSurface,
    ),
    centerTitle: false,
  );
}

/// Card theme with 16dp radius and elevation ≤ 1.
CardThemeData _buildCardTheme(ColorScheme colorScheme) {
  return CardThemeData(
    elevation: AppTokens.elevationLow,
    surfaceTintColor: Colors.transparent,
    color: colorScheme.surfaceContainerLow,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusCard),
    ),
    margin: EdgeInsets.zero,
  );
}

/// Elevated button theme with 12dp radius.
ElevatedButtonThemeData _buildElevatedButtonTheme(ColorScheme colorScheme) {
  return ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      elevation: AppTokens.elevationNone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      ),
    ),
  );
}

/// Filled button theme with 12dp radius.
FilledButtonThemeData _buildFilledButtonTheme(ColorScheme colorScheme) {
  return FilledButtonThemeData(
    style: FilledButton.styleFrom(
      elevation: AppTokens.elevationNone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      minimumSize: const Size(0, 48),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      ),
    ),
  );
}

/// Outlined button theme with 12dp radius.
OutlinedButtonThemeData _buildOutlinedButtonTheme(ColorScheme colorScheme) {
  return OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      elevation: AppTokens.elevationNone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceLg,
        vertical: AppTokens.spaceMd,
      ),
      minimumSize: const Size(0, 48),
      side: BorderSide(color: colorScheme.outline, width: 1),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      ),
    ),
  );
}

/// Text button theme.
TextButtonThemeData _buildTextButtonTheme(ColorScheme colorScheme) {
  return TextButtonThemeData(
    style: TextButton.styleFrom(
      elevation: AppTokens.elevationNone,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceSm,
      ),
      minimumSize: const Size(0, 40),
      textStyle: const TextStyle(
        fontFamily: 'Roboto',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        letterSpacing: 0.1,
      ),
    ),
  );
}

/// Input decoration theme with 12dp radius.
InputDecorationTheme _buildInputDecorationTheme(ColorScheme colorScheme) {
  final OutlineInputBorder border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(AppTokens.radiusControl),
    borderSide: BorderSide(color: colorScheme.outline, width: 1),
  );

  return InputDecorationTheme(
    filled: true,
    // ignore: deprecated_member_use
        fillColor: colorScheme.surfaceContainerHighest.withOpacity(0.5),
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: colorScheme.primary, width: 2),
    ),
    errorBorder: border.copyWith(
      borderSide: BorderSide(color: colorScheme.error, width: 1),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: colorScheme.error, width: 2),
    ),
    contentPadding: const EdgeInsets.symmetric(
      horizontal: AppTokens.spaceLg,
      vertical: AppTokens.spaceMd,
    ),
    labelStyle: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 16,
      fontWeight: FontWeight.w400,
      color: colorScheme.onSurfaceVariant,
    ),
    hintStyle: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 16,
      fontWeight: FontWeight.w400,
      // ignore: deprecated_member_use
            color: colorScheme.onSurfaceVariant.withOpacity(0.6),
    ),
  );
}

/// Divider theme.
DividerThemeData _buildDividerTheme(ColorScheme colorScheme) {
  return DividerThemeData(
    color: colorScheme.outlineVariant,
    thickness: 1,
    space: AppTokens.spaceLg,
  );
}

/// Chip theme.
ChipThemeData _buildChipTheme(ColorScheme colorScheme) {
  return ChipThemeData(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTokens.radiusControl),
    ),
    side: BorderSide(color: colorScheme.outline, width: 1),
    labelStyle: TextStyle(
      fontFamily: 'Roboto',
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: colorScheme.onSurface,
    ),
    padding: const EdgeInsets.symmetric(
      horizontal: AppTokens.spaceMd,
      vertical: AppTokens.spaceXs,
    ),
  );
}

/// Progress indicator theme.
ProgressIndicatorThemeData _buildProgressIndicatorTheme(ColorScheme colorScheme) {
  return ProgressIndicatorThemeData(
    color: colorScheme.primary,
    linearTrackColor: colorScheme.surfaceContainerHighest,
    circularTrackColor: colorScheme.surfaceContainerHighest,
  );
}