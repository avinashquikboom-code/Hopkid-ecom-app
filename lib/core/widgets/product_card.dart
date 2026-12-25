import 'package:material_ui/material_ui.dart';
import '../../domain/entities/product.dart';
import '../constants/app_colors.dart';
import '../constants/app_constants.dart';
import '../constants/app_icons.dart';
import 'badges_and_price.dart';

String _formatInr(double value) {
  final n = value.isFinite && value > 0 ? value.round() : 0;
  final s = n.toString();
  if (s.length <= 3) return '${AppConstants.currencySymbol}$s';
  final last3 = s.substring(s.length - 3);
  final rest = s.substring(0, s.length - 3);
  final formattedRest = rest.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{2})+$)'),
    (m) => '${m[1]},',
  );
  return '${AppConstants.currencySymbol}$formattedRest,$last3';
}

class ProductCard extends StatelessWidget {
  final Product product;
  final bool isWishlisted;
  final VoidCallback onTap;
  final VoidCallback onToggleWishlist;
  final String? heroTag;

  const ProductCard({
    super.key,
    required this.product,
    required this.isWishlisted,
    required this.onTap,
    required this.onToggleWishlist,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final price = product.price.isFinite && product.price > 0 ? product.price : 0.0;
    final mrp = product.originalPrice.isFinite && product.originalPrice > 0
        ? product.originalPrice
        : price;
    final hasDiscount = mrp > price && mrp > 0;
    final computedPct = hasDiscount ? (((mrp - price) / mrp) * 100).round() : 0;
    final rawLabel = product.discountLabel?.trim();
    final discountText = hasDiscount
        ? ((rawLabel != null && rawLabel.isNotEmpty)
            ? rawLabel
            : (computedPct > 0 ? '$computedPct% OFF' : null))
        : null;
    final imageUrl = product.images.isNotEmpty ? product.images.first : '';

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFECECEC), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // A. Square light-grey image container with BoxFit.contain
              Expanded(
                child: Container(
                  width: double.infinity,
                  color: const Color(0xFFF5F5F5),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(6),
                        child: Hero(
                          tag: heroTag ?? 'product-image-${product.id}',
                          child: HopkidImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.contain,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      // B. Floating circular wishlist button (top-right)
                      Positioned(
                        top: 5,
                        right: 5,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: onToggleWishlist,
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.08),
                                  blurRadius: 4,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Icon(
                              isWishlisted
                                  ? AppIcons.heartFill
                                  : AppIcons.heartLine,
                              size: 14,
                              color: isWishlisted
                                  ? AppColors.error
                                  : AppColors.secondaryText,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // C. Compact aligned Product Info below image
              Padding(
                padding: const EdgeInsets.fromLTRB(7, 6, 7, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 27,
                      child: Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1F2937),
                          height: 1.22,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          _formatInr(price),
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF111827),
                          ),
                        ),
                        if (hasDiscount)
                          Text(
                            _formatInr(mrp),
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: Color(0xFF9CA3AF),
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        if (discountText != null)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryPurple,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              discountText,
                              style: const TextStyle(
                                fontSize: 7.5,
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                              ),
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
}
