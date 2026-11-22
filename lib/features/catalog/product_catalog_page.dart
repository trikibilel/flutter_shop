/// Product catalog page for the Computer Shop app.
///
/// Displays a two-column grid of products with three-state handling:
/// loading (skeletons), empty, error (with retry), and success (grid).
/// Includes in-memory search over the cached product list.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../features/auth/auth_controller.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import '../../core/theme/app_tokens.dart';
import '../../routing/app_router.dart';
import '../../data/models/product.dart';
import 'widgets/product_card.dart';
import 'widgets/skeleton_product_card.dart';
import 'widgets/catalog_search_bar.dart';
import 'product_search.dart' show filterProducts;
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;

/// Product catalog page showing a grid of products with search.
class ProductCatalogPage extends StatelessWidget {
  /// Creates a [ProductCatalogPage].
  const ProductCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Watch auth state for app bar actions
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);
    final isAdmin = context.select<AuthController, bool>((c) => c.currentAppUser?.isAdmin == true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Computer Shop'),
        actions: [
          // Admin entry point — only visible for admin users
          if (isAdmin)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings_outlined),
              tooltip: 'Admin',
              onPressed: () => context.go(AppRoutes.admin),
            ),
          if (isSignedIn)
            IconButton(
              icon: const Icon(Icons.logout_outlined),
              tooltip: 'Logout',
              onPressed: () => context.read<AuthController>().signOut(),
            )
          else
            IconButton(
              icon: const Icon(Icons.login_outlined),
              tooltip: 'Login',
              onPressed: () => context.push(AppRoutes.login),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: _CatalogGridView(),
      ),
    );
  }
}

/// Internal grid view that consumes ProductRepository and handles search.
class _CatalogGridView extends StatefulWidget {
  @override
  State<_CatalogGridView> createState() => _CatalogGridViewState();
}

class _CatalogGridViewState extends State<_CatalogGridView> {
  late final ProductRepositoryInterface _repository;
  late final TextEditingController _searchController;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _repository = context.read<ProductRepositoryInterface>();
    _searchController = TextEditingController();
    // Trigger initial fetch
    _repository.fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<dynamic>>(
      stream: _repository.productsStream,
      builder: (context, snapshot) {
        // Loading state - no search bar
        if (_repository.isLoading && !snapshot.hasData) {
          return _buildSkeletonGrid();
        }

        // Error state - no search bar
        if (snapshot.hasError || (_repository.error != null && !snapshot.hasData)) {
          return _buildErrorState();
        }

        final products = snapshot.data?.cast<Product>() ?? [];

        // Empty catalog state - no search bar
        if (products.isEmpty) {
          return _buildEmptyState();
        }

        // Success state - show search bar and filtered grid
        final filteredProducts = filterProducts(products, _query);

        // No results state
        if (filteredProducts.isEmpty) {
          return _buildNoResultsState();
        }

        // Success state with search bar and filtered grid
        return Column(
          children: [
            CatalogSearchBar(
              controller: _searchController,
              onChanged: _onQueryChanged,
            ),
            Expanded(
              child: _buildProductGrid(filteredProducts),
            ),
          ],
        );
      },
    );
  }

  void _onQueryChanged(String query) {
    setState(() {
      _query = query;
    });
  }

  Widget _buildSkeletonGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: AppTokens.spaceMd,
        mainAxisSpacing: AppTokens.spaceMd,
        childAspectRatio: 0.75,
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
        childAspectRatio: 0.75,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductCard(
          product: product,
          onTap: () {
            // TODO: Navigate to product detail (Story 3.1)
          },
        );
      },
    );
  }
}