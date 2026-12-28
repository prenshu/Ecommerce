import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_state.dart';
import '../../theme/app_theme.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/motion_kit.dart';
import 'product_detail_screen.dart';

class WishlistScreen extends StatelessWidget {
  const WishlistScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final tokens = context.storeTokens;
    final items = state.wishlistProducts;
    final width = MediaQuery.sizeOf(context).width;
    final crossAxisCount = width > 1050 ? 4 : (width > 700 ? 3 : 2);

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    'Saved Wishlist',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.buyActionColor,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '${items.length}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      color: tokens.buyActionForeground,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.favorite_border_rounded,
                          size: 62,
                          color: tokens.textMuted,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Your wishlist is empty',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Tap the heart icon on any product to save it here.',
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 110),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossAxisCount,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 0.67,
                    ),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final product = items[i];
                      return ScrollWaveCard(
                        index: i,
                        child: Builder(
                          builder: (cardCtx) => ProductCard(
                            product: product,
                            heroPrefix: 'wish',
                            onTap: () => Navigator.of(context).push(
                              MotionRoute.containerMorph(
                                sourceContext: cardCtx,
                                startRadius: context.storeTokens.cardRadius,
                                page: ProductDetailScreen(
                                  product: product,
                                  heroPrefix: 'wish',
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
