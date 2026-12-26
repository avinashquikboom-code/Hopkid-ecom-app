import '../../../core/constants/app_constants.dart';
import '../../../core/errors/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../domain/entities/category.dart';
import '../../../domain/entities/coupon.dart';
import '../../../domain/entities/order_entity.dart';
import '../../../domain/entities/product.dart';
import '../../../domain/entities/user_profile.dart';
import '../../../domain/repositories/shop_repository.dart';
import '../datasources/remote/hopkid_demo_data.dart';

class ShopRepositoryImpl implements ShopRepository {
  final ApiClient _apiClient;
  final List<OrderEntity> _orders = List<OrderEntity>.from(
    HopkidDemoData.initialOrders,
  );

  ShopRepositoryImpl(this._apiClient);

  static const _categoryPalette = [
    0xFFEBF7F4,
    0xFFFFF4E6,
    0xFFEEF2FF,
    0xFFFDF2F8,
    0xFFECFDF5,
    0xFFFEF3C7,
  ];

  static String _iconForCategoryName(String name) {
    final n = name.toLowerCase();
    if (n.contains('toy') || n.contains('game')) return 'toys';
    if (n.contains('shoe') || n.contains('foot')) return 'shoes';
    if (n.contains('dress') || n.contains('frock') || n.contains('girl')) return 'dress';
    if (n.contains('baby') || n.contains('infant') || n.contains('newborn')) return 'baby';
    if (n.contains('acc') || n.contains('bag') || n.contains('cap')) return 'accessories';
    return 'shirt';
  }

