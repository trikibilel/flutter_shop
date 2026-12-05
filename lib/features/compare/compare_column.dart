/// Compare column widget for a single product in comparison.
///
/// Shows product header (image, name, brand, price) with replace/clear actions.
/// Spec rows are rendered by the parent ComparePage for proper alignment.
library;

import 'package:flutter/material.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/models/product.dart';

/// A column widget showing one product's header in the comparison.
///
/// Displays header with image, name, brand, price, and replace/clear actions.
/// Does NOT show spec rows — those are rendered by the parent for alignment.
class CompareColumn extends StatelessWidget {
  /// Creates a [CompareColumn].
  ///
  /// [index] is the column index (0 or 1).
  /// [product] is the product to display (null if not selected or not found).
  /// [isLoading] indicates if the product is being loaded.
  /// [error] is an optional error message if loading failed.
  /// [onReplace] is called when the replace button is tapped.
  /// [onClear] is called when the clear button is tapped.
  /// [onAdd] is called when the empty column is tapped to add a product.
  const CompareColumn({
    super.key,
    required this.index,
    required this.onReplace,
    required this.onClear,
    this.onAdd,
    this.product,
    this.isLoading = false,
    this.error,
  });

  /// Column index (0 for left, 1 for right).
  final int index;

  /// Product to display (null if not selected or not found).
  final Product? product;

  /// Whether the product is being loaded.
  final bool isLoading;

  /// Error message if loading failed.
  final String? error;

  /// Called when user wants to replace this product.
  final VoidCallback onReplace;

  /// Called when user wants to clear this product.
  final VoidCallback onClear;

  /// Called when user taps the empty column to add a product.
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    if (product == null && !isLoading && error == null) {
      return _buildEmptyState(context);
    }

    if (isLoading) {
      return _buildLoadingState(context);
    }

    if (error != null) {
      return _buildErrorState(context, error!);
    }

    // Product is available
    return _buildProductState(context, product!);
  }

  Widget _buildEmptyState(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      children: [
        // Header placeholder - tappable to add product
        InkWell(
          onTap: onAdd,
          borderRadius: BorderRadius.circular(AppTokens.radiusCard),
          child: Container(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLow,
              borderRadius: BorderRadius.circular(AppTokens.radiusCard),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              children: [
                // Image placeholder
                AspectRatio(
                  aspectRatio: 16 / 10,
                  child: Container(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                    ),
                    child: Icon(
                      Icons.computer_outlined,
                      size: 48,
                      color: colors.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                  ),
                ),
                const SizedBox(height: AppTokens.spaceMd),
                // Name placeholder
                Text(
                  'Add product to compare',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTokens.spaceXs),
                Text(
                  'Tap to select a product',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Column(
      children: [
        // Header loading
        Container(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
            border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          ),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 16 / 10,
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              const LoadingView(size: 24, strokeWidth: 2),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context, String errorMessage) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline,
                size: 48,
                color: colors.error,
              ),
              const SizedBox(height: AppTokens.spaceSm),
              Text(
                'Failed to load product',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: AppTokens.spaceXs),
              Text(
                errorMessage,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.spaceMd),
              ElevatedButton.icon(
                onPressed: onReplace,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProductState(BuildContext context, Product product) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header card
        Container(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          decoration: BoxDecoration(
            color: colors.surfaceContainerLow,
            borderRadius: BorderRadius.circular(AppTokens.radiusCard),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Column(
            children: [
              // Image with fallback
              AspectRatio(
                aspectRatio: 16 / 10,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                  child: _buildImage(colors, theme, product),
                ),
              ),
              const SizedBox(height: AppTokens.spaceMd),
              // Name, brand, price row with actions
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product info
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.name,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: colors.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: AppTokens.spaceXs),
                        Text(
                          product.brand,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppTokens.spaceSm),
                        PriceTag(price: product.price),
                      ],
                    ),
                  ),
                  // Action buttons
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.swap_horiz_outlined, size: 20),
                        tooltip: 'Replace',
                        onPressed: onReplace,
                        color: colors.primary,
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_outlined, size: 20),
                        tooltip: 'Clear',
                        onPressed: onClear,
                        color: colors.onSurfaceVariant,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImage(ColorScheme colors, ThemeData theme, Product product) {
    if (!product.hasImage) {
      return _buildFallback(colors, theme, product);
    }

    return Image.network(
      product.imageUrl!,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return _buildLoadingPlaceholder(colors);
      },
      errorBuilder: (context, error, stackTrace) {
        return _buildFallback(colors, theme, product);
      },
    );
  }

  Widget _buildFallback(ColorScheme colors, ThemeData theme, Product product) {
    return Container(
      color: colors.primaryContainer,
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: Text(
        product.initial,
        style: theme.textTheme.displayMedium?.copyWith(
          color: colors.onPrimaryContainer,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildLoadingPlaceholder(ColorScheme colors) {
    return Container(
      color: colors.surfaceContainerHighest,
      width: double.infinity,
      height: double.infinity,
    );
  }
}