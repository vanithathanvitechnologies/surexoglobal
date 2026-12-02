import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/constants/app_colors.dart';
import '../core/utils/currency_formatter.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/wishlist_provider.dart';
import '../screens/product_detail/product_detail_screen.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isHorizontal;
  final VoidCallback? onTap;
  final VoidCallback? onSeeMoreLikeThis;

  const ProductCard({
    super.key,
    required this.product,
    this.isHorizontal = false,
    this.onTap,
    this.onSeeMoreLikeThis,
  });

  String _resolveUnitLabel() {
    final raw = product.unit.replaceAll('/', '').trim();
    if (raw.isNotEmpty) {
      if (RegExp(r'^\d').hasMatch(raw)) {
        return raw;
      }
      return '1 $raw';
    }
    if (product.configurations.isNotEmpty) {
      final first = product.configurations.first.trim();
      if (first.length <= 12) return first;
    }
    return '1 unit';
  }

  List<String> _resolveSpecChips() {
    final chips = <String>[];
    for (final c in product.configurations) {
      final clean = c.trim();
      if (clean.isNotEmpty && clean.length <= 16) {
        chips.add(clean);
      }
      if (chips.length == 2) break;
    }
    if (chips.isEmpty && product.subcategory.trim().isNotEmpty) {
      chips.add(product.subcategory.trim());
    }
    return chips;
  }

  Widget _buildStarRating(double rating) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        final starValue = index + 1;
        IconData icon;
        if (rating >= starValue) {
          icon = Icons.star_rounded;
        } else if (rating >= starValue - 0.5) {
          icon = Icons.star_half_rounded;
        } else {
          icon = Icons.star_outline_rounded;
        }
        return Icon(icon, size: 13.5, color: const Color(0xFFF5B400));
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wishlistProvider = context.watch<WishlistProvider>();
    final cartProvider = context.watch<CartProvider>();
    final isFav = wishlistProvider.isFavorite(product.id);

    final cartIndex = cartProvider.items.indexWhere(
      (item) => item.product.id == product.id,
    );
    final cartQty = cartIndex >= 0 ? cartProvider.items[cartIndex].quantity : 0;

    final specChips = _resolveSpecChips();

    final openDetail =
        onTap ??
        () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ProductDetailScreen(product: product),
            ),
          );
        };

    return GestureDetector(
      onTap: openDetail,
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Rounded Bordered Image Box + Bottom Unit Bar + Overlapping ADD Button
            Expanded(
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFE5E7EB),
                        width: 1.1,
                      ),
                    ),
                    child: Column(
                      children: [
                        // Product Image Area
                        Expanded(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(13),
                                ),
                                child: Container(
                                  color: Colors.white,
                                  child: Image.network(
                                    product.images.isNotEmpty
                                        ? product.images.first
                                        : 'https://images.unsplash.com/photo-1555041469-a586c61ea9bc?w=500',
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: Icon(
                                        Icons.inventory_2_outlined,
                                        size: 38,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ),

                              // Top-Right Wishlist Heart
                              Positioned(
                                top: 6,
                                right: 6,
                                child: GestureDetector(
                                  onTap: () {
                                    wishlistProvider.toggleFavorite(product);
                                  },
                                  child: Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.88),
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.06),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      isFav
                                          ? Icons.favorite_rounded
                                          : Icons.favorite_border_rounded,
                                      size: 16,
                                      color: isFav
                                          ? AppColors.error
                                          : AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ),

                              // Bottom-Left Carousel Indicator Dots
                              Positioned(
                                left: 10,
                                bottom: 7,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.75),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: List.generate(4, (dotIdx) {
                                      final isFirst = dotIdx == 0;
                                      return Container(
                                        margin: EdgeInsets.only(
                                          right: dotIdx < 3 ? 3.5 : 0,
                                        ),
                                        width: isFirst ? 5.5 : 4.5,
                                        height: isFirst ? 5.5 : 4.5,
                                        decoration: BoxDecoration(
                                          color: isFirst
                                              ? const Color(0xFF374151)
                                              : const Color(0xFFCBD5E1),
                                          shape: BoxShape.circle,
                                        ),
                                      );
                                    }),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        // Bottom Unit Bar inside Rounded Card
                        Container(
                          height: 32,
                          width: double.infinity,
                          padding: const EdgeInsets.only(left: 10, right: 80),
                          decoration: const BoxDecoration(
                            color: Color(0xFFF6F8FA),
                            borderRadius: BorderRadius.vertical(
                              bottom: Radius.circular(13),
                            ),
                            border: Border(
                              top: BorderSide(
                                color: Color(0xFFEEF2F6),
                                width: 1,
                              ),
                            ),
                          ),
                          alignment: Alignment.centerLeft,
                          child: Text(
                            _resolveUnitLabel(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Overlapping Bottom-Right ADD / Stepper Button
                  Positioned(
                    right: 0,
                    bottom: 0,
                    child: !product.inStock
                        ? Container(
                            width: 78,
                            height: 34,
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3F4F6),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFD1D5DB),
                                width: 1.2,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: const Text(
                              'OUT',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: AppColors.textMuted,
                              ),
                            ),
                          )
                        : cartQty == 0
                        ? GestureDetector(
                            onTap: () {
                              cartProvider.addToCart(product);
                            },
                            child: Container(
                              width: 76,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: AppColors.primary,
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.04),
                                    blurRadius: 4,
                                    offset: const Offset(0, 1),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const Text(
                                'ADD',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          )
                        : Container(
                            width: 78,
                            height: 34,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                GestureDetector(
                                  onTap: () =>
                                      cartProvider.decrementQuantity(cartIndex),
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 4,
                                    ),
                                    child: Icon(
                                      Icons.remove_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$cartQty',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () =>
                                      cartProvider.incrementQuantity(cartIndex),
                                  behavior: HitTestBehavior.opaque,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 4,
                                    ),
                                    child: Icon(
                                      Icons.add_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            // 2. Price & Strikethrough MRP
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: Text(
                    CurrencyFormatter.format(product.price),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                if (product.originalPrice != null &&
                    product.originalPrice! > product.price) ...[
                  const SizedBox(width: 5),
                  Text(
                    CurrencyFormatter.format(product.originalPrice!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textMuted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
              ],
            ),

            // 3. Savings Amount (e.g. ₹501 OFF)
            if (product.savings > 0 || product.discountPercent > 0) ...[
              const SizedBox(height: 2),
              Text(
                product.savings > 0
                    ? '${CurrencyFormatter.format(product.savings)} OFF'
                    : '${product.discountPercent}% OFF',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
            ],

            const SizedBox(height: 4),

            // 4. Product Title (2 Lines)
            SizedBox(
              height: 33,
              child: Text(
                product.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.24,
                ),
              ),
            ),

            // 5. Specification / Feature Chips
            if (specChips.isNotEmpty) ...[
              const SizedBox(height: 5),
              SizedBox(
                height: 21,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: specChips.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 5),
                  itemBuilder: (context, idx) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDF8EB),
                        borderRadius: BorderRadius.circular(5),
                        border: Border.all(
                          color: const Color(0xFFF1E5C2),
                          width: 0.8,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        specChips[idx],
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF4A4225),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 6),

            // 6. Star Ratings + Rating Value (removed review count)
            Row(
              children: [
                _buildStarRating(product.rating),
                const SizedBox(width: 5),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 8),

            // 7. "View more details ▸" Green Outlined Button
            GestureDetector(
              onTap: openDetail,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primarySurface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.primaryBorder, width: 1),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'View more details',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark,
                      ),
                    ),
                    SizedBox(width: 2),
                    Icon(
                      Icons.arrow_right_rounded,
                      size: 15,
                      color: AppColors.primaryDark,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
