/// Admin products list page for the Computer Shop app.
///
/// Placeholder for US-5.2. Full implementation with product list, edit, and delete
/// will come in US-5.3. Currently shows a minimal scaffold with title and back button.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/widgets/app_button.dart';
import '../../core/theme/app_tokens.dart';
import '../../routing/app_router.dart' show AppRoutes;

/// Admin products list page (placeholder for US-5.2).
class AdminProductsPage extends StatelessWidget {
  /// Creates an [AdminProductsPage].
  const AdminProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go(AppRoutes.admin),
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
                  // Add Product button
                  AppButton(
                    label: 'Add Product',
                    icon: const Icon(Icons.add_outlined),
                    style: AppButtonStyle.primary,
                    isFullWidth: true,
                    onPressed: () => context.go('/admin/products/new'),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),

                  // Placeholder notice
                  Text(
                    'Product list, edit, and delete will be implemented in US-5.3.',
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