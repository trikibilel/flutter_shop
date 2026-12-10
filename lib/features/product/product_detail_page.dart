/// Product detail page for the Computer Shop app.
///
/// Displays full product specifications (CPU, RAM, Storage, GPU, Battery)
/// with add-to-cart and compare CTAs. Reads from ProductRepository cached stream.
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_shop/core/widgets/empty_state.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';
import 'package:flutter_shop/core/widgets/price_tag.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/models/product.dart';
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface;
import 'package:flutter_shop/routing/app_router.dart';
import 'package:flutter_shop/features/auth/auth_controller.dart';
import 'package:flutter_shop/features/cart/cart_controller.dart';

/// Product detail page showing specifications and CTAs.
class ProductDetailPage extends StatefulWidget {
  /// Creates a [ProductDetailPage].
  ///
  /// [productId] is the ID of the product to display.
  const ProductDetailPage({
    super.key,
    required this.productId,
  });

  /// The product ID to display.
  final String productId;

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  late final ProductRepositoryInterface _repository;
  Product? _cachedProduct;

  @override
  void initState() {
    super.initState();
    _repository = context.read<ProductRepositoryInterface>();
    // Check cache synchronously first - if product is already cached (e.g., from catalog),
    // we can show it immediately without waiting for the stream.
    _cachedProduct = _repository.getProductById(widget.productId);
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
  Widget build(BuildContext context) {
    // Watch auth state for app bar actions
    final isSignedIn = context.select<AuthController, bool>((c) => c.isSignedIn);
    final isAdmin = context.select<AuthController, bool>((c) => c.currentAppUser?.isAdmin == true);

    return Scaffold(
      appBar: _buildAppBar(context, isSignedIn, isAdmin),
      body: _buildBody(context),
    );
  }

  PreferredSizeWidget _buildAppBar(
    BuildContext context,
    bool isSignedIn,
    bool isAdmin,
  ) {
    return AppBar(
      title: const Text('Computer Shop'),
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

  Widget _buildBody(BuildContext context) {
    // If we have the product from cache, show it immediately
    if (_cachedProduct != null) {
      return _ProductDetailContent(product: _cachedProduct!);
    }

    // Otherwise, listen to the stream for updates
    return StreamBuilder<List<Product>>(
      stream: _repository.productsStream,
      builder: (context, snapshot) {
        // Error state: fetch failed (check first to avoid loading/error conflict)
        if (snapshot.hasError) {
          return ErrorState(
            message: _repository.error ?? 'Failed to load product. Please try again.',
            onRetry: () => _retryFetch(context),
          );
        }

        // Loading state: show LoadingView while waiting for first emission
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingView();
        }

        final products = snapshot.data?.cast<Product>() ?? [];
        final product = _findProduct(products, widget.productId);

        // Not found state: stream has data, repository not loading, but product not in cache
        if (product == null) {
          return EmptyState(
            title: 'Product not found',
            message: 'The product you\'re looking for doesn\'t exist or has been removed.',
            icon: Icons.inventory_2_outlined,
            actionLabel: 'Back to catalog',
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

        // Success state: product found
        return _ProductDetailContent(product: product);
      },
    );
  }

  Product? _findProduct(List<Product> products, String id) {
    for (final product in products) {
      if (product.id == id) return product;
    }
    return null;
  }

  void _retryFetch(BuildContext context) {
    // Trigger a refresh by calling fetchProducts
    _repository.fetchProducts();
  }
}

/// Product detail content with all fields and CTAs.
class _ProductDetailContent extends StatelessWidget {
  const _ProductDetailContent({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final bool isOutOfStock = product.stock <= 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTokens.spaceMd),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Product image with fallback
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppTokens.radiusCard),
              child: _buildImage(colors, theme),
            ),
          ),
          const SizedBox(height: AppTokens.spaceLg),

          // Product name
          Text(
            product.name,
            style: theme.textTheme.headlineSmall?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceSm),

          // Brand
          Text(
            product.brand,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppTokens.spaceLg),

          // Price and stock row
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Price
              PriceTag(price: product.price),
              const SizedBox(width: AppTokens.spaceMd),
              // Stock indicator
              _buildStockIndicator(context, product.stock),
            ],
          ),
          const SizedBox(height: AppTokens.spaceXl),

          // Spec sheet
          Text(
            'Specifications',
            style: theme.textTheme.titleLarge?.copyWith(
              color: colors.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppTokens.spaceMd),
          _buildSpecSheet(context),
          const SizedBox(height: AppTokens.spaceXl),

          // CTA buttons
          _buildCtaButtons(context, isOutOfStock),
        ],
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

