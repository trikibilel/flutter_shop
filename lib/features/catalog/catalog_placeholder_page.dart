/// Placeholder catalog page for guest landing.
///
/// This temporary screen proves the app shell renders without a login wall.
/// Story 2.1 will replace this with the real catalog implementation.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/empty_state.dart';
import '../../features/auth/auth_controller.dart';
import '../../routing/app_router.dart';

/// Guest landing screen showing a welcome message and navigation to login.
class CatalogPlaceholderPage extends StatelessWidget {
  const CatalogPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Use context.select to avoid rebuilds on auth state changes unrelated to these values
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);
    final isAdmin = context.select<AuthController, bool>((c) => c.currentAppUser?.isAdmin == true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Computer Shop'),
        actions: [
          // Admin entry point — only visible for admin users
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Admin',
              onPressed: () => context.push(AppRoutes.admin),
            ),
          if (isSignedIn)
            IconButton(
              icon: const Icon(Icons.logout_outlined),
              tooltip: 'Logout',
              onPressed: () => context.read<AuthController>().signOut(),
            )
          else
            IconButton(
              icon: const Icon(Icons.login_outlined),
              tooltip: 'Login',
              onPressed: () => context.push('${AppRoutes.login}?returnTo=${Uri.encodeComponent(AppRoutes.catalog)}'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: EmptyState(
          title: isSignedIn ? 'Welcome back!' : 'Welcome to Computer Shop',
          message: isSignedIn
              ? 'You are signed in. Browse our catalog of computers and accessories.'
              : 'Browse our catalog of computers and accessories. '
                  'Login to access your account and place orders.',
          icon: Icons.computer_outlined,
          actionLabel: isSignedIn ? 'Browse Catalog' : 'Go to Login',
          onAction: isSignedIn
              ? null // Catalog browsing will be implemented in story 2.1
              : () => context.push('${AppRoutes.login}?returnTo=${Uri.encodeComponent(AppRoutes.catalog)}'),
        ),
      ),
    );
  }
}