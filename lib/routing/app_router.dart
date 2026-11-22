/// Router configuration for the Computer Shop app.
///
/// Defines routes for splash, catalog (guest landing), login, and register.
/// A placeholder redirect hook exists for story 1.5 to extend without restructuring.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../features/catalog/catalog_placeholder_page.dart';
import '../features/auth/login_placeholder_page.dart';
import '../features/auth/register_page.dart';

/// Route path constants for type-safe navigation.
class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String catalog = '/catalog';
  static const String login = '/login';
  static const String register = '/register';
}

/// Creates the [GoRouter] instance with all app routes.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: false,
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const _SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.catalog,
        name: 'catalog',
        builder: (context, state) => const CatalogPlaceholderPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginPlaceholderPage(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterPage(),
      ),
    ],
    // Placeholder redirect hook for story 1.5 (auth state).
    // When auth logic is added, this redirect will route based on session state.
    // Must not require moving routes — just extend this callback.
    redirect: (context, state) {
      // TODO(story 1.5): Implement auth-based redirect logic.
      // For now, allow all routes through (guest access to catalog).
      return null;
    },
  );
}

/// Splash page shown on cold start.
///
/// Paints on the theme surface and automatically navigates to catalog
/// after a brief delay. No white frame should appear after native launch.
class _SplashPage extends StatefulWidget {
  const _SplashPage();

  @override
  State<_SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<_SplashPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _navigateToCatalog());
  }

  Future<void> _navigateToCatalog() async {
    // Brief delay to show splash on theme surface
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) {
      context.go(AppRoutes.catalog);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.computer_outlined,
              size: 80,
              color: colors.primary,
            ),
            const SizedBox(height: 16),
            Text(
              'Computer Shop',
              style: theme.textTheme.headlineMedium?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}