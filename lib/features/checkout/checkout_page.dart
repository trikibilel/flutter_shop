/// Checkout page for the Computer Shop app.
///
/// Shows order summary from cart and handles placing the order.
/// Guarded route at /checkout (requires authentication).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_shop/core/services/notification_service.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart' show PriceTag, CompactPriceTag;
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepositoryInterface, OrderResult, OrderSuccess, OrderFailure;
import 'package:flutter_shop/features/auth/auth_controller.dart' show AuthController;
import 'package:flutter_shop/features/cart/cart_controller.dart' show CartController;
import 'package:flutter_shop/features/cart/cart_item.dart' show CartItem;
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/data/models/order.dart' show OrderItem;

/// Checkout page showing order summary and place order action.
class CheckoutPage extends StatefulWidget {
  /// Creates a [CheckoutPage].
  const CheckoutPage({super.key});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  String? _orderId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Checkout'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            context.go(AppRoutes.cart);
          }
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    // If order was placed successfully, show confirmation regardless of cart state
    if (_orderId != null) {
      return _buildConfirmation(context);
    }

    return Consumer2<CartController, AuthController>(
      builder: (context, cart, auth, _) {
        // Empty cart - show empty state
        if (cart.isEmpty) {
          return EmptyState(
            title: 'Your cart is empty',
            message: 'Add products from the catalog to proceed to checkout.',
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

        return _CheckoutContent(
          cart: cart,
          userEmail: auth.currentAppUser?.email ?? auth.user?.email ?? '',
          onOrderPlaced: (orderId) {
            setState(() {
              _orderId = orderId;
            });
          },
        );
      },
    );
  }

  Widget _buildConfirmation(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.spaceMd),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.check_circle_outline,
              size: 80,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: AppTokens.spaceLg),
            Text(
              'Order placed!',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              'Your order has been confirmed.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.spaceSm),
            Text(
              'Order ID: $_orderId',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontFamily: 'monospace',
              ),
            ),
            const SizedBox(height: AppTokens.spaceXl),
            AppButton(
              label: 'Continue shopping',
              onPressed: () {
                context.go(AppRoutes.catalog);
              },
              style: AppButtonStyle.primary,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

/// Internal widget for checkout content with its own state.
class _CheckoutContent extends StatefulWidget {
  const _CheckoutContent({
    required this.cart,
    required this.userEmail,
    required this.onOrderPlaced,
  });

  final CartController cart;
  final String userEmail;
  final void Function(String orderId) onOrderPlaced;

  @override
  State<_CheckoutContent> createState() => _CheckoutContentState();
}

class _CheckoutContentState extends State<_CheckoutContent> {
  bool _isLoading = false;
  String? _error;

  @override
  Widget build(BuildContext context) {
    // Normal state - show order summary and place order button
    return Column(
      children: [
        // Order summary list
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            itemCount: widget.cart.items.length + 1, // +1 for total row
            separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
            itemBuilder: (context, index) {
              if (index < widget.cart.items.length) {
                return _OrderLine(item: widget.cart.items[index]);
              }
              // Total row
              return _OrderTotalRow(total: widget.cart.totalPrice);
            },
          ),
        ),
        // Bottom bar with error and place order button
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Error message
                if (_error != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppTokens.spaceMd),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.error_outline,
                          color: Theme.of(context).colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: AppTokens.spaceSm),
                        Expanded(
                          child: Text(
                            _error!,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onErrorContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceMd),
                ],
                // Place order button
                AppButton(
                  label: _isLoading ? 'Placing order...' : 'Place order',
                  onPressed: _isLoading ? null : _placeOrder,
                  style: AppButtonStyle.primary,
                  isFullWidth: true,
                  isLoading: _isLoading,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _placeOrder() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final authController = context.read<AuthController>();
      final orderRepository = context.read<OrderRepositoryInterface>();
      final cartController = context.read<CartController>();

      // Get current user
      final user = authController.user;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Convert cart items to order items
      final orderItems = widget.cart.items.map((cartItem) {
        return OrderItem(
          productId: cartItem.productId,
          name: cartItem.name,
          brand: cartItem.brand,
          price: cartItem.price,
          quantity: cartItem.quantity,
        );
      }).toList();

      // Place order
      final result = await orderRepository.placeOrder(
        userId: user.uid,
        userEmail: widget.userEmail,
        items: orderItems,
        total: widget.cart.totalPrice,
      );

      if (!mounted) return;

      switch (result) {
        case OrderSuccess(:final orderId):
          // Clear cart - order was placed successfully
          cartController.clear();

          // Fire notification (fire-and-forget - don't let notification failure
          // cause the order to appear as failed)
          try {
            final notificationService = context.read<NotificationService>();
            await notificationService.showOrderConfirmation(
              orderTotal: widget.cart.totalPrice,
              orderId: orderId,
            );
          } catch (_) {
            // Ignore notification errors - order was placed successfully
          }

          if (!mounted) return;
          setState(() {
            _isLoading = false;
          });
          // Notify parent to show confirmation
          widget.onOrderPlaced(orderId);
        case OrderFailure(:final message):
          if (!mounted) return;
          setState(() {
            _isLoading = false;
            _error = message;
          });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to place order. Please try again.';
      });
    }
  }
}

/// Individual order line in checkout summary.
class _OrderLine extends StatelessWidget {
  const _OrderLine({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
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
          // Product info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Row(
                  children: [
                    // Quantity
                    Text(
                      'Qty: ${item.quantity}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: AppTokens.spaceMd),
                    // Unit price
                    Text(
                      'Unit: ',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    CompactPriceTag(price: item.price),
                  ],
                ),
              ],
            ),
          ),
          // Line total
          CompactPriceTag(price: item.lineTotal),
        ],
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

/// Order total row.
class _OrderTotalRow extends StatelessWidget {
  const _OrderTotalRow({required this.total});

  final num total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Order total',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          PriceTag(price: total),
        ],
      ),
    );
  }
}