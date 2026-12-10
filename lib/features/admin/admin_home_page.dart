/// Admin home page for the Computer Shop app.
///
/// The entry point for admin functionality. Shows three primary actions:
/// Products (CRUD), Orders (queue/status), and Seed Demo Data.
/// Only accessible to users with admin role (enforced by router redirect).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/app_button.dart';
import '../../core/theme/app_tokens.dart';
import '../../routing/app_router.dart';

/// Admin home page with three action buttons.
class AdminHomePage extends StatelessWidget {
  /// Creates an [AdminHomePage].
  const AdminHomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              context.go(AppRoutes.catalog);
            }
          },
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Padding(
              padding: const EdgeInsets.all(AppTokens.spaceLg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Products action
                  AppButton(
                    label: 'Products',
                    icon: const Icon(Icons.inventory_2_outlined),
                    style: AppButtonStyle.primary,
                    isFullWidth: true,
                    onPressed: () => context.push('/admin/products'),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),

                  // Orders action
                  AppButton(
                    label: 'Orders',
                    icon: const Icon(Icons.receipt_long_outlined),
                    style: AppButtonStyle.primary,
                    isFullWidth: true,
                    onPressed: () => context.push('/admin/orders'),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),

                  // Seed Demo Data action
                  AppButton(
                    label: 'Seed Demo Data',
                    icon: const Icon(Icons.auto_awesome_outlined),
                    style: AppButtonStyle.secondary,
                    isFullWidth: true,
                    onPressed: () => context.push('/admin/seed'),
                  ),

                  const SizedBox(height: AppTokens.spaceXl),

                  // Placeholder notice
                  Text(
                    'Product CRUD, Order Queue, and Seed Demo Data '
                    'are implemented in separate stories (US-5.2 through US-5.6).',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}