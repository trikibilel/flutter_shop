/// Compare page for the Computer Shop app.
///
/// Shows two products side-by-side with aligned spec rows and difference highlighting.
/// Public route at /compare with query params ?productId1=...&productId2=...
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/features/compare/compare_controller.dart';
import 'package:flutter_shop/features/compare/compare_column.dart';
import 'package:flutter_shop/features/compare/compare_spec_row.dart';
import 'package:flutter_shop/data/models/product.dart';
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';

/// Compare page showing two products side-by-side.
class ComparePage extends StatefulWidget {
  /// Creates a [ComparePage].
  ///
  /// [productId1] and [productId2] are optional initial product IDs from query params.
  const ComparePage({
    super.key,
    this.productId1,
    this.productId2,
  });

  /// First product ID from query parameter.
  final String? productId1;

  /// Second product ID from query parameter.
  final String? productId2;

  @override
  State<ComparePage> createState() => _ComparePageState();
}

class _ComparePageState extends State<ComparePage> {
  /// Tracks the last query params we synced to the controller to avoid redundant updates.
  String? _lastSyncedProductId1;
  String? _lastSyncedProductId2;

  @override
  void initState() {
    super.initState();
    // Sync controller with query params in a post-frame callback.
    // This runs after the first frame but before the StreamBuilder emits,
    // ensuring the controller has the correct product IDs when the UI builds.
    // Using post-frame callback (not initState synchronous) avoids "setState during build"
    // because the ValueListenableBuilder in _CompareContent will handle the update.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _syncControllerWithQueryParams();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // No-op: sync already scheduled in initState. didChangeDependencies can fire
    // multiple times (e.g., theme changes), so we don't want to re-sync there.
  }

  @override
  void didUpdateWidget(ComparePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Sync when query params change (e.g., user navigates to different compare URL)
    if (oldWidget.productId1 != widget.productId1 ||
        oldWidget.productId2 != widget.productId2) {
      _syncControllerWithQueryParams();
    }
  }

  /// Synchronizes the CompareController with the current query parameters.
  ///
  /// Only updates the controller if the query params differ from what was last synced.
  void _syncControllerWithQueryParams() {
    final controller = context.read<CompareController>();

    // Check if we already synced these exact query params
    if (_lastSyncedProductId1 == widget.productId1 &&
        _lastSyncedProductId2 == widget.productId2) {
      return;
    }

    // Determine target product IDs from query params
    final targetIds = <String>[];
    if (widget.productId1 != null && widget.productId1!.isNotEmpty) {
      targetIds.add(widget.productId1!);
    }
    if (widget.productId2 != null && widget.productId2!.isNotEmpty) {
      // Avoid duplicate in query params
      if (!targetIds.contains(widget.productId2!)) {
        targetIds.add(widget.productId2!);
      }
    }

    // Only sync if query params specify products and they differ from current controller state
    final currentIds = controller.productIds;
    if (targetIds.isNotEmpty && !_listsEqual(targetIds, currentIds)) {
      // Clear and repopulate to match query params exactly
      controller.clearAll();
      for (final id in targetIds) {
        controller.add(id);
      }
      // Update tracked sync state
      _lastSyncedProductId1 = widget.productId1;
      _lastSyncedProductId2 = widget.productId2;
    } else if (targetIds.isEmpty) {
      // No query params - still track that we've synced (empty sync)
      _lastSyncedProductId1 = widget.productId1;
      _lastSyncedProductId2 = widget.productId2;
    }
  }

