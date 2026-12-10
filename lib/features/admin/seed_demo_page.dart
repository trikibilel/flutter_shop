/// Seed demo products page for the Computer Shop app.
///
/// Allows admin to seed 20-30 demo products with confirmation, progress, and result display.
/// Guarded route at /admin/seed (requires admin authentication).
library;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter_shop/core/widgets/app_button.dart';
import 'package:flutter_shop/core/widgets/error_state.dart';
import 'package:flutter_shop/core/widgets/loading_view.dart';
import 'package:flutter_shop/core/theme/app_tokens.dart';
import 'package:flutter_shop/data/repositories/product_repository.dart'
    show ProductRepositoryInterface, SeedResult;
import 'package:flutter_shop/routing/app_router.dart';

/// Seed demo products page with confirmation, progress, and result.
class SeedDemoPage extends StatelessWidget {
  /// Creates a [SeedDemoPage].
  const SeedDemoPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _buildAppBar(context),
      body: _buildBody(context),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      title: const Text('Seed Demo Data'),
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
    return Consumer<ProductRepositoryInterface>(
      builder: (context, productRepo, _) {
        return _SeedDemoContent(productRepo: productRepo);
      },
    );
  }
}

/// Internal widget for seed demo content with its own state.
class _SeedDemoContent extends StatefulWidget {
  const _SeedDemoContent({required this.productRepo});

  final ProductRepositoryInterface productRepo;

  @override
  State<_SeedDemoContent> createState() => _SeedDemoContentState();
}

enum _SeedState {
  initial,
  confirming,
  inProgress,
  done,
  error,
}

class _SeedDemoContentState extends State<_SeedDemoContent> {
  _SeedState _state = _SeedState.initial;
  String? _errorMessage;
  SeedResult? _result;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.spaceLg),
          child: _buildStateWidget(context),
        ),
      ),
    );
  }

  Widget _buildStateWidget(BuildContext context) {
    switch (_state) {
      case _SeedState.initial:
        return _buildInitialState(context);
      case _SeedState.confirming:
        // This state is handled by a dialog, so we show initial
        return _buildInitialState(context);
      case _SeedState.inProgress:
        return _buildProgressState(context);
      case _SeedState.done:
        return _buildDoneState(context);
      case _SeedState.error:
        return _buildErrorState(context);
    }
  }

  Widget _buildInitialState(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          Icons.auto_awesome_outlined,
          size: 64,
          color: colors.primary,
        ),
        const SizedBox(height: AppTokens.spaceLg),
        Text(
          'Seed Demo Data',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.spaceMd),
        Text(
          'This will add 25 realistic computer products with specs and images to the catalog. '
          'Existing products (matched by name and brand) will be skipped.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colors.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.spaceXl),
        AppButton(
          label: 'Start Seeding',
          icon: const Icon(Icons.auto_awesome_outlined),
          style: AppButtonStyle.primary,
          isFullWidth: true,
          onPressed: _showConfirmationDialog,
        ),
      ],
    );
  }

  Future<void> _showConfirmationDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Seeding'),
        content: const Text(
          'This will add 25 demo products to the catalog. '
          'Products that already exist (same name and brand) will be skipped. '
          'Do you want to continue?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Continue'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _state = _SeedState.inProgress;
      });
      await _runSeed();
    }
  }

  Future<void> _runSeed() async {
    try {
      final result = await widget.productRepo.seedDemoProducts();

      if (!mounted) return;

      setState(() {
        _result = result;
        if (result.hasErrors) {
          _state = _SeedState.error;
          _errorMessage = result.errors.join('\n');
        } else {
          _state = _SeedState.done;
        }
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _SeedState.error;
        _errorMessage = 'Seeding failed: $e';
      });
    }
  }

  Widget _buildProgressState(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const LoadingView(),
        const SizedBox(height: AppTokens.spaceLg),
        Text(
          'Seeding products...',
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.spaceMd),
        // We can't easily show real-time progress without a stream,
        // so we just show a generic progress indicator
        const LinearProgressIndicator(),
      ],
    );
  }

  Widget _buildDoneState(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final result = _result!;
    final total = result.added + result.skipped;
    final allSkipped = result.added == 0 && result.skipped > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          allSkipped ? Icons.info_outline : Icons.check_circle_outline,
          size: 64,
          color: allSkipped ? colors.primary : colors.tertiary,
        ),
        const SizedBox(height: AppTokens.spaceLg),
        Text(
          allSkipped ? 'Already Seeded' : 'Seeding Complete',
          style: theme.textTheme.headlineMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTokens.spaceMd),
        Card(
          color: colors.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(AppTokens.spaceLg),
            child: Column(
              children: [
                _ResultRow(
                  label: 'Products Added',
                  value: result.added.toString(),
                  color: colors.tertiary,
                ),
                const Divider(),
                _ResultRow(
                  label: 'Products Skipped',
                  value: result.skipped.toString(),
                  color: colors.primary,
                ),
                if (result.errors.isNotEmpty) ...[
                  const Divider(),
                  _ResultRow(
                    label: 'Errors',
                    value: result.errors.length.toString(),
                    color: colors.error,
                  ),
                ],
                const Divider(),
                _ResultRow(
                  label: 'Total Processed',
                  value: total.toString(),
                  color: colors.onSurface,
                  isBold: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.spaceXl),
        AppButton(
          label: 'Back to Admin',
          style: AppButtonStyle.primary,
          isFullWidth: true,
          onPressed: () {
            final router = GoRouter.of(context);
            if (router.canPop()) {
              router.pop();
            } else {
              context.pop();
            }
          },
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return ErrorState(
      message: _errorMessage ?? 'Seeding failed. Please try again.',
      onRetry: () {
        setState(() {
          _state = _SeedState.initial;
          _errorMessage = null;
        });
      },
    );
  }
}

/// Result row widget for done state.
class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    required this.color,
    this.isBold = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool isBold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.spaceSm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: color,
              fontWeight: isBold ? FontWeight.w600 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}