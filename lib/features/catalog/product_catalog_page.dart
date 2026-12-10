/// Product catalog page for the Computer Shop app.
///
/// Displays a two-column grid of products with three-state handling:
/// loading (skeletons), empty, error (with retry), and success (grid).
/// Includes in-memory search and sort over the cached product list.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemNavigator;
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../features/auth/auth_controller.dart';
import '../../features/cart/cart_controller.dart';
import '../../features/compare/compare_controller.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/theme/app_tokens.dart';
import '../../routing/app_router.dart';
import '../../data/models/product.dart';
import 'widgets/product_card.dart';
import 'widgets/skeleton_product_card.dart';
import 'widgets/catalog_search_bar.dart';
import 'widgets/catalog_sort_button.dart';
import 'product_search.dart' show filterProducts;
import 'product_sort.dart' show sortProducts, SortMode;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;

/// Product catalog page showing a grid of products with search and sort.
class ProductCatalogPage extends StatelessWidget {
  /// Creates a [ProductCatalogPage].
  const ProductCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    // The grid view builds its own Scaffold with AppBar so it can
    // show/hide the sort button based on loading state.
    return const _CatalogGridView();
  }
}

/// Internal grid view that consumes ProductRepository and handles search/sort.
class _CatalogGridView extends StatefulWidget {
  const _CatalogGridView();

  @override
  State<_CatalogGridView> createState() => _CatalogGridViewState();
}

class _CatalogGridViewState extends State<_CatalogGridView> {
  late final ProductRepositoryInterface _repository;
  late final TextEditingController _searchController;
  String _query = '';
  SortMode _sortMode = SortMode.newest;

