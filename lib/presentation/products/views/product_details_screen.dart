import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/theme/hopkid_typography.dart';
import '../../../core/widgets/badges_and_price.dart';
import '../../../core/widgets/buttons.dart';
import '../../../core/widgets/hopkid_app_bar.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/selectors.dart';
import '../../../core/widgets/state_widgets.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../wishlist/viewmodels/wishlist_viewmodel.dart';
import '../viewmodels/product_details_viewmodel.dart';

class ProductDetailsScreen extends ConsumerStatefulWidget {
  final String productId;

  const ProductDetailsScreen({super.key, required this.productId});

  @override
  ConsumerState<ProductDetailsScreen> createState() =>
      _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends ConsumerState<ProductDetailsScreen> {
  final PageController _pageController = PageController();

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref
          .read(productDetailsViewModelProvider.notifier)
          .loadProduct(widget.productId);
    });
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _addToCart(dynamic product, dynamic details, {bool buyNow = false}) {
    ref.read(cartViewModelProvider.notifier).addToCart(
          product,
          size: details.selectedSize,
          quantity: details.quantity,
        );
    if (buyNow) {
      context.push('/checkout');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${product.name} added to cart!'),
        action: SnackBarAction(
          label: 'View Cart',
          onPressed: () => context.go('/cart'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(productDetailsViewModelProvider);
    final vm = ref.read(productDetailsViewModelProvider.notifier);
    final product = details.product;

    if (product == null) {
      return const Scaffold(
        appBar: HopkidAppBar(title: 'Product Details'),
        body: LoadingWidget(),
      );
    }

    final isWishlisted = ref
        .watch(wishlistViewModelProvider)
        .any((p) => p.id == product.id);
    final size = MediaQuery.sizeOf(context);
    final isWide = Responsive.isTablet(context) || size.width >= 700;
    final isCompact = size.width < 360;
    final maxGalleryHeight = isWide
        ? (size.height * 0.62).clamp(320.0, 520.0)
        : (size.height * 0.44).clamp(240.0, 420.0);

    final actionButtons = isCompact
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SecondaryButton(
                label: 'Add to Cart',
                icon: AppIcons.cartLine,
                onPressed: () => _addToCart(product, details),
              ),
              const SizedBox(height: 10),
              PrimaryButton(
                label: 'Buy Now',
                onPressed: () => _addToCart(product, details, buyNow: true),
              ),
            ],
          )
        : Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  label: 'Add to Cart',
                  icon: AppIcons.cartLine,
                  onPressed: () => _addToCart(product, details),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryButton(
                  label: 'Buy Now',
                  onPressed: () => _addToCart(product, details, buyNow: true),
                ),
              ),
            ],
          );

    final gallerySection = Column(
      children: [
        SizedBox(
          width: double.infinity,
          height: maxGalleryHeight,
          child: Stack(
              children: [
                Positioned.fill(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: PageView.builder(
                      controller: _pageController,
                      scrollDirection: Axis.vertical,
                      itemCount: product.images.length,
                      onPageChanged: vm.setImageIndex,
                      itemBuilder: (context, idx) {
                        final image = HopkidImage(
                          imageUrl: product.images[idx],
                          fit: BoxFit.cover,
                        );
                        if (idx == 0) {
                          return Hero(
                            tag: 'product-image-${product.id}',
                            child: image,
                          );
                        }
                        return image;
                      },
                    ),
                  ),
                ),
                if (product.images.length > 1)
                  Positioned(
                    right: 12,
                    top: 0,
                    bottom: 0,
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: 8,
                          horizontal: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(product.images.length, (idx) {
                            final active = idx == details.currentImageIndex;
                            return GestureDetector(
                              onTap: () {
                                vm.setImageIndex(idx);
                                _pageController.animateToPage(
                                  idx,
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOut,
                                );
                              },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                margin: const EdgeInsets.symmetric(vertical: 3),
                                width: 6,
                                height: active ? 20 : 6,
                                decoration: BoxDecoration(
                                  color: active
                                      ? Colors.white
                                      : Colors.white.withValues(alpha: 0.5),
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ),
        if (product.images.length > 1 && isWide) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              shrinkWrap: true,
              itemCount: product.images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, idx) {
                final active = idx == details.currentImageIndex;
                return GestureDetector(
                  onTap: () {
                    vm.setImageIndex(idx);
                    _pageController.animateToPage(
                      idx,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                    );
                  },
                  child: Container(
                    width: 66,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: active
                            ? AppColors.primaryPurple
                            : AppColors.border,
                        width: active ? 2 : 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: HopkidImage(
                        imageUrl: product.images[idx],
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );

    final infoSection = Container(
      width: double.infinity,
      padding: EdgeInsets.all(isWide ? 22 : 18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryPurple.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (product.discountLabel != null)
                DiscountBadge(label: product.discountLabel!)
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.lightPurple,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'IN STOCK',
                    style: TextStyle(
                      color: AppColors.primaryPurple,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const Spacer(),
              RatingWidget(
                rating: product.rating,
                reviewCount: product.reviewCount,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            product.name,
            style: TextStyle(
              fontFamily: HopkidTypography.brandFont,
              fontSize: isWide ? 24 : 21,
              fontWeight: FontWeight.w700,
              color: AppColors.primaryText,
              height: 1.22,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              PriceWidget(
                price: product.price,
                originalPrice: product.originalPrice,
                fontSize: isWide ? 24 : 22,
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 2),
                child: Text(
                  'Inclusive of all taxes',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.border),
          const Text(
            'Select Size',
            style: TextStyle(
              fontFamily: HopkidTypography.brandFont,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          SizeSelector(
            sizes: product.sizes,
            selectedSize: details.selectedSize,
            onSelected: vm.selectSize,
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Quantity',
                style: TextStyle(
                  fontFamily: HopkidTypography.brandFont,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primaryText,
                ),
              ),
              QuantitySelector(
                quantity: details.quantity,
                onDecrement: vm.decrementQuantity,
                onIncrement: vm.incrementQuantity,
              ),
            ],
          ),
          const Divider(height: 28, color: AppColors.border),
          const Text(
            'Product Details',
            style: TextStyle(
              fontFamily: HopkidTypography.brandFont,
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: AppColors.primaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            product.description,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.55,
              color: AppColors.secondaryText,
            ),
          ),
          if (isWide) ...[
            const SizedBox(height: 24),
            actionButtons,
          ],
        ],
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      appBar: HopkidAppBar(
        title: 'Product Details',
        actions: [
          IconButton(
            icon: Icon(
              isWishlisted ? AppIcons.heartFill : AppIcons.heartLine,
              color: isWishlisted ? AppColors.error : AppColors.primaryText,
            ),
            onPressed: () => ref
                .read(wishlistViewModelProvider.notifier)
                .toggleWishlist(product),
          ),
          IconButton(
            icon: const Icon(AppIcons.share),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Sharing ${product.name}')),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: isWide
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: actionButtons,
              ),
            ),
      body: SafeArea(
        bottom: isWide,
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(vertical: isWide ? 24 : 14),
          child: ResponsiveContainer(
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: gallerySection),
                      const SizedBox(width: 28),
                      Expanded(flex: 6, child: infoSection),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      gallerySection,
                      const SizedBox(height: 16),
                      infoSection,
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}
