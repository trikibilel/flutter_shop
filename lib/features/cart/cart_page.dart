/// Cart page for the Computer Shop app.
///
/// Displays the local cart contents with quantity controls, line totals,
/// order total, and checkout navigation. Public route at /cart.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart' show PriceTag, CompactPriceTag;
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';
import 'package:flutter_shop/features/cart/cart_item.dart';
import 'package:flutter_shop/routing/app_router.dart';

/// Cart page showing cart lines with quantity controls and order total.
class CartPage extends StatelessWidget {
  /// Creates a [CartPage].
  const CartPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Cart'),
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
      actions: [
        // Cart badge - remains visible on cart screen (navigates to cart)
        Consumer<CartController>(
          builder: (context, cart, _) {
            if (cart.totalQty == 0) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined),
                    tooltip: 'Cart (${cart.totalQty} items)',
                    onPressed: () => context.go(AppRoutes.cart),
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.error,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        cart.totalQty > 99 ? '99+' : cart.totalQty.toString(),
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onError,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    return Consumer<CartController>(
      builder: (context, cart, _) {
        // Empty cart state
        if (cart.isEmpty) {
          return EmptyState(
            title: 'Your cart is empty',
            message: 'Add products from the catalog to get started',
            icon: Icons.shopping_cart_outlined,
            actionLabel: 'Browse products',
            onAction: () {
              final router = GoRouter.of(context);
              if (router.canPop()) {
                router.pop();
              } else {
                context.go(AppRoutes.catalog);
              }
            },
          );
        }

        // Cart with items
        return ListView.separated(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          itemCount: cart.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
          itemBuilder: (context, index) {
            final item = cart.items[index];
            return _CartLine(item: item);
          },
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Consumer<CartController>(
      builder: (context, cart, _) {
        if (cart.isEmpty) {
          return const SizedBox.shrink();
        }

        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Order total row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order total',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    PriceTag(price: cart.totalPrice),
                  ],
                ),
                const SizedBox(height: AppTokens.spaceMd),
                // Checkout button
                AppButton(
                  label: 'Proceed to checkout',
                  onPressed: cart.isEmpty
                      ? null
                      : () => context.push('${AppRoutes.login}?returnTo=${Uri.encodeComponent(AppRoutes.checkout)}'),
                  style: AppButtonStyle.primary,
                  isFullWidth: true,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Individual cart line with quantity controls and remove action.
class _CartLine extends StatelessWidget {
  const _CartLine({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusControl),
              child: SizedBox(
                width: 48,
                height: 48,
                child: _buildThumbnail(colors, theme),
              ),
            ),
            const SizedBox(width: AppTokens.spaceMd),
            // Product info and controls
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Name and brand
                  Text(
                    item.name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  Text(
                    item.brand,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  // Unit price and quantity controls
                  Row(
                    children: [
                      // Unit price
                      Text(
                        'Unit: ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      CompactPriceTag(price: item.price),
                      const SizedBox(width: AppTokens.spaceMd),
                      // Quantity controls
                      _QuantityControls(
                        quantity: item.quantity,
                        stock: item.stock,
                        onIncrement: () => context.read<CartController>().increment(item.productId),
                        onDecrement: () => context.read<CartController>().decrement(item.productId),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.spaceSm),
                  // Line total and remove button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Line total
                      Text(
                        'Line total: ',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      CompactPriceTag(price: item.lineTotal),
                      // Remove button
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: colors.error,
                          size: 20,
                        ),
                        onPressed: () => context.read<CartController>().remove(item.productId),
                        tooltip: 'Remove from cart',
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        padding: EdgeInsets.zero,
                      ),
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

  Widget _buildThumbnail(ColorScheme colors, ThemeData theme) {
    if (item.imageUrl == null || item.imageUrl!.isEmpty) {
      return Container(
        color: colors.primaryContainer,
        alignment: Alignment.center,
        child: Text(
          item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
          style: theme.textTheme.titleLarge?.copyWith(
            color: colors.onPrimaryContainer,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Image.network(
      item.imageUrl!,
      fit: BoxFit.cover,
      width: 48,
      height: 48,
      errorBuilder: (context, error, stackTrace) {
        return Container(
          color: colors.primaryContainer,
          alignment: Alignment.center,
          child: Text(
            item.name.isNotEmpty ? item.name[0].toUpperCase() : '?',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
        );
      },
    );
  }
}

/// Quantity control buttons (− qty +).
class _QuantityControls extends StatelessWidget {
  const _QuantityControls({
    required this.quantity,
    required this.stock,
    required this.onIncrement,
    required this.onDecrement,
  });

  final int quantity;
  final int stock;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool atStockCap = quantity >= stock;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Decrement button
        Material(
          color: colors.surfaceContainerHighest,
          shape: const CircleBorder(),
          child: IconButton(
            icon: Icon(
              Icons.remove,
              color: colors.onSurfaceVariant,
              size: 18,
            ),
            onPressed: onDecrement,
            tooltip: 'Decrease quantity',
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        // Quantity display
        SizedBox(
          width: 36,
          child: Text(
            quantity.toString(),
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        const SizedBox(width: AppTokens.spaceSm),
        // Increment button
        Material(
          color: atStockCap ? colors.surfaceContainerHighest : colors.primaryContainer,
          shape: const CircleBorder(),
          child: IconButton(
            icon: Icon(
              Icons.add,
              color: atStockCap ? colors.onSurfaceVariant : colors.onPrimaryContainer,
              size: 18,
            ),
            onPressed: atStockCap ? null : onIncrement,
            tooltip: atStockCap ? 'Maximum stock reached' : 'Increase quantity',
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            padding: EdgeInsets.zero,
          ),
        ),
      ],
    );
  }
}