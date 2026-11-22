/// Design tokens for the Computer Shop app.
///
/// All layout values (spacing, radii, elevation) are defined here to ensure
/// consistency across the app. No hardcoded layout values should appear in
/// widget code — import these tokens instead.
class AppTokens {
  AppTokens._();

  /// Base spacing unit in logical pixels (4dp).
  static const double spaceUnit = 4.0;

  /// Spacing scale derived from [spaceUnit].
  static const double spaceXs = spaceUnit; // 4
  static const double spaceSm = spaceUnit * 2; // 8
  static const double spaceMd = spaceUnit * 3; // 12
  static const double spaceLg = spaceUnit * 4; // 16
  static const double spaceXl = spaceUnit * 6; // 24

  /// Corner radii for controls and cards.
  static const double radiusControl = 12.0;
  static const double radiusCard = 16.0;

  /// Elevation values (max 1 per spec).
  static const double elevationNone = 0.0;
  static const double elevationLow = 1.0;
}