  bool _listsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    // Watch auth state for app bar actions
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);
    final isAdmin = context.select<AuthController, bool>((c) => c.currentAppUser?.isAdmin == true);

    return Scaffold(
      appBar: _buildAppBar(context, isSignedIn, isAdmin, true),
      body: _buildBody(context),
      floatingActionButton: Consumer<CompareController>(
        builder: (context, controller, _) {
          // Show FAB when no products are selected
          if (controller.isEmpty) {
            return FloatingActionButton.extended(
              onPressed: () => _showProductPicker(context, controller, 0),
              icon: const Icon(Icons.add_outlined),
              label: const Text('Add product to compare'),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    bool isSignedIn,
    bool isAdmin,
    bool showAddButton,
  ) {
    return AppBar(
      title: const Text('Compare'),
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
        if (isAdmin)
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Admin',
            onPressed: () => context.push(AppRoutes.admin),
          ),
        if (showAddButton)
          IconButton(
            icon: const Icon(Icons.add_outlined),
            tooltip: 'Add product to compare',
            onPressed: () => _showProductPicker(context, context.read<CompareController>(), 0),
          ),
        _CartBadge(),
        if (isSignedIn)
          IconButton(
            icon: const Icon(Icons.logout_outlined),
            tooltip: 'Logout',
            onPressed: () {
              context.read<AuthController>().signOut();
              context.read<CartController>().clear();
            },
          )
        else
          IconButton(
            icon: const Icon(Icons.login_outlined),
            tooltip: 'Login',
            onPressed: () => context.go('${AppRoutes.login}?returnTo=${Uri.encodeComponent(AppRoutes.compare)}'),
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildBody(BuildContext context) {
    final repository = context.read<ProductRepositoryInterface>();

    return StreamBuilder<List<dynamic>>(
      stream: repository.productsStream,
      builder: (context, snapshot) {
        final products = (snapshot.data ?? []).cast<Product>();

        // Loading state - show skeletons for columns that have product IDs but no products yet
        // Also check repository.isLoading to handle race condition where _CachedProductsStream
        // emits empty list before fetch completes
        if ((snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) ||
            repository.isLoading) {
          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _buildCompareLayout(
                  context: context,
                  products: products,
                  isLoading: true,
                  constraints: constraints,
                );
              },
            ),
          );
        }

        // Error state
        if (snapshot.hasError) {
          return SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _buildCompareLayout(
                  context: context,
                  products: products,
                  isLoading: false,
                  error: snapshot.error.toString(),
                  constraints: constraints,
                );
              },
            ),
          );
        }

        // Success state - delegate to _buildCompareLayout which uses Consumer
        // to react to controller changes without recreating the StreamBuilder
        return SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return _buildCompareLayout(
                context: context,
                products: products,
                isLoading: false,
                constraints: constraints,
              );
            },
          ),
        );
      },
    );
  }

  Product? _findProduct(List<Product> products, String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  /// Builds the comparison layout using Consumer to react to CompareController changes
  /// without recreating the StreamBuilder.
  Widget _buildCompareLayout({
    required BuildContext context,
    required List<Product> products,
    required bool isLoading,
    required BoxConstraints constraints,
    String? error,
  }) {
    return Consumer<CompareController>(
      builder: (context, controller, _) {
        // Find products by ID from the current controller state
        final Product? product1 = controller.hasProductAt(0)
            ? _findProduct(products, controller.productIdAt(0)!)
            : null;
        final Product? product2 = controller.hasProductAt(1)
            ? _findProduct(products, controller.productIdAt(1)!)
            : null;

        return _buildLayout(
          context,
          constraints,
          controller,
          product1,
          product2,
          isLoading,
          error: error,
        );
      },
    );
  }

  Widget _buildLayout(
    BuildContext context,
    BoxConstraints constraints,
    CompareController controller,
    Product? product1,
    Product? product2,
    bool isLoading, {
    String? error,
  }) {
    final bool isWide = constraints.maxWidth >= 600;

    if (isWide) {
      return _buildWideLayout(context, controller, product1, product2, isLoading, error: error);
    } else {
      return _buildNarrowLayout(context, controller, product1, product2, isLoading, error: error);
    }
  }

  Widget _buildWideLayout(
    BuildContext context,
    CompareController controller,
    Product? product1,
    Product? product2,
    bool isLoading, {
    String? error,
  }) {
    return Padding(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Headers row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildColumnWithActions(context, controller, 0, product1, isLoading, error: error),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: _buildColumnWithActions(context, controller, 1, product2, isLoading, error: error),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.spaceMd),
          // Spec sheet row
          _buildSpecSheet(context, product1, product2),
        ],
      ),
    );
  }

  Widget _buildNarrowLayout(
    BuildContext context,
    CompareController controller,
    Product? product1,
    Product? product2,
    bool isLoading, {
    String? error,
  }) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceMd, vertical: AppTokens.spaceMd),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 600),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Headers row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildColumnWithActions(context, controller, 0, product1, isLoading, error: error),
                const SizedBox(width: AppTokens.spaceMd),
                _buildColumnWithActions(context, controller, 1, product2, isLoading, error: error),
              ],
            ),
            const SizedBox(height: AppTokens.spaceMd),
            // Spec sheet row
            _buildSpecSheet(context, product1, product2),
          ],
        ),
      ),
    );
  }

  Widget _buildColumnWithActions(
    BuildContext context,
    CompareController controller,
    int index,
    Product? product,
    bool isLoading, {
    String? error,
  }) {
    return CompareColumn(
      index: index,
      product: product,
      isLoading: isLoading && controller.hasProductAt(index),
      error: controller.hasProductAt(index) ? error : null,
      onReplace: () => _showProductPicker(context, controller, index),
      onClear: () => controller.clear(index),
      onAdd: () => _showProductPicker(context, controller, index),
    );
  }

  Widget _buildSpecSheet(BuildContext context, Product? product1, Product? product2) {
    // If both columns are empty, show empty state
    if (product1 == null && product2 == null) {
      return _buildEmptySpecSheet(context);
    }

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          _buildSpecRow(context, 'CPU', product1?.specs.cpu, product2?.specs.cpu),
          _buildDivider(context),
          _buildSpecRow(context, 'RAM', product1?.specs.ram, product2?.specs.ram),
          _buildDivider(context),
          _buildSpecRow(context, 'Storage', product1?.specs.storage, product2?.specs.storage),
          _buildDivider(context),
          _buildSpecRow(context, 'GPU', product1?.specs.gpu, product2?.specs.gpu),
          _buildDivider(context),
          _buildSpecRow(context, 'Battery', product1?.specs.battery, product2?.specs.battery),
        ],
      ),
    );
  }

  Widget _buildSpecRow(BuildContext context, String label, String? value1, String? value2) {
    return CompareSpecRow(
      label: label,
      value1: value1,
      value2: value2,
    );
  }

  Widget _buildDivider(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Divider(
      height: 1,
      thickness: 1,
      color: colors.outlineVariant,
      indent: AppTokens.spaceMd,
      endIndent: AppTokens.spaceMd,
    );
  }

  Widget _buildEmptySpecSheet(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          _buildEmptySpecRow(context, 'CPU'),
          _buildDivider(context),
          _buildEmptySpecRow(context, 'RAM'),
          _buildDivider(context),
          _buildEmptySpecRow(context, 'Storage'),
          _buildDivider(context),
          _buildEmptySpecRow(context, 'GPU'),
          _buildDivider(context),
          _buildEmptySpecRow(context, 'Battery'),
          const SizedBox(height: AppTokens.spaceMd),
          Padding(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            child: FilledButton.icon(
              onPressed: () => _showProductPicker(context, context.read<CompareController>(), 0),
              icon: const Icon(Icons.add_outlined),
              label: const Text('Add product to compare'),
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
        ],
      ),
    );
  }

  Widget _buildEmptySpecRow(BuildContext context, String label) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Text(
              '—',
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.end,
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          Expanded(
            child: Text(
              '—',
              style: TextStyle(
                color: colors.onSurfaceVariant,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  void _showProductPicker(BuildContext context, CompareController controller, int slotIndex) {
    final otherProductId = slotIndex == 0
        ? controller.productIdAt(1)
        : controller.productIdAt(0);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => _ProductPickerSheet(
        excludeProductId: otherProductId,
        onProductSelected: (productId) {
          controller.replace(slotIndex, productId);
          Navigator.of(context).pop();
        },
      ),
    );
  }
}

/// Modal bottom sheet for picking a product to compare.
class _ProductPickerSheet extends StatelessWidget {
  const _ProductPickerSheet({
    required this.excludeProductId,
    required this.onProductSelected,
  });

  final String? excludeProductId;
  final ValueChanged<String> onProductSelected;

  @override
  Widget build(BuildContext context) {
    final repository = context.read<ProductRepositoryInterface>();

    return StreamBuilder<List<dynamic>>(
      stream: repository.productsStream,
      builder: (context, snapshot) {
        final ThemeData theme = Theme.of(context);
        final ColorScheme colors = theme.colorScheme;

        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 400),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: Center(
              child: Text(
                'Failed to load products',
                style: theme.textTheme.bodyLarge?.copyWith(color: colors.error),
              ),
            ),
          );
        }

        final products = (snapshot.data ?? [])
            .cast<Product>()
            .where((p) => p.id != excludeProductId)
            .toList();

        if (products.isEmpty) {
          return ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 200),
            child: Center(
              child: Text(
                'No other products available',
                style: theme.textTheme.bodyLarge?.copyWith(color: colors.onSurfaceVariant),
              ),
            ),
          );
        }

        return ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(AppTokens.spaceMd),
                child: Text(
                  'Select a product to compare',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Flexible(
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: AppTokens.spaceMd, vertical: AppTokens.spaceSm),
                  shrinkWrap: true,
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppTokens.spaceSm),
                  itemBuilder: (context, index) {
                    final product = products[index];
                    return _ProductPickerCard(
                      product: product,
                      onTap: () => onProductSelected(product.id),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Product card for the picker sheet (compact horizontal layout).
class _ProductPickerCard extends StatelessWidget {
  const _ProductPickerCard({
    required this.product,
    required this.onTap,
  });

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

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
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceMd),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product image (compact) - fixed width to avoid unbounded constraints
              SizedBox(
                width: 80,
                child: AspectRatio(
                  aspectRatio: 4 / 3,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                    child: _buildImage(colors, theme),
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              // Product info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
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
                    Text(
                      product.brand,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppTokens.spaceSm),
                    // Price
                    Row(
                      children: [
                        Text(
                          'Select to compare',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '${product.price.toStringAsFixed(3)} TND',
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: colors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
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
        style: theme.textTheme.headlineSmall?.copyWith(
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

/// Cart badge widget for app bar - shows total item count.
class _CartBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Consumer<CartController>(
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
                onPressed: () => context.push(AppRoutes.cart),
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
    );
  }
}