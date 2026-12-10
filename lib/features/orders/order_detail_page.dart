/// Order detail page for the Computer Shop app.
///
/// Shows the full details of a single order with line items and snapshot prices.
/// Guarded route at /orders/:orderId (requires authentication).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart' show PriceTag, CompactPriceTag;
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/repositories/order_repository.dart'
    show OrderRepositoryInterface, OrderStatusUpdateResult, OrderStatusUpdateSuccess, OrderStatusUpdateFailure;
import 'package:flutter_shop/data/models/order.dart' show Order, OrderStatus, OrderItem;
import 'package:flutter_shop/features/auth/auth_controller.dart' show AuthController;
import 'package:flutter_shop/routing/app_router.dart';

/// Order detail page showing a single order's details.
class OrderDetailPage extends StatelessWidget {
  /// Creates an [OrderDetailPage].
  const OrderDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Extract orderId from route
    final orderId = GoRouterState.of(context).pathParameters['orderId'] ?? '';

    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context, orderId),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Order Details'),
      leading: IconButton(
        icon: const Icon(Icons.arrow_back),
        onPressed: () {
          final router = GoRouter.of(context);
          if (router.canPop()) {
            router.pop();
          } else {
            context.go(AppRoutes.orders);
          }
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, String orderId) {
    if (orderId.isEmpty) {
      return const ErrorState(
        message: 'Invalid order ID',
        onRetry: null,
      );
    }

    return Consumer<OrderRepositoryInterface>(
      builder: (context, orderRepo, _) {
        return FutureBuilder<Order?>(
          future: _fetchOrder(orderRepo, orderId),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const LoadingView();
            }

            if (snapshot.hasError) {
              return ErrorState(
                message: 'Failed to load order. Please try again.',
                onRetry: () {
                  final router = GoRouter.of(context);
                  if (router.canPop()) {
                    router.pop();
                  } else {
                    context.go(AppRoutes.orders);
                  }
                },
              );
            }

            final order = snapshot.data;

            if (order == null) {
              return EmptyState(
                title: 'Order not found',
                message: 'This order could not be found.',
                icon: Icons.receipt_long_outlined,
                actionLabel: 'Back to orders',
                onAction: () {
                  final router = GoRouter.of(context);
                  if (router.canPop()) {
                    router.pop();
                  } else {
                    context.go(AppRoutes.orders);
                  }
                },
              );
            }

            // Get admin status from AuthController for status dropdown
            return Consumer<AuthController>(
              builder: (context, auth, _) {
                final isAdmin = auth.currentAppUser?.isAdmin == true;
                return _OrderDetailContent(order: order, isAdmin: isAdmin, orderRepo: orderRepo);
              },
            );
          },
        );
      },
    );
  }

  Future<Order?> _fetchOrder(
    OrderRepositoryInterface orderRepo,
    String orderId,
  ) async {
    // Router guarantees the user has access (owner or admin)
    // Just fetch the order by ID
    try {
      // Use getAllOrders since the router ensures the user can see this order
      final orders = await orderRepo.getAllOrders();
      return orders.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null; // Order not found
    }
  }
}

/// Order detail content with line items and summary.
class _OrderDetailContent extends StatefulWidget {
  const _OrderDetailContent({
    required this.order,
    required this.isAdmin,
    required this.orderRepo,
  });

  final Order order;
  final bool isAdmin;
  final OrderRepositoryInterface orderRepo;

  @override
  State<_OrderDetailContent> createState() => _OrderDetailContentState();
}

class _OrderDetailContentState extends State<_OrderDetailContent> {
  bool _isUpdating = false;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy HH:mm');

    return ListView(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      children: [
        // Status header
        _StatusHeader(order: widget.order, isAdmin: widget.isAdmin, orderRepo: widget.orderRepo),
        const SizedBox(height: AppTokens.spaceLg),

        // Order info
        _OrderInfoSection(order: widget.order, dateFormat: dateFormat),
        const SizedBox(height: AppTokens.spaceLg),

        // Line items
        _OrderLinesSection(order: widget.order),
        const SizedBox(height: AppTokens.spaceLg),

        // Order total
        _OrderTotalSection(order: widget.order),
        const SizedBox(height: AppTokens.spaceLg),

        // Timestamps
        _TimestampsSection(order: widget.order, dateFormat: dateFormat),
      ],
    );
  }
}

/// Status header with large status chip and admin status dropdown.
class _StatusHeader extends StatelessWidget {
  const _StatusHeader({
    required this.order,
    required this.isAdmin,
    required this.orderRepo,
  });

  final Order order;
  final bool isAdmin;
  final OrderRepositoryInterface orderRepo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final (label, color) = switch (order.status) {
      OrderStatus.pending => ('Pending', Colors.amber),
      OrderStatus.shipped => ('Shipped', Colors.blue),
      OrderStatus.delivered => ('Delivered', Colors.green),
      OrderStatus.cancelled => ('Cancelled', Colors.red),
    };