  @override
  Future<List<Category>> getCategories() async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>(
          '/storefront/categories',
          queryParameters: {'channel': 'ECOM_APP'},
        );
        final raw = res.data;
        final list = (raw is Map && raw['data'] is List) ? raw['data'] as List : (raw is List ? raw : []);
        if (list.isNotEmpty) {
          return list.asMap().entries.map((entry) {
            final idx = entry.key;
            final m = Map<String, dynamic>.from(entry.value as Map);
            final name = m['name']?.toString() ?? '';
            final rawImg = (m['imageUrl'] ?? m['image_url'] ?? m['iconUrl'])?.toString().trim();
            final uri = Uri.tryParse(AppConstants.apiBaseUrl);
            final origin = (uri != null && uri.hasScheme)
                ? '${uri.scheme}://${uri.authority}'
                : AppConstants.apiBaseUrl;
            final resolvedImg = (rawImg != null && rawImg.isNotEmpty)
                ? (rawImg.startsWith('http') ? rawImg : '$origin$rawImg')
                : null;
            return Category(
              id: m['id']?.toString() ?? '',
              name: name,
              iconName: _iconForCategoryName(name),
              bgColorHex: _categoryPalette[idx % _categoryPalette.length],
              imageUrl: resolvedImg,
            );
          }).toList();
        }
      } catch (_) {}
    }
    return HopkidDemoData.categories;
  }

  @override
  Future<List<Product>> getProducts({
    String? categoryId,
    String? subCategory,
    String? query,
    String? sortBy,
    int page = 1,
    int limit = 20,
  }) async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>(
          '/storefront/products',
          queryParameters: {
            'channel': 'ECOM_APP',
            if (categoryId != null &&
                categoryId.isNotEmpty &&
                categoryId.toLowerCase() != 'all')
              'categoryId': categoryId,
            'search': ?query,
            'page': page,
            'limit': limit,
          },
        );
        final raw = res.data;
        final list = (raw is Map && raw['data'] is List) ? raw['data'] as List : (raw is List ? raw : []);
        if (list.isNotEmpty) {
          return list.map((p) {
            final m = Map<String, dynamic>.from(p as Map);
            final imgs = (m['images'] is List && (m['images'] as List).isNotEmpty)
                ? (m['images'] as List).map((e) => e.toString()).toList()
                : <String>['assets/images/products/dino_tshirt.jpg'];
            final price = double.tryParse(m['basePrice']?.toString() ?? '') ?? 0;
            final mrp = double.tryParse(m['mrp']?.toString() ?? '') ?? price;
            final variants = m['variants'] is List ? m['variants'] as List : const [];
            final defaultVariantId = variants.isNotEmpty && variants.first is Map
                ? (variants.first as Map)['id']?.toString()
                : null;
            return Product(
              id: m['id']?.toString() ?? '',
              name: m['name']?.toString() ?? '',
              categoryId: m['categoryId']?.toString() ?? '',
              subCategory: (m['category'] is Map ? m['category']['name']?.toString() : null) ?? 'Kids',
              description: m['description']?.toString() ?? '',
              price: price,
              originalPrice: mrp,
              images: imgs,
              sizes: const ['2-3Y', '4-5Y', '6-7Y'],
              rating: 4.8,
              reviewCount: 12,
              stockCount: 25,
              defaultVariantId: defaultVariantId,
            );
          }).toList();
        }
      } catch (_) {}
    }

    var list = List<Product>.from(HopkidDemoData.products);
    if (categoryId != null && categoryId.isNotEmpty && categoryId != 'all') {
      list = list.where((p) => p.categoryId == categoryId).toList();
    }
    if (subCategory != null && subCategory.isNotEmpty && subCategory != 'All') {
      list = list.where((p) => p.subCategory == subCategory).toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim().toLowerCase();
      list = list.where((p) => p.name.toLowerCase().contains(q)).toList();
    }
    if (sortBy == 'price_asc') {
      list.sort((a, b) => a.price.compareTo(b.price));
    } else if (sortBy == 'price_desc') {
      list.sort((a, b) => b.price.compareTo(a.price));
    } else if (sortBy == 'rating') {
      list.sort((a, b) => b.rating.compareTo(a.rating));
    }
    return list;
  }

  @override
  Future<Product> getProductById(String id) async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>(
          '/storefront/products/$id',
          queryParameters: {'channel': 'ECOM_APP'},
        );
        final raw = res.data;
        final m = (raw is Map && raw['data'] is Map)
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : (raw is Map ? Map<String, dynamic>.from(raw) : null);
        if (m != null && m['id'] != null) {
          final imgs = (m['images'] is List && (m['images'] as List).isNotEmpty)
              ? (m['images'] as List).map((e) => e.toString()).toList()
              : <String>['assets/images/products/dino_tshirt.jpg'];
          final price = double.tryParse(m['basePrice']?.toString() ?? '') ?? 0;
          final mrp = double.tryParse(m['mrp']?.toString() ?? '') ?? price;
          final variants = m['variants'] is List ? m['variants'] as List : const [];
          final sizes = variants
              .whereType<Map>()
              .map((v) => v['size']?.toString() ?? '')
              .where((s) => s.isNotEmpty)
              .toSet()
              .toList();
          final defaultVariantId = variants.isNotEmpty && variants.first is Map
              ? (variants.first as Map)['id']?.toString()
              : null;
          return Product(
            id: m['id']?.toString() ?? id,
            name: m['name']?.toString() ?? '',
            categoryId: m['categoryId']?.toString() ?? '',
            subCategory: (m['category'] is Map ? m['category']['name']?.toString() : null) ?? 'Kids',
            description: m['description']?.toString() ?? '',
            price: price,
            originalPrice: mrp,
            images: imgs,
            sizes: sizes.isNotEmpty ? sizes : const ['2-3Y', '4-5Y', '6-7Y'],
            rating: double.tryParse(m['rating']?.toString() ?? '') ?? 4.8,
            reviewCount: int.tryParse(m['reviewCount']?.toString() ?? '') ?? 12,
            stockCount: int.tryParse(m['stockCount']?.toString() ?? '') ?? 25,
            defaultVariantId: defaultVariantId,
          );
        }
      } catch (_) {}
    }
    return HopkidDemoData.products.firstWhere(
      (p) => p.id == id,
      orElse: () => HopkidDemoData.products.first,
    );
  }

  @override
  Future<List<Coupon>> getCoupons() async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>('/ecommerce/coupons');
        final raw = res.data;
        final list = (raw is Map && raw['data'] is List)
            ? raw['data'] as List
            : (raw is List ? raw : const []);
        if (list.isNotEmpty) {
          return list
              .whereType<Map>()
              .map((entry) {
                final m = Map<String, dynamic>.from(entry);
                final type = (m['type'] ?? '').toString().toUpperCase();
                final value =
                    double.tryParse(m['discountValue']?.toString() ?? '') ?? 0;
                final isFixed = type == 'FIXED';
                final maxDisc =
                    double.tryParse(m['maxDiscountAmount']?.toString() ?? '');
                final minOrder =
                    double.tryParse(m['minOrderAmount']?.toString() ?? '') ?? 0;
                final endsAtRaw = m['endsAt']?.toString();
                final expiry = (endsAtRaw != null && endsAtRaw.isNotEmpty)
                    ? 'Valid till ${endsAtRaw.split('T').first}'
                    : 'Limited time offer';
                return Coupon(
                  code: m['code']?.toString() ?? '',
                  title: m['name']?.toString() ??
                      m['code']?.toString() ??
                      'Special Offer',
                  description: m['description']?.toString().trim().isNotEmpty ==
                          true
                      ? m['description'].toString().trim()
                      : (isFixed
                          ? 'Flat ₹${value.toInt()} OFF'
                          : 'Get ${value.toInt()}% OFF'),
                  discountPercent: isFixed ? 0 : value,
                  maxDiscount: isFixed ? value : maxDisc,
                  minOrderAmount: minOrder,
                  expiryDate: expiry,
                  fixedBenefitAmount: isFixed ? value : null,
                );
              })
              .where((c) => c.code.isNotEmpty)
              .toList();
        }
      } catch (_) {}
    }
    return HopkidDemoData.coupons;
  }

  @override
  Future<Coupon> verifyHopKidGiftCoupon({
    String? code,
    String? token,
    String? guardianMobile,
  }) async {
    final res = await _apiClient.post<dynamic>(
      '/hopkid/coupons/verify',
      data: {
        if (code != null && code.trim().isNotEmpty) 'code': code.trim().toUpperCase(),
        if (token != null && token.trim().isNotEmpty) 'token': token.trim(),
        if (guardianMobile != null && guardianMobile.trim().isNotEmpty)
          'guardianMobile': guardianMobile.trim(),
      },
    );
    final raw = res.data;
    final payload = (raw is Map && raw['data'] is Map)
        ? raw['data'] as Map
        : (raw is Map ? raw : <String, dynamic>{});
    final benefit = (payload['benefitAmount'] as num?)?.toDouble() ?? 1000;
    return Coupon(
      code: payload['code']?.toString() ?? (code ?? 'HOPKID-GIFT'),
      title: payload['name']?.toString() ?? 'HopKid ₹1,000 Gift Coupon',
      description: 'Flat ₹${benefit.toInt()} HopKid Reward',
      discountPercent: 0,
      maxDiscount: benefit,
      minOrderAmount: 0,
      expiryDate: payload['expiryDate']?.toString() ?? '',
      isGiftCoupon: true,
      fixedBenefitAmount: benefit,
      giftPublicId: payload['publicId']?.toString(),
    );
  }

  @override
  Future<void> redeemHopKidGiftCoupon({
    required String code,
    required String orderId,
    required double orderSubtotal,
  }) async {
    await _apiClient.post<dynamic>(
      '/hopkid/coupons/redeem/shopping',
      data: {
        'code': code.trim().toUpperCase(),
        'orderId': orderId,
        'orderSubtotal': orderSubtotal,
        'orderConfirmed': true,
      },
    );
  }

  OrderEntity _mapOrder(Map<String, dynamic> o) {
    final rawStatus = (o['status']?.toString() ?? 'PENDING').toUpperCase();
    final mappedStatus = rawStatus == 'DELIVERED'
        ? OrderStatus.delivered
        : (rawStatus == 'SHIPPED' || rawStatus == 'OUT_FOR_DELIVERY')
            ? OrderStatus.shipped
            : OrderStatus.processing;
    final items = (o['items'] is List) ? o['items'] as List : const [];
    final firstItem = items.isNotEmpty && items.first is Map ? items.first as Map : const {};
    final totalQty = items.fold<int>(
      0,
      (sum, it) => sum + ((it is Map ? (it['quantity'] as num?)?.toInt() : null) ?? 1),
    );
    return OrderEntity(
      id: o['orderNumber']?.toString() ?? o['id']?.toString() ?? '#HPK',
      productName: firstItem['productName']?.toString() ?? 'Hopkid Order',
      productImage: 'assets/images/products/dino_tshirt.jpg',
      price: double.tryParse(o['grandTotal']?.toString() ?? '') ?? 0,
      quantity: totalQty > 0 ? totalQty : 1,
      status: mappedStatus,
      orderDate: o['createdAt']?.toString().split('T').first ?? '',
      trackingSteps: [
        const TrackingStep(
          title: 'Order Placed',
          date: 'Confirmed',
          time: '',
          isCompleted: true,
          isCurrent: false,
        ),
        TrackingStep(
          title: rawStatus,
          date: 'Current',
          time: '',
          isCompleted: true,
          isCurrent: true,
        ),
      ],
    );
  }

  @override
  Future<List<OrderEntity>> getOrders({OrderStatus? filter}) async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>('/orders');
        final raw = res.data;
        final list = (raw is Map && raw['data'] is List) ? raw['data'] as List : (raw is List ? raw : []);
        final mapped = list.whereType<Map>().map((e) => _mapOrder(Map<String, dynamic>.from(e))).toList();
        if (filter == null) return mapped;
        return mapped.where((o) => o.status == filter).toList();
      } catch (_) {}
    }
    if (filter == null) return List.unmodifiable(_orders);
    return _orders.where((o) => o.status == filter).toList();
  }

  @override
  Future<OrderEntity> getOrderTracking(String orderId) async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>('/orders/$orderId');
        final raw = res.data;
        final payload = (raw is Map && raw['data'] is Map)
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : (raw is Map ? Map<String, dynamic>.from(raw) : null);
        if (payload != null && payload['id'] != null) {
          return _mapOrder(payload);
        }
      } catch (_) {}
    }
    final orders = await getOrders();
    return orders.firstWhere(
      (o) => o.id == orderId,
      orElse: () => orders.isNotEmpty ? orders.first : _orders.first,
    );
  }

  @override
  Future<OrderEntity> placeOrder({
    required double totalAmount,
    required String address,
    required String paymentMethod,
    required String deliveryOption,
    required String primaryProductName,
    required String primaryProductImage,
    required int totalQuantity,
    List<Map<String, dynamic>>? items,
    String? couponCode,
    String? shippingName,
    String? shippingPhone,
    String? idempotencyKey,
  }) async {
    if (_apiClient.isConfigured) {
      final normMethod = paymentMethod.trim().toUpperCase();
      final isCod = normMethod == 'COD' || normMethod == 'CASH ON DELIVERY';
      final pinMatch = RegExp(r'\b(\d{6})\b').firstMatch(address);
      final postalCode = pinMatch?.group(1) ?? '400001';
      final cleanLine1 = address.trim().isNotEmpty ? address.trim() : 'Delivery Address';
      final parts = cleanLine1.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
      final inferredCity = parts.length >= 2
          ? parts.last.replaceAll(RegExp(r'[-–]?\s*\d{6}'), '').trim()
          : 'Mumbai';
      final city = inferredCity.isNotEmpty ? inferredCity : 'Mumbai';
      final phoneDigits = (shippingPhone ?? '').replaceAll(RegExp(r'\D'), '');
      final validPhone = phoneDigits.length >= 10
          ? phoneDigits.substring(phoneDigits.length - 10)
          : '';
      if (validPhone.length != 10) {
        throw const ValidationFailure(
          'Please add a valid 10-digit mobile number in your profile or delivery address before placing an order.',
        );
      }
      final fullName = (shippingName ?? '').trim().isNotEmpty ? shippingName!.trim() : 'Customer';

      final res = await _apiClient.post<dynamic>(
        '/orders',
        data: {
          'channel': 'ECOM_APP',
          'idempotencyKey': idempotencyKey ?? 'app-${DateTime.now().millisecondsSinceEpoch}',
          if (items != null && items.isNotEmpty) 'items': items,
          if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
          'deliveryMethod': deliveryOption.trim().toLowerCase(),
          'shippingAddress': {
            'fullName': fullName,
            'phone': validPhone,
            'line1': cleanLine1,
            'city': city,
            'state': 'Maharashtra',
            'postalCode': postalCode,
          },
          'paymentMethod': isCod ? 'COD' : 'ONLINE',
          'notes': 'Delivery option: $deliveryOption · Method: $paymentMethod',
        },
      );
      final raw = res.data;
      final created = (raw is Map && raw['data'] is Map)
          ? Map<String, dynamic>.from(raw['data'] as Map)
          : null;
      if (created != null) {
        return _mapOrder(created);
      }
      throw const ServerFailure('Order could not be confirmed by the server. Please try again.');
    }

    final newOrder = OrderEntity(
      id: '#HPK2469',
      productName: primaryProductName,
      productImage: primaryProductImage,
      price: totalAmount,
      quantity: totalQuantity,
      status: OrderStatus.processing,
      orderDate: 'Nov 26, 2026',
      trackingSteps: const [
        TrackingStep(
          title: 'Order Placed',
          date: 'Nov 26, 2026',
          time: 'Just now',
          isCompleted: true,
          isCurrent: false,
        ),
        TrackingStep(
          title: 'Processing',
          date: 'Nov 26, 2026',
          time: 'In progress',
          isCompleted: true,
          isCurrent: true,
        ),
        TrackingStep(
          title: 'Shipped',
          date: 'Pending',
          time: '--',
          isCompleted: false,
          isCurrent: false,
        ),
        TrackingStep(
          title: 'Out for Delivery',
          date: 'Pending',
          time: '--',
          isCompleted: false,
          isCurrent: false,
        ),
        TrackingStep(
          title: 'Delivered',
          date: 'Pending',
          time: '--',
          isCompleted: false,
          isCurrent: false,
        ),
      ],
    );
    _orders.insert(0, newOrder);
    return newOrder;
  }

  UserProfile _mapProfile(Map<String, dynamic> p) {
    final addrList = (p['addresses'] is List) ? p['addresses'] as List : const [];
    return UserProfile(
      id: p['id']?.toString() ?? '',
      name: p['fullName']?.toString() ?? 'Hopkid Customer',
      email: p['email']?.toString() ?? '',
      phone: p['phone']?.toString() ?? '',
      loyaltyPoints: (p['loyaltyPoints'] as num?)?.toInt() ?? 0,
      addresses: addrList.whereType<Map>().map((a) {
        final line = [a['line1'], a['line2'], a['city'], a['postalCode']]
            .where((e) => e != null && e.toString().isNotEmpty)
            .join(', ');
        return AddressEntity(
          id: a['id']?.toString() ?? '',
          title: a['label']?.toString() ?? 'Home',
          fullAddress: line,
          phone: a['phone']?.toString() ?? p['phone']?.toString() ?? '',
          isDefault: a['isDefault'] == true,
        );
      }).toList(),
    );
  }

  @override
  Future<UserProfile> getProfile() async {
    if (_apiClient.isConfigured) {
      try {
        final res = await _apiClient.get<dynamic>('/customers/profile');
        final raw = res.data;
        final payload = (raw is Map && raw['data'] is Map)
            ? Map<String, dynamic>.from(raw['data'] as Map)
            : (raw is Map ? Map<String, dynamic>.from(raw) : null);
        if (payload != null) {
          return _mapProfile(payload);
        }
      } catch (_) {}
    }
    return HopkidDemoData.defaultProfile;
  }

  @override
  Future<UserProfile> updateProfile({
    String? fullName,
    String? email,
    String? phone,
  }) async {
    final res = await _apiClient.patch<dynamic>(
      '/customers/profile',
      data: {
        'fullName': ?fullName,
        'email': ?email,
        'phone': ?phone,
      },
    );
    final raw = res.data;
    final payload = (raw is Map && raw['data'] is Map)
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : Map<String, dynamic>.from(raw as Map);
    return _mapProfile(payload);
  }

  @override
  Future<AddressEntity> addAddress({
    required String label,
    required String line1,
    required String city,
    required String state,
    required String postalCode,
    String? phone,
    bool isDefault = false,
  }) async {
    final res = await _apiClient.post<dynamic>(
      '/customers/me/addresses',
      data: {
        'label': label,
        'line1': line1,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'phone': ?phone,
        'isDefault': isDefault,
      },
    );
    final raw = res.data;
    final a = (raw is Map && raw['data'] is Map)
        ? Map<String, dynamic>.from(raw['data'] as Map)
        : Map<String, dynamic>.from(raw as Map);
    return AddressEntity(
      id: a['id']?.toString() ?? '',
      title: a['label']?.toString() ?? label,
      fullAddress: [a['line1'], a['city'], a['postalCode']].whereType<String>().join(', '),
      phone: a['phone']?.toString() ?? phone ?? '',
      isDefault: a['isDefault'] == true,
    );
  }

  @override
  Future<void> deleteAddress(String addressId) async {
    await _apiClient.delete<dynamic>('/customers/me/addresses/$addressId');
  }

  @override
  Future<void> setDefaultAddress(String addressId) async {
    await _apiClient.patch<dynamic>('/customers/me/addresses/$addressId/default');
  }

  List<CartItem> _mapCartItems(dynamic raw) {
    final data = (raw is Map && raw['data'] is Map) ? raw['data'] as Map : (raw is Map ? raw : {});
    final items = (data['items'] is List) ? data['items'] as List : const [];
    return items.whereType<Map>().map((ci) {
      final v = (ci['variant'] is Map) ? ci['variant'] as Map : const {};
      final p = (v['product'] is Map) ? v['product'] as Map : const {};
      final imgs = (p['images'] is List && (p['images'] as List).isNotEmpty)
          ? (p['images'] as List).map((e) => e.toString()).toList()
          : const ['assets/images/products/dino_tshirt.jpg'];
      final price = double.tryParse(v['sellingPrice']?.toString() ?? '') ?? 0;
      final mrp = double.tryParse(v['mrp']?.toString() ?? '') ?? price;
      return CartItem(
        id: ci['id']?.toString(),
        variantId: ci['variantId']?.toString(),
        selectedSize: v['size']?.toString() ?? v['title']?.toString() ?? 'Standard',
        quantity: (ci['quantity'] as num?)?.toInt() ?? 1,
        product: Product(
          id: p['id']?.toString() ?? ci['variantId']?.toString() ?? '',
          name: p['name']?.toString() ?? v['title']?.toString() ?? 'Hopkid Product',
          categoryId: '',
          subCategory: 'Kids',
          price: price,
          originalPrice: mrp,
          images: imgs,
          sizes: [v['size']?.toString() ?? 'Standard'],
          description: '',
          rating: 4.8,
          reviewCount: 0,
          stockCount: (v['stockQty'] as num?)?.toInt() ?? 25,
          defaultVariantId: ci['variantId']?.toString(),
        ),
      );
    }).toList();
  }

  @override
  Future<List<CartItem>> getCart() async {
    final res = await _apiClient.get<dynamic>('/cart');
    return _mapCartItems(res.data);
  }

  @override
  Future<List<CartItem>> mergeCart(List<Map<String, dynamic>> items) async {
    final res = await _apiClient.post<dynamic>('/cart/merge', data: {'items': items});
    return _mapCartItems(res.data);
  }

  @override
  Future<List<CartItem>> addCartItem(String variantId, int quantity) async {
    final res = await _apiClient.post<dynamic>(
      '/cart/items',
      data: {'variantId': variantId, 'quantity': quantity},
    );
    return _mapCartItems(res.data);
  }

  @override
  Future<List<CartItem>> updateCartItem(String itemId, int quantity) async {
    final res = await _apiClient.patch<dynamic>(
      '/cart/items/$itemId',
      data: {'quantity': quantity},
    );
    return _mapCartItems(res.data);
  }

  @override
  Future<List<CartItem>> removeCartItem(String itemId) async {
    final res = await _apiClient.delete<dynamic>('/cart/items/$itemId');
    return _mapCartItems(res.data);
  }

  @override
  Future<void> clearCart() async {
    await _apiClient.delete<dynamic>('/cart');
  }

  @override
  Future<List<String>> getWishlist() async {
    final res = await _apiClient.get<dynamic>('/wishlist');
    final raw = res.data;
    final list = (raw is Map && raw['data'] is List) ? raw['data'] as List : const [];
    return list.whereType<Map>().map((w) => w['productId']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
  }

  @override
  Future<List<String>> mergeWishlist(List<String> productIds) async {
    final res = await _apiClient.post<dynamic>('/wishlist/merge', data: {'productIds': productIds});
    final raw = res.data;
    final list = (raw is Map && raw['data'] is List) ? raw['data'] as List : const [];
    return list.whereType<Map>().map((w) => w['productId']?.toString() ?? '').where((id) => id.isNotEmpty).toList();
  }

  @override
  Future<void> addWishlistItem(String productId) async {
    await _apiClient.post<dynamic>('/wishlist/$productId');
  }

  @override
  Future<void> removeWishlistItem(String productId) async {
    await _apiClient.delete<dynamic>('/wishlist/$productId');
  }
}
