/// Skeleton product card for loading state.
///
/// Matches the dimensions and layout of ProductCard for seamless transition.
library;

import 'package:flutter/material.dart';
import '../../../core/theme/app_tokens.dart';

/// A skeleton card matching the product card layout for loading state.
class SkeletonProductCard extends StatefulWidget {
  /// Creates a [SkeletonProductCard].
  const SkeletonProductCard({super.key});

  @override
  State<SkeletonProductCard> createState() => _SkeletonProductCardState();
}

class _SkeletonProductCardState extends State<SkeletonProductCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);

    _shimmerAnimation = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image placeholder (16:10 aspect ratio)
          AspectRatio(
            aspectRatio: 16 / 10,
            child: AnimatedBuilder(
              animation: _shimmerAnimation,
              builder: (context, child) {
                return Container(
                  color: Color.lerp(
                    colors.surfaceContainerHighest,
                    colors.surfaceContainerLow,
                    _shimmerAnimation.value,
                  ),
                );
              },
            ),
          ),
          // Content placeholder
          Padding(
            padding: const EdgeInsets.all(AppTokens.spaceMd),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Name placeholder (2 lines)
                AnimatedBuilder(
                  animation: _shimmerAnimation,
                  builder: (context, child) {
                    return Container(
                      height: 20,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          colors.surfaceContainerHighest,
                          colors.surfaceContainerLow,
                          _shimmerAnimation.value,
                        ),
                        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.spaceXs),
                AnimatedBuilder(
                  animation: _shimmerAnimation,
                  builder: (context, child) {
                    return Container(
                      height: 20,
                      width: 120,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          colors.surfaceContainerHighest,
                          colors.surfaceContainerLow,
                          _shimmerAnimation.value,
                        ),
                        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.spaceSm),
                // Brand placeholder (1 line)
                AnimatedBuilder(
                  animation: _shimmerAnimation,
                  builder: (context, child) {
                    return Container(
                      height: 16,
                      width: 80,
                      decoration: BoxDecoration(
                        color: Color.lerp(
                          colors.surfaceContainerHighest,
                          colors.surfaceContainerLow,
                          _shimmerAnimation.value,
                        ),
                        borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTokens.spaceMd),
                // Price + Stock row placeholder
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Price placeholder
                    AnimatedBuilder(
                      animation: _shimmerAnimation,
                      builder: (context, child) {
                        return Container(
                          height: 20,
                          width: 100,
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              colors.surfaceContainerHighest,
                              colors.surfaceContainerLow,
                              _shimmerAnimation.value,
                            ),
                            borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                          ),
                        );
                      },
                    ),
                    // Stock indicator placeholder
                    AnimatedBuilder(
                      animation: _shimmerAnimation,
                      builder: (context, child) {
                        return Container(
                          height: 24,
                          width: 70,
                          decoration: BoxDecoration(
                            color: Color.lerp(
                              colors.surfaceContainerHighest,
                              colors.surfaceContainerLow,
                              _shimmerAnimation.value,
                            ),
                            borderRadius: BorderRadius.circular(AppTokens.radiusControl),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}