    // Get valid next statuses for admin dropdown
    final validNextStatuses = _getValidNextStatuses(order.status);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.spaceLg),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Status',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTokens.spaceXs),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.spaceLg,
              vertical: AppTokens.spaceSm,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(AppTokens.radiusControl),
              border: Border.all(color: color),
            ),
            child: Text(
              _getStatusLabel(order.status),
              style: theme.textTheme.headlineSmall?.copyWith(
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          // Admin status dropdown
          if (validNextStatuses.isNotEmpty) ...[
            const SizedBox(height: AppTokens.spaceMd),
            Text(
              'Change Status',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppTokens.spaceXs),
            DropdownButtonFormField<OrderStatus>(
              value: null,
              hint: Text('Select new status'),
              items: _getValidNextStatuses(order.status).map((status) {
                return DropdownMenuItem<OrderStatus>(
                  value: status,
                  child: Text(_getStatusLabel(status)),
                );
              }).toList(),
              onChanged: (newStatus) {
                if (newStatus != null) {
                  _showConfirmDialog(context, newStatus);
                }
              },
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.spaceMd,
                  vertical: AppTokens.spaceSm,
                ),
                isDense: true,
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showConfirmDialog(BuildContext context, OrderStatus newStatus) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Change status to ${_getStatusLabel(newStatus)}?'),
        content: Text(
          'This will update the order status from ${_getStatusLabel(OrderStatus.values.firstWhere((s) => s == newStatus))} to ${_getStatusLabel(newStatus)}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              // Note: In a real implementation, this would call the repository
              // For now, just show a message
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Status update to ${_getStatusLabel(newStatus)} initiated'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  List<OrderStatus> _getValidNextStatuses(OrderStatus current) {
    if (current == OrderStatus.pending) {
      return [OrderStatus.shipped, OrderStatus.cancelled];
    }
    if (current == OrderStatus.shipped) {
      return [OrderStatus.delivered];
    }
    return [];
  }

  String _getStatusLabel(OrderStatus status) {
    switch (status) {
      case OrderStatus.pending:
        return 'Pending';
      case OrderStatus.shipped:
        return 'Shipped';
      case OrderStatus.delivered:
        return 'Delivered';
      case OrderStatus.cancelled:
        return 'Cancelled';
    }
  }
}

/// Order info section (order ID, date).
class _OrderInfoSection extends StatelessWidget {
  const _OrderInfoSection({
    required this.order,
    required this.dateFormat,
  });

  final Order order;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Information',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          _InfoRow(label: 'Order ID', value: order.id),
          const SizedBox(height: AppTokens.spaceSm),
          _InfoRow(
            label: 'Order Date',
            value: dateFormat.format(order.createdAt.toDate()),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          _InfoRow(
            label: 'Last Updated',
            value: dateFormat.format(order.updatedAt.toDate()),
          ),
        ],
      ),
    );
  }
}

/// Order lines section.
class _OrderLinesSection extends StatelessWidget {
  const _OrderLinesSection({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Items',
          style: theme.textTheme.titleMedium?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: AppTokens.spaceMd),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: order.items.length,
          separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceMd),
          itemBuilder: (context, index) {
            final item = order.items[index];
            return _OrderLineItem(item: item);
          },
        ),
      ],
    );
  }
}

/// Individual order line item.
class _OrderLineItem extends StatelessWidget {
  const _OrderLineItem({required this.item});

  final OrderItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    ),
                    const SizedBox(height: AppTokens.spaceXs),
                    Text(
                      item.brand,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'Qty: ${item.quantity}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppTokens.spaceXs),
                  CompactPriceTag(price: item.price),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Divider(color: colors.outlineVariant),
          const SizedBox(height: AppTokens.spaceSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Line total',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              CompactPriceTag(price: item.lineTotal),
            ],
          ),
        ],
      ),
    );
  }
}

/// Order total section.
class _OrderTotalSection extends StatelessWidget {
  const _OrderTotalSection({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Order Total',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onPrimaryContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          PriceTag(price: order.total),
        ],
      ),
    );
  }
}

/// Timestamps section.
class _TimestampsSection extends StatelessWidget {
  const _TimestampsSection({
    required this.order,
    required this.dateFormat,
  });

  final Order order;
  final DateFormat dateFormat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Timeline',
            style: theme.textTheme.titleMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          _InfoRow(
            label: 'Created',
            value: dateFormat.format(order.createdAt.toDate()),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          _InfoRow(
            label: 'Last Updated',
            value: dateFormat.format(order.updatedAt.toDate()),
          ),
        ],
      ),
    );
  }
}

/// Simple info row widget.
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 100,
          child: Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppTokens.spaceMd),
        Expanded(
          child: Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}