  Widget _buildStockIndicator(BuildContext context, int stock) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    StockStatus status;
    if (stock <= 0) {
      status = StockStatus.outOfStock;
    } else if (stock <= 10) {
      status = StockStatus.lowStock;
    } else {
      status = StockStatus.inStock;
    }

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceSm,
        vertical: AppTokens.spaceXs,
      ),
      decoration: BoxDecoration(
        color: status.backgroundColor(colors),
        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
      ),
      child: Text(
        status.label,
        style: theme.textTheme.labelSmall?.copyWith(
          color: status.textColor(colors),
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildSpecSheet(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;
    final specs = product.specs;

    final specRows = [
      ('CPU', specs.cpu),
      ('RAM', specs.ram),
      ('Storage', specs.storage),
      ('GPU', specs.gpu),
      ('Battery', specs.battery),
    ];

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(AppTokens.radiusCard),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          for (int i = 0; i < specRows.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                thickness: 1,
                color: colors.outlineVariant,
                indent: AppTokens.spaceMd,
                endIndent: AppTokens.spaceMd,
              ),
            _buildSpecRow(context, specRows[i].$1, specRows[i].$2),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecRow(BuildContext context, String label, String? value) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colors = theme.colorScheme;

    final displayValue = value?.isNotEmpty == true ? value! : '—';
    final bool isMissing = value?.isNotEmpty != true;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.spaceMd,
        vertical: AppTokens.spaceMd,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Label
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: AppTokens.spaceMd),
          // Value
          Expanded(
            child: Text(
              displayValue,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: isMissing ? colors.onSurfaceVariant : colors.onSurface,
                fontWeight: isMissing ? FontWeight.w400 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCtaButtons(BuildContext context, bool isOutOfStock) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isWide = constraints.maxWidth >= 600;

        if (isWide) {
          return Row(
            children: [
              Expanded(
                child: AppButton(
                  label: 'Add to cart',
                  onPressed: isOutOfStock ? null : () => _onAddToCart(context),
                  style: AppButtonStyle.primary,
                  isFullWidth: true,
                  semanticLabel: isOutOfStock ? 'Out of stock, cannot add to cart' : 'Add to cart',
                ),
              ),
              const SizedBox(width: AppTokens.spaceMd),
              Expanded(
                child: AppButton(
                  label: 'Compare',
                  onPressed: () => _onCompare(context),
                  style: AppButtonStyle.outline,
                  isFullWidth: true,
                  semanticLabel: 'Compare this product',
                ),
              ),
            ],
          );
        }

        return Column(
          children: [
            AppButton(
              label: 'Add to cart',
              onPressed: isOutOfStock ? null : () => _onAddToCart(context),
              style: AppButtonStyle.primary,
              isFullWidth: true,
              semanticLabel: isOutOfStock ? 'Out of stock, cannot add to cart' : 'Add to cart',
            ),
            const SizedBox(height: AppTokens.spaceMd),
            AppButton(
              label: 'Compare',
              onPressed: () => _onCompare(context),
              style: AppButtonStyle.outline,
              isFullWidth: true,
              semanticLabel: 'Compare this product',
            ),
          ],
        );
      },
    );
  }

  void _onAddToCart(BuildContext context) {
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

  void _onCompare(BuildContext context) {
    context.push('${AppRoutes.compare}?productId1=${product.id}');
  }
}

/// Stock status enum reused from stock_indicator.dart
enum StockStatus {
  inStock(
    label: 'In Stock',
    lightBg: Color(0xFFE8F5E9),
    lightText: Color(0xFF1B5E20),
    darkBg: Color(0xFF1B5E20),
    darkText: Color(0xFFE8F5E9),
  ),

  lowStock(
    label: 'Low Stock',
    lightBg: Color(0xFFFFF3E0),
    lightText: Color(0xFFE65100),
    darkBg: Color(0xFFFFF3E0),
    darkText: Color(0xFFE65100),
  ),

  outOfStock(
    label: 'Out of Stock',
    lightBg: Color(0xFFFBE9E7),
    lightText: Color(0xFFB71C1C),
    darkBg: Color(0xFFB71C1C),
    darkText: Color(0xFFFBE9E7),
  );

  const StockStatus({
    required this.label,
    required this.lightBg,
    required this.lightText,
    required this.darkBg,
    required this.darkText,
  });

  final String label;
  final Color lightBg;
  final Color lightText;
  final Color darkBg;
  final Color darkText;

  Color backgroundColor(ColorScheme colors) {
    return colors.brightness == Brightness.light ? lightBg : darkBg;
  }

  Color textColor(ColorScheme colors) {
    return colors.brightness == Brightness.light ? lightText : darkText;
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