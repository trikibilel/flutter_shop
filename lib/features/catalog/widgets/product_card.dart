/// Product card widget for the catalog grid.
///
/// Displays product image (with fallback), name, brand, price, stock indicator,
/// and an add-to-cart button.
library;

import 'package:flutter/material.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart';
import 'package:flutter_shop/data/models/product.dart';
import 'package:flutter_shop/features/catalog/widgets/stock_indicator.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';

/// A product card for the catalog grid.
class ProductCard extends StatelessWidget {
  /// Creates a [ProductCard].
  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onLongPress,
    this.onAddToCart,
  });

  /// The product to display.
  final Product product;

  /// Optional tap callback.
  final VoidCallback? onTap;

  /// Optional long-press callback (e.g., for adding to compare).
  final VoidCallback? onLongPress;

  /// Optional callback when the add-to-cart button is pressed.
  final VoidCallback? onAddToCart;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isOutOfStock = product.stock <= 0;

    return Card(
      elevation: AppTokens.elevationLow,
      surfaceTintColor: Colors.transparent,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product image or fallback with add-to-cart button overlay
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                children: [
                  _buildImage(colors, theme),
                  if (onAddToCart != null)
                    Positioned(
                      top: AppTokens.spaceSm,
                      right: AppTokens.spaceSm,
                      child: _buildAddToCartButton(colors, theme, isOutOfStock),
                    ),
                ],
              ),
            ),
            // Product details
            Padding(
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product name
                  Text(
                    product.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  // Brand
                  Text(
                    product.brand,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                  // Price and stock row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Price
                      CompactPriceTag(price: product.price),
                      // Stock indicator
                      StockIndicator(stock: product.stock),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(ColorScheme colors, ThemeData theme) {
    if (!product.hasImage) {
      return _buildFallback(colors, theme);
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
        return _buildFallback(colors, theme);
      },
    );
  }

  Widget _buildFallback(ColorScheme colors, ThemeData theme) {
    return Container(
      color: colors.primaryContainer,
      width: double.infinity,
      height: double.infinity,
      alignment: Alignment.center,
      child: Text(
        product.initial,
        style: theme.textTheme.headlineMedium?.copyWith(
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

  Widget _buildAddToCartButton(ColorScheme colors, ThemeData theme, bool isOutOfStock) {
    return Material(
      color: colors.surfaceContainerHighest.withValues(alpha: 0.9),
      shape: const CircleBorder(),
      child: IconButton(
        icon: Icon(
          Icons.add_shopping_cart_outlined,
          color: isOutOfStock ? colors.onSurfaceVariant : colors.primary,
          size: 20,
        ),
        onPressed: isOutOfStock ? null : onAddToCart,
        tooltip: isOutOfStock ? 'Out of stock' : 'Add to cart',
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        padding: EdgeInsets.zero,
      ),
    );
  }
}