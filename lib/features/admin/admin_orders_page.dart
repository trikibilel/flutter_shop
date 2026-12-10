/// Admin orders page for the Computer Shop app.
///
/// Lists all orders with filtering by status.
/// Guarded route at /admin/orders (requires admin authentication).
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
import 'package:flutter_shop/routing/app_router.dart';

/// Admin orders page showing all orders with status filter.
class AdminOrdersPage extends StatelessWidget {
  /// Creates an [AdminOrdersPage].
  const AdminOrdersPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Order Queue'),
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
    );
  }

  Widget _buildBody(BuildContext context) {
    return Consumer<OrderRepositoryInterface>(
      builder: (context, orderRepo, _) {
        return _AdminOrdersContent(orderRepo: orderRepo);
      },
    );
  }
}

/// Internal widget for admin orders content with its own state.
class _AdminOrdersContent extends StatefulWidget {
  const _AdminOrdersContent({required this.orderRepo});

  final OrderRepositoryInterface orderRepo;

  @override
  State<_AdminOrdersContent> createState() => _AdminOrdersContentState();
}

class _AdminOrdersContentState extends State<_AdminOrdersContent> {
  OrderStatus? _selectedStatus;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Status filter bar
        _buildFilterBar(context),
        // Orders list
        Expanded(
          child: _buildOrdersList(context),
        ),
      ],
    );
  }

  Widget _buildFilterBar(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        border: Border(
          bottom: BorderSide(color: colors.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Filter by status',
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),
          Wrap(
            spacing: AppTokens.spaceSm,
            runSpacing: AppTokens.spaceSm,
            children: [
              _StatusFilterChip(
                label: 'All',
                status: null,
                selected: _selectedStatus == null,
                onTap: () => setState(() => _selectedStatus = null),
              ),
              _StatusFilterChip(
                label: 'Pending',
                status: OrderStatus.pending,
                selected: _selectedStatus == OrderStatus.pending,
                onTap: () => setState(() => _selectedStatus = OrderStatus.pending),
              ),
              _StatusFilterChip(
                label: 'Shipped',
                status: OrderStatus.shipped,
                selected: _selectedStatus == OrderStatus.shipped,
                onTap: () => setState(() => _selectedStatus = OrderStatus.shipped),
              ),
              _StatusFilterChip(
                label: 'Delivered',
                status: OrderStatus.delivered,
                selected: _selectedStatus == OrderStatus.delivered,
                onTap: () => setState(() => _selectedStatus = OrderStatus.delivered),
              ),
              _StatusFilterChip(
                label: 'Cancelled',
                status: OrderStatus.cancelled,
                selected: _selectedStatus == OrderStatus.cancelled,
                onTap: () => setState(() => _selectedStatus = OrderStatus.cancelled),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersList(BuildContext context) {
    return FutureBuilder<List<Order>>(
      future: _selectedStatus == null
          ? widget.orderRepo.getAllOrders()
          : widget.orderRepo.getOrdersByStatus(_selectedStatus),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }

        if (snapshot.hasError) {
          return ErrorState(
            message: 'Failed to load orders. Please try again.',
            onRetry: () => setState(() {}),
          );
        }

        final orders = snapshot.data ?? [];

        if (orders.isEmpty) {
          return EmptyState(
            title: 'No orders yet',
            message: _selectedStatus != null
                ? 'No orders with status "${_selectedStatus!.name}"'
                : 'No orders have been placed yet.',
            icon: Icons.receipt_long_outlined,
            actionLabel: 'Refresh',
            onAction: () => setState(() {}),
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
  }
}

/// Status filter chip widget.
class _StatusFilterChip extends StatelessWidget {
  const _StatusFilterChip({
    required this.label,
    required this.status,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final OrderStatus? status;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color chipColor;
    if (status != null) {
      chipColor = switch (status!) {
        OrderStatus.pending => Colors.amber,
        OrderStatus.shipped => Colors.blue,
        OrderStatus.delivered => Colors.green,
        OrderStatus.cancelled => Colors.red,
      };
    } else {
      chipColor = colors.primary;
    }

    return FilterChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      selectedColor: chipColor.withValues(alpha: 0.2),
      checkmarkColor: chipColor,
      labelStyle: theme.textTheme.labelMedium?.copyWith(
        color: selected ? chipColor : colors.onSurfaceVariant,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
      ),
      side: BorderSide(
        color: selected ? chipColor : colors.outlineVariant,
      ),
      backgroundColor: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
    );
  }
}

/// Individual order card in the admin queue.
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
              // Row 1: Customer email + Date
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      order.userEmail,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    dateFormat.format(order.createdAt.toDate()),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.spaceSm),
              // Row 2: Total + Status
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  PriceTag(price: order.total),
                  _OrderStatusChip(status: order.status),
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

/// Status chip for order card.
class _OrderStatusChip extends StatelessWidget {
  const _OrderStatusChip({required this.status});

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