/// Admin products list page for the Computer Shop app.
///
/// Displays all products with edit and delete actions. Uses StreamBuilder
/// on ProductRepository.productsStream for real-time updates.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/widgets/app_button.dart';
import '../../core/theme/app_tokens.dart';
import '../../data/repositories/product_repository.dart' show ProductRepositoryInterface;
import '../../data/models/product.dart' show Product;
import '../../routing/app_router.dart' show AppRoutes;

/// Admin products list page with full CRUD actions.
class AdminProductsPage extends StatelessWidget {
  /// Creates an [AdminProductsPage].
  const AdminProductsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Products'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              context.pop();
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => context.read<ProductRepositoryInterface>().refreshProducts(),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Consumer<ProductRepositoryInterface>(
          builder: (context, repository, _) {
            // Loading state - show while loading and no cached data
            if (repository.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            return StreamBuilder<List<Product>>(
              stream: repository.productsStream,
              builder: (context, snapshot) {
                // Loading state (initial)
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                // Error state
                if (snapshot.hasError) {
                  return _ErrorState(
                    message: snapshot.error.toString().replaceFirst('Exception: ', ''),
                    onRetry: () => repository.refreshProducts(),
                  );
                }

                final products = snapshot.data ?? [];

                // Empty state
                if (products.isEmpty) {
                  return _EmptyState(
                    onAddProduct: () => context.push('/admin/products/new'),
                  );
                }

                // Product list
                return ListView.separated(
                  padding: const EdgeInsets.all(AppTokens.spaceMd),
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceSm),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ProductCard(
                      product: product,
                      onEdit: () => context.push('/admin/products/${product.id}/edit'),
                      onDelete: () => _showDeleteConfirmation(context, product),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/admin/products/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Product product) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Product'),
        content: Text('Delete "${product.name}"? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              _deleteProduct(context, product);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteProduct(BuildContext context, Product product) async {
    final repository = context.read<ProductRepositoryInterface>();
    final scaffoldMessenger = ScaffoldMessenger.of(context);

    try {
      await repository.deleteProduct(product.id);
      if (!context.mounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Product deleted'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('Failed to delete product: ${e.toString().replaceFirst('Exception: ', '')}'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }
}

/// Product card widget for the admin products list.
class _ProductCard extends StatelessWidget {
  const _ProductCard({
    required this.product,
    required this.onEdit,
    required this.onDelete,
  });

  final Product product;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Row(
          children: [
            // Product image or placeholder
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppTokens.radiusControl),
              ),
              clipBehavior: Clip.antiAlias,
              child: product.hasImage
                  ? Image.network(
                      product.imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, _) => _imagePlaceholder(context),
                    )
                  : _imagePlaceholder(context),
            ),
            const SizedBox(width: AppTokens.spaceMd),

            // Product info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    product.brand,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      // Price
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                        ),
                        child: Text(
                          '${product.price.toStringAsFixed(2)} TND',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.onPrimaryContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppTokens.spaceSm),
                      // Stock
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: product.stock > 0
                              ? colors.tertiaryContainer
                              : colors.errorContainer,
                          borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                        ),
                        child: Text(
                          product.stock > 0 ? 'Stock: ${product.stock}' : 'Out of Stock',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: product.stock > 0
                                ? colors.onTertiaryContainer
                                : colors.onErrorContainer,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Action buttons
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  tooltip: 'Edit',
                  onPressed: onEdit,
                  color: colors.primary,
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline),
                  tooltip: 'Delete',
                  onPressed: onDelete,
                  color: colors.error,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _imagePlaceholder(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Text(
        product.initial,
        style: theme.textTheme.headlineMedium?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

/// Empty state widget for when there are no products.
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAddProduct});

  final VoidCallback onAddProduct;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.inventory_2_outlined,
              size: 80,
              color: colors.onSurfaceVariant.withValues(alpha: 0.5),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              'No products yet',
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              'Add your first product to get started.',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.spaceLg),
            AppButton(
              label: 'Add Product',
              icon: const Icon(Icons.add_outlined),
              style: AppButtonStyle.primary,
              onPressed: onAddProduct,
            ),
          ],
        ),
      ),
    );
  }
}

/// Error state widget for when loading products fails.
class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceLg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: colors.error,
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              'Failed to load products',
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.error,
              ),
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.spaceLg),
            AppButton(
              label: 'Retry',
              icon: const Icon(Icons.refresh),
              style: AppButtonStyle.primary,
              onPressed: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}