  @override
  void initState() {
    super.initState();
    _repository = context.read<ProductRepositoryInterface>();
    _searchController = TextEditingController();
    // Schedule fetch after the first frame to avoid "setState() called during build"
    // when fetchProducts() triggers notifyListeners() on the ChangeNotifierProvider.
    // Only fetch if there's no error already (e.g., from a failed previous fetch).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_repository.error == null) {
        _repository.fetchProducts();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Watch auth state for app bar actions
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);
    final isAdmin = context.select<AuthController, bool>((c) => c.currentAppUser?.isAdmin == true);

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        // Only show exit confirmation if there's no navigation history to go back to
        final router = GoRouter.of(context);
        if (router.canPop()) {
          // There's history, do a normal router pop
          router.pop();
        } else {
          // No history (landing page), show exit confirmation
          final shouldExit = await _showExitConfirmationDialog(context);
          if (shouldExit && context.mounted) {
            SystemNavigator.pop();
          }
        }
      },
      child: StreamBuilder<List<dynamic>>(
        stream: _repository.productsStream,
        builder: (context, snapshot) {
        // Loading state - no search bar, no sort button
        // Check both isLoading and connectionState to catch initial loading
        // before the stream emits and before isLoading becomes true.
        if ((_repository.isLoading || snapshot.connectionState == ConnectionState.waiting) && !snapshot.hasData) {
          return Scaffold(
            appBar: _buildAppBar(context, isSignedIn, isAdmin, false),
            body: SafeArea(child: _buildSkeletonGrid()),
          );
        }

        // Error state - no search bar, no sort button
        if (snapshot.hasError || (_repository.error != null && !snapshot.hasData)) {
          return Scaffold(
            appBar: _buildAppBar(context, isSignedIn, isAdmin, false),
            body: SafeArea(child: _buildErrorState()),
          );
        }

        final products = snapshot.data?.cast<Product>() ?? [];

        // Empty catalog state - no search bar, no sort button
        if (products.isEmpty) {
          return Scaffold(
            appBar: _buildAppBar(context, isSignedIn, isAdmin, false),
            body: SafeArea(child: _buildEmptyState()),
          );
        }

        // Success state - filter then sort
        final filteredProducts = filterProducts(products, _query);
        final sortedProducts = sortProducts(filteredProducts, _sortMode);

        // No results state - show search bar and sort button
        if (sortedProducts.isEmpty) {
          return Scaffold(
            appBar: _buildAppBar(context, isSignedIn, isAdmin, true),
            body: SafeArea(child: _buildNoResultsState()),
          );
        }

        // Success state with search bar, sort button, and filtered/sorted grid
        return Scaffold(
          appBar: _buildAppBar(context, isSignedIn, isAdmin, true),
          body: SafeArea(
            child: Column(
              children: [
                CatalogSearchBar(
                  controller: _searchController,
                  onChanged: _onQueryChanged,
                ),
                // Subtle divider between search bar and grid
                const Divider(height: 1, thickness: 0.5, indent: 16, endIndent: 16),
                Expanded(
                  child: _buildProductGrid(sortedProducts),
                ),
              ],
            ),
          ),
        );
      },
    ),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    bool isSignedIn,
    bool isAdmin,
    bool showSort,
  ) {
    return AppBar(
      title: const Text('Computer Shop'),
      actions: [
        // Admin entry point — only visible for admin users
        if (isAdmin)
          IconButton(
            icon: const Icon(Icons.admin_panel_settings_outlined),
            tooltip: 'Admin',
            onPressed: () => context.push(AppRoutes.admin),
          ),
        // Sort button — only when products are loaded
        if (showSort)
          CatalogSortButton(
            mode: _sortMode,
            onChanged: _onSortChanged,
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
            onPressed: () => context.go('${AppRoutes.login}?returnTo=${Uri.encodeComponent(AppRoutes.catalog)}'),
          ),
        const SizedBox(width: 8),
      ],
    );
  }

  void _onQueryChanged(String query) {
    setState(() {
      _query = query;
    });
  }

  void _onSortChanged(SortMode mode) {
    setState(() {
      _sortMode = mode;
    });
  }

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppTokens.spaceMd,
        mainAxisSpacing: AppTokens.spaceMd,
        childAspectRatio: 0.72, // Taller cards for stock under price layout
      ),
      itemCount: 6, // Fixed 6 skeleton cards
      itemBuilder: (context, index) => const SkeletonProductCard(),
    );
  }

  Widget _buildEmptyState() {
    return EmptyState(
      title: 'No products yet',
      message: 'The store has no products yet. Check back later!',
      icon: Icons.inventory_2_outlined,
      actionLabel: 'Retry',
      onAction: () => _repository.refreshProducts(),
    );
  }

  Widget _buildErrorState() {
    return ErrorState(
      message: _repository.error ?? 'Failed to load products. Please try again.',
      onRetry: () => _repository.refreshProducts(),
    );
  }

  Widget _buildNoResultsState() {
    return Column(
      children: [
        CatalogSearchBar(
          controller: _searchController,
          onChanged: _onQueryChanged,
        ),
        const Divider(height: 1, thickness: 0.5, indent: 16, endIndent: 16),
        Expanded(
          child: EmptyState(
            title: 'No products match "$_query"',
            message: 'Try a different search term or clear the search.',
            icon: Icons.search_off,
            actionLabel: 'Clear search',
            onAction: () {
              _searchController.clear();
              _onQueryChanged('');
            },
          ),
        ),
      ],
    );
  }

  Widget _buildProductGrid(List<Product> products) {
    return GridView.builder(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppTokens.spaceMd,
        mainAxisSpacing: AppTokens.spaceMd,
        childAspectRatio: 0.72, // Taller cards for stock under price layout
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          product: product,
          onTap: () => context.push('/product/${product.id}'),
          onLongPress: () => _onAddToCompare(context, product),
          onAddToCart: () => _onAddToCart(context, product),
        );
      },
    );
  }

  void _onAddToCart(BuildContext context, Product product) {
    final cartController = context.read<CartController>();
    final added = cartController.add(
      productId: product.id,
      name: product.name,
      brand: product.brand,
      price: product.price,
      imageUrl: product.imageUrl,
      stock: product.stock,
    );

    if (added) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} added to cart'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _onAddToCompare(BuildContext context, Product product) {
    final controller = context.read<CompareController>();

    // Check if already in comparison
    if (controller.contains(product.id)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} is already in comparison'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Check if comparison is full
    if (controller.isFull) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Comparison is full. Clear a slot first.'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }

    // Add to comparison and navigate
    controller.add(product.id);
    context.push('${AppRoutes.compare}?productId1=${product.id}');
  }

  Future<bool> _showExitConfirmationDialog(BuildContext context) async {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(
              'Exit app?',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            content: Text(
              'Are you sure you want to exit the app?',
              style: theme.textTheme.bodyMedium,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                  'Cancel',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.onError,
                ),
                child: Text(
                  'Exit',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ) ??
        false;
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