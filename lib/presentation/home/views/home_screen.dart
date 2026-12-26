import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/app_icons.dart';
import '../../../core/responsive/responsive.dart';
import '../../../core/services/providers.dart';
import '../../../core/theme/hopkid_typography.dart';
import '../../../core/widgets/product_card.dart';
import '../../../core/widgets/responsive_container.dart';
import '../../../core/widgets/search_bar_widget.dart';
import '../../../core/widgets/state_widgets.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/product.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../wishlist/viewmodels/wishlist_viewmodel.dart';
import '../viewmodels/home_viewmodel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _RemoteBannerItem {
  final String badge;
  final String title;
  final String cta;
  final bool showCta;
  final String? imageUrl;
  final String assetFallback;
  final String? linkUrl;

  const _RemoteBannerItem({
    required this.badge,
    required this.title,
    required this.cta,
    this.showCta = true,
    this.imageUrl,
    this.assetFallback = 'assets/images/banners/home_banner_kids.jpg',
    this.linkUrl,
  });
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final PageController _bannerController = PageController();
  Timer? _autoSlideTimer;
  int _bannerIndex = 0;
  List<_RemoteBannerItem> _remoteBanners = const [];

  int get _activeBannerCount => _remoteBanners.isNotEmpty ? _remoteBanners.length : 3;

  Future<void> _loadAppBanners() async {
    final client = ref.read(apiClientProvider);
    if (!client.isConfigured) return;
    try {
      final res = await client.get<dynamic>(
        '/storefront/banners',
        queryParameters: {'channel': 'APP', 'placement': 'HOME_HERO'},
      );
      final raw = res.data;
      final list = (raw is Map && raw['data'] is List)
          ? raw['data'] as List
          : (raw is List ? raw : const []);
      final parsed = <_RemoteBannerItem>[];
      for (final entry in list) {
        if (entry is! Map) continue;
        final m = Map<String, dynamic>.from(entry);
        final rawImg = (m['mobileImageUrl'] ?? m['tabletImageUrl'] ?? m['imageUrl'] ?? m['desktopImageUrl'])?.toString().trim();
        final uri = Uri.tryParse(AppConstants.apiBaseUrl);
        final origin = (uri != null && uri.hasScheme)
            ? '${uri.scheme}://${uri.authority}'
            : AppConstants.apiBaseUrl;
        final resolvedImg = (rawImg != null && rawImg.isNotEmpty)
            ? (rawImg.startsWith('http') ? rawImg : '$origin$rawImg')
            : null;
        final ctaText = m['ctaText']?.toString().trim() ?? '';
        final showPrimary = m['showPrimaryCta'] == true && ctaText.isNotEmpty;
        parsed.add(
          _RemoteBannerItem(
            badge: (m['subtitle']?.toString().trim().isNotEmpty == true)
                ? m['subtitle'].toString().trim()
                : 'Featured',
            title: m['title']?.toString().trim() ?? 'New Collection',
            cta: ctaText,
            showCta: showPrimary,
            imageUrl: resolvedImg,
            linkUrl: m['linkUrl']?.toString().trim(),
          ),
        );
      }
      if (mounted && parsed.isNotEmpty) {
        setState(() {
          _remoteBanners = parsed;
          _bannerIndex = 0;
        });
      }
    } catch (_) {
      // Keep graceful fallback banner slides when offline or unconfigured
    }
  }

  @override
  void initState() {
    super.initState();
    Future.microtask(_loadAppBanners);
    _autoSlideTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      final count = _activeBannerCount;
      if (count <= 1) return;
      final next = (_bannerIndex + 1) % count;
      _bannerController.animateToPage(
        next,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _searchController.dispose();
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final homeAsync = ref.watch(homeViewModelProvider);
    final cartCount = ref.watch(cartViewModelProvider).totalCount;
    final wishlist = ref.watch(wishlistViewModelProvider);
    final isTablet = Responsive.isTablet(context);

    return Scaffold(
      backgroundColor: AppColors.lightBackground,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primaryPurple,
          onRefresh: () => ref.read(homeViewModelProvider.notifier).refresh(),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 24),
            child: ResponsiveContainer(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  // 1. Header
                  _HomeHeader(
                    cartCount: cartCount,
                    onNotificationsTap: () => context.push('/offers'),
                    onCartTap: () => context.go('/cart'),
                  ),
                  const SizedBox(height: 10),

                  // 2. Search Bar
                  SearchBarWidget(
                    controller: _searchController,
                    onChanged: (q) =>
                        ref.read(homeViewModelProvider.notifier).search(q),
                  ),
                  const SizedBox(height: 16),

                  // 3. Promotional Banner Carousel
                  _HomeBannerCarousel(
                    controller: _bannerController,
                    currentIndex: _bannerIndex,
                    bannerCount: _activeBannerCount,
                    remoteBanners: _remoteBanners,
                    height: isTablet ? 230 : 186,
                    onPageChanged: (idx) => setState(() => _bannerIndex = idx),
                    onTapBanner: (idx) {
                      if (_remoteBanners.isNotEmpty) {
                        final link = _remoteBanners[idx % _remoteBanners.length].linkUrl;
                        if (link != null && link.startsWith('/')) {
                          context.push(link);
                          return;
                        }
                      }
                      context.push(idx == 1 ? '/offers' : '/products?category=boys');
                    },
                  ),
                  const SizedBox(height: 20),

                  // Body from HomeViewModel (real API data)
                  homeAsync.when(
                    loading: () => const LoadingWidget(),
                    error: (err, _) => HopkidErrorWidget(
                      message: err.toString(),
                      onRetry: () =>
                          ref.read(homeViewModelProvider.notifier).refresh(),
                    ),
                    data: (homeData) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // 4. Category Section (up to 6 pastel cards)
                          _CategorySection(
                            categories: homeData.shortcuts,
                            onSeeAll: () => context.go('/categories'),
                            onSelectCategory: (cat) => context.push(
                              '/products?category=${Uri.encodeComponent(cat.id)}&title=${Uri.encodeComponent(cat.name)}',
                            ),
                          ),
                          const SizedBox(height: 18),

                          // 5. Service Benefits Strip
                          const _ServiceBenefitsStrip(),
                          const SizedBox(height: 18),

                          // 6. Promotional Collection Cards
                          _PromotionalCollectionsSection(
                            isWide: isTablet,
                            onNewCollectionTap: () =>
                                context.push('/products?category=boys'),
                            onTopBrandsTap: () => context.push('/offers'),
                          ),
                          const SizedBox(height: 22),

                          // 7. New Arrivals Section
                          _NewArrivalsSection(
                            products: homeData.trendingProducts,
                            wishlist: wishlist,
                            isTablet: isTablet,
                            onViewAll: () => context.push('/products?category=all&title=New%20Arrivals'),
                            onTapProduct: (p) => context.push('/product/${p.id}'),
                            onToggleWishlist: (p) => ref
                                .read(wishlistViewModelProvider.notifier)
                                .toggleWishlist(p),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final int cartCount;
  final VoidCallback onNotificationsTap;
  final VoidCallback onCartTap;

  const _HomeHeader({
    required this.cartCount,
    required this.onNotificationsTap,
    required this.onCartTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRect(
          child: Align(
            alignment: Alignment.center,
            heightFactor: 0.44,
            child: Image.asset(
              'assets/images/hopkid_logo.png',
              height: 108,
              fit: BoxFit.contain,
            ),
          ),
        ),
        const Spacer(),
        Stack(
          children: [
            IconButton(
              onPressed: onNotificationsTap,
              icon: const Icon(AppIcons.notification),
              color: AppColors.primaryText,
              tooltip: 'Offers & Notifications',
            ),
            Positioned(
              right: 11,
              top: 11,
              child: Container(
                height: 7,
                width: 7,
                decoration: const BoxDecoration(
                  color: AppColors.error,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
        Stack(
          children: [
            IconButton(
              onPressed: onCartTap,
              icon: const Icon(AppIcons.cartLine),
              color: AppColors.primaryText,
              tooltip: 'Cart',
            ),
            if (cartCount > 0)
              Positioned(
                right: 6,
                top: 6,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: AppColors.primaryPurple,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    cartCount > 9 ? '9+' : '$cartCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HomeBannerCarousel extends StatelessWidget {
  final PageController controller;
  final int currentIndex;
  final int bannerCount;
  final double height;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onTapBanner;
  final List<_RemoteBannerItem> remoteBanners;

  const _HomeBannerCarousel({
    required this.controller,
    required this.currentIndex,
    required this.bannerCount,
    required this.height,
    required this.onPageChanged,
    required this.onTapBanner,
    this.remoteBanners = const [],
  });

  static const _slides = [
    _RemoteBannerItem(
      badge: 'Up to 40% OFF',
      title: 'New Kids Collection',
      cta: 'Shop Now',
      assetFallback: 'assets/images/banners/home_banner_kids.jpg',
    ),
    _RemoteBannerItem(
      badge: 'Limited Offers',
      title: 'Top Brands & Deals',
      cta: 'Explore Offers',
      assetFallback: 'assets/images/banners/offers_banner.jpg',
    ),
    _RemoteBannerItem(
      badge: 'Fresh Arrivals',
      title: 'Everyday Baby Care',
      cta: 'Shop Now',
      assetFallback: 'assets/images/banners/home_banner_kids.jpg',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final activeSlides = remoteBanners.isNotEmpty ? remoteBanners : _slides;
    return SizedBox(
      height: height,
      child: Stack(
        children: [
          PageView.builder(
            controller: controller,
            itemCount: bannerCount,
            onPageChanged: onPageChanged,
            itemBuilder: (context, idx) {
              final slide = activeSlides[idx % activeSlides.length];
              return GestureDetector(
                onTap: () => onTapBanner(idx),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 26),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: idx == 1
                          ? [const Color(0xFFFFF4E6), AppColors.pink]
                          : [AppColors.lightPurple, const Color(0xFFE6F7F2)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: Text(
                                slide.badge,
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primaryPurple,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              slide.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: HopkidTypography.brandFont,
                                fontSize: 18,
                                height: 1.18,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryText,
                              ),
                            ),
                            if (slide.showCta && slide.cta.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              ElevatedButton(
                                onPressed: () => onTapBanner(idx),
                                style: ElevatedButton.styleFrom(
                                  minimumSize: const Size(106, 34),
                                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                ),
                                child: Text(
                                  slide.cta,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: (slide.imageUrl != null && slide.imageUrl!.isNotEmpty)
                              ? Image.network(
                                  slide.imageUrl!,
                                  fit: BoxFit.cover,
                                  height: double.infinity,
                                  errorBuilder: (_, __, ___) => Image.asset(
                                    slide.assetFallback,
                                    fit: BoxFit.cover,
                                    height: double.infinity,
                                  ),
                                )
                              : Image.asset(
                                  slide.assetFallback,
                                  fit: BoxFit.cover,
                                  height: double.infinity,
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(bannerCount, (i) {
                final active = i == currentIndex;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: active ? 20 : 6,
                  decoration: BoxDecoration(
                    color: active
                        ? AppColors.primaryPurple
                        : Colors.white.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(99),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final List<Category> categories;
  final VoidCallback onSeeAll;
  final ValueChanged<Category> onSelectCategory;

  const _CategorySection({
    required this.categories,
    required this.onSeeAll,
    required this.onSelectCategory,
  });

  static const _pastelPalette = [
    Color(0xFFEBF7F4),
    Color(0xFFFFF2EB),
    Color(0xFFF0F4FF),
    Color(0xFFFFF0F5),
    Color(0xFFF3F8EB),
    Color(0xFFF7F2FF),
  ];

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Shop by Category',
              style: TextStyle(
                fontFamily: HopkidTypography.brandFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            TextButton(
              onPressed: onSeeAll,
              child: const Text(
                'See All',
                style: TextStyle(
                  color: AppColors.primaryPurple,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final cat = categories[idx];
              final bg = _pastelPalette[idx % _pastelPalette.length];
              return InkWell(
                onTap: () => onSelectCategory(cat),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 82,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.border.withValues(alpha: 0.7),
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (cat.imageUrl != null && cat.imageUrl!.trim().isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: CachedNetworkImage(
                            imageUrl: cat.imageUrl!.trim(),
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                            placeholder: (_, _) => Icon(
                              AppIcons.forCategory(cat.iconName),
                              color: AppColors.primaryPurple.withValues(alpha: 0.35),
                              size: 24,
                            ),
                            errorWidget: (_, _, _) => Icon(
                              AppIcons.forCategory(cat.iconName),
                              color: AppColors.primaryPurple,
                              size: 26,
                            ),
                          ),
                        )
                      else
                        Icon(
                          AppIcons.forCategory(cat.iconName),
                          color: AppColors.primaryPurple,
                          size: 26,
                        ),
                      const SizedBox(height: 6),
                      Text(
                        cat.name,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10.5,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _ServiceBenefitsStrip extends StatelessWidget {
  const _ServiceBenefitsStrip();

  static const _items = [
    (icon: AppIcons.shipping, label: 'Fast\nDelivery'),
    (icon: AppIcons.shield, label: 'Secure\nPayments'),
    (icon: AppIcons.returns, label: 'Easy\nReturns'),
    (icon: AppIcons.award, label: 'Genuine\nBrands'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          return Expanded(
            child: Container(
              decoration: i == 0
                  ? null
                  : const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppColors.border, width: 1),
                      ),
                    ),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, size: 20, color: AppColors.primaryPurple),
                  const SizedBox(height: 5),
                  Text(
                    item.label,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: const TextStyle(
                      fontSize: 10,
                      height: 1.15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryText,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _PromotionalCollectionsSection extends StatelessWidget {
  final bool isWide;
  final VoidCallback onNewCollectionTap;
  final VoidCallback onTopBrandsTap;

  const _PromotionalCollectionsSection({
    required this.isWide,
    required this.onNewCollectionTap,
    required this.onTopBrandsTap,
  });

  @override
  Widget build(BuildContext context) {
    final bannerHeight = isWide ? 138.0 : 112.0;
    return Row(
      children: [
        Expanded(
          child: PromotionalCollectionBanner(
            height: bannerHeight,
            background: const Color(0xFFE7F6F1),
            title: 'New Kids\nCollection',
            badge: 'Up to 40% OFF',
            ctaLabel: 'Shop Now',
            imageAsset: 'assets/images/banners/home_banner_kids.jpg',
            accentColor: AppColors.primaryPurple,
            onTap: onNewCollectionTap,
          ),
        ),
        SizedBox(width: isWide ? 12 : 8),
        Expanded(
          child: PromotionalCollectionBanner(
            height: bannerHeight,
            background: const Color(0xFFFDECF1),
            title: 'Top Brands\nfor Kids',
            brandsText: 'Ruff · UCB\nU.S. Polo & More',
            imageAsset: 'assets/images/banners/offers_banner.jpg',
            accentColor: const Color(0xFFBE185D),
            onTap: onTopBrandsTap,
          ),
        ),
      ],
    );
  }
}

class PromotionalCollectionBanner extends StatelessWidget {
  final double height;
  final Color background;
  final String title;
  final String? badge;
  final String? ctaLabel;
  final String? brandsText;
  final String imageAsset;
  final Color accentColor;
  final VoidCallback onTap;

  const PromotionalCollectionBanner({
    super.key,
    required this.height,
    required this.background,
    required this.title,
    this.badge,
    this.ctaLabel,
    this.brandsText,
    required this.imageAsset,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.border.withValues(alpha: 0.6),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Row(
            children: [
              Expanded(
                flex: 6,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: HopkidTypography.brandFont,
                          fontSize: 13.5,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
                      if (badge != null) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: accentColor,
                            ),
                          ),
                        ),
                      ],
                      if (brandsText != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          brandsText!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9.5,
                            height: 1.25,
                            fontWeight: FontWeight.w700,
                            color: accentColor,
                          ),
                        ),
                      ],
                      if (ctaLabel != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                ctaLabel!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: accentColor,
                                ),
                              ),
                            ),
                            Icon(
                              AppIcons.chevronRight,
                              size: 13,
                              color: accentColor,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Expanded(
                flex: 4,
                child: SizedBox.expand(
                  child: Image.asset(
                    imageAsset,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewArrivalsSection extends StatelessWidget {
  final List<Product> products;
  final List<Product> wishlist;
  final bool isTablet;
  final VoidCallback onViewAll;
  final ValueChanged<Product> onTapProduct;
  final ValueChanged<Product> onToggleWishlist;

  const _NewArrivalsSection({
    required this.products,
    required this.wishlist,
    required this.isTablet,
    required this.onViewAll,
    required this.onTapProduct,
    required this.onToggleWishlist,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'New Arrivals',
              style: TextStyle(
                fontFamily: HopkidTypography.brandFont,
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.primaryText,
              ),
            ),
            TextButton(
              onPressed: onViewAll,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'View All',
                    style: TextStyle(
                      color: AppColors.primaryPurple,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 2),
                  Icon(
                    AppIcons.chevronRight,
                    size: 16,
                    color: AppColors.primaryPurple,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (products.isEmpty)
          const EmptyStateWidget(
            icon: AppIcons.search,
            title: 'No matching products',
            subtitle: 'Try searching for Dino, Hoodie, or Dress.',
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.maxWidth;
              const spacing = 8.0;
              final visibleCount = isTablet ? 4.4 : 2.45;
              final cardWidth =
                  (width - spacing * (visibleCount - 1)) / visibleCount;
              final cardHeight = cardWidth + 68;
              return SizedBox(
                height: cardHeight,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: products.length,
                  separatorBuilder: (_, _) => const SizedBox(width: spacing),
                  itemBuilder: (context, idx) {
                    final product = products[idx];
                    final isFav = wishlist.any((p) => p.id == product.id);
                    return SizedBox(
                      width: cardWidth,
                      child: ProductCard(
                        product: product,
                        isWishlisted: isFav,
                        onTap: () => onTapProduct(product),
                        onToggleWishlist: () => onToggleWishlist(product),
                      ),
                    );
                  },
                ),
              );
            },
          ),
      ],
    );
  }
}
