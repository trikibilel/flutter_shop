/// Root app widget with Material 3 theme and router configuration.
///
/// This replaces the default `MaterialApp` with `MaterialApp.router`
/// and wires the design system theme and go_router.
library;

import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'routing/app_router.dart';

/// The root application widget.
class ShopApp extends StatelessWidget {
  /// Creates the [ShopApp].
  const ShopApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Computer Shop',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: createAppRouter(),
    );
  }
}