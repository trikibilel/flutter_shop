/// Orders history page for the Computer Shop app.
///
/// Lists the signed-in user's orders with loading, empty, and error states.
/// Guarded route at /orders (requires authentication).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart' show PriceTag;
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepositoryInterface;
import 'package:flutter_shop/data/models/order.dart' show Order, OrderStatus;
import 'package:flutter_shop/features/auth/auth_controller.dart' show AuthController;
import 'package:flutter_shop/routing/app_router.dart';

/// Orders page showing user's order history.
class OrdersPage extends StatelessWidget {
  /// Creates an [OrdersPage].
  const OrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Order History'),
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
    );
  }

  Widget _buildBody(BuildContext context) {
    // Check for unauthorized query parameter and show snackbar
    final uri = GoRouterState.of(context).uri;
    final unauthorized = uri.queryParameters['unauthorized'];
    if (unauthorized == 'order_detail') {
      // Use a post-frame callback to show snackbar after build
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('You can only view your own orders'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      });
    }

    return Consumer2<AuthController, OrderRepositoryInterface>(
      builder: (context, auth, orderRepo, _) {
        if (!auth.isSignedIn) {
          return const LoadingView();
        }

        final userId = auth.user?.uid ?? '';
        if (userId.isEmpty) {
          return const LoadingView();
        }

        return FutureBuilder<List<Order>>(
          future: orderRepo.getUserOrders(userId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }

            if (snapshot.hasError) {
              return ErrorState(
                message: 'Failed to load orders. Please try again.',
                onRetry: () {
                  context.go(AppRoutes.orders);
                },
              );
            }

            final orders = snapshot.data ?? [];

            if (orders.isEmpty) {
              return EmptyState(
                title: 'No orders yet',
                message: 'Your order history will appear here.',
                icon: Icons.receipt_long_outlined,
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

            return ListView.separated(
              padding: const EdgeInsets.all(AppTokens.spaceMd),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
              itemBuilder: (context, index) {
                final order = orders[index];
                return _OrderCard(order: order);
              },
            );
          },
        );
      },
    );
  }
}

/// Individual order card in the history list.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');

    return Card(
      elevation: AppTokens.elevationLow,
      surfaceTintColor: Colors.transparent,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      child: InkWell(
        onTap: () => context.push('${AppRoutes.orders}/${order.id}'),
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Date and status row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    dateFormat.format(order.createdAt.toDate()),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  _StatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              // Total and item count
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order total',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      PriceTag(price: order.total),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'Items',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      Text(
                        '${order.itemCount}',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceXs),
              // Tap hint
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text(
                    'View details',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: colors.primary,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Status chip widget for order status.
class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, color) = switch (status) {
      OrderStatus.pending => ('Pending', Colors.amber),
      OrderStatus.shipped => ('Shipped', Colors.blue),
      OrderStatus.delivered => ('Delivered', Colors.green),
      OrderStatus.cancelled => ('Cancelled', Colors.red),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm,
        vertical: AppTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}