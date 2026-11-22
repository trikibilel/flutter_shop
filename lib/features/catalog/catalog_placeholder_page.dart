/// Placeholder catalog page for guest landing.
///
/// This temporary screen proves the app shell renders without a login wall.
/// Story 2.1 will replace this with the real catalog implementation.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/empty_state.dart';
import '../../routing/app_router.dart';

/// Guest landing screen showing a welcome message and navigation to login.
class CatalogPlaceholderPage extends StatelessWidget {
  const CatalogPlaceholderPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Computer Shop'),
        actions: [
          IconButton(
            icon: const Icon(Icons.login_outlined),
            tooltip: 'Login',
            onPressed: () => context.push(AppRoutes.login),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: EmptyState(
          title: 'Welcome to Computer Shop',
          message:
              'Browse our catalog of computers and accessories. '
              'Login to access your account and place orders.',
          icon: Icons.computer_outlined,
          actionLabel: 'Go to Login',
          onAction: () => context.push(AppRoutes.login),
        ),
      ),
    );
  }
}