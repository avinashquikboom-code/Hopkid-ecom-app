import '../entities/cart_item.dart';
import '../entities/category.dart';
import '../entities/coupon.dart';
import '../entities/order_entity.dart';
import '../entities/product.dart';
import '../entities/user_profile.dart';

abstract class ShopRepository {
  Future<List<Category>> getCategories();
  Future<List<Product>> getProducts({
    String? categoryId,
    String? subCategory,
    String? query,
    String? sortBy,
    int page = 1,
    int limit = 20,
  });
  Future<Product> getProductById(String id);
  Future<List<Coupon>> getCoupons();
  Future<Coupon> verifyHopKidGiftCoupon({
    String? code,
    String? token,
    String? guardianMobile,
  });
  Future<void> redeemHopKidGiftCoupon({
    required String code,
    required String orderId,
    required double orderSubtotal,
  });
  Future<List<OrderEntity>> getOrders({OrderStatus? filter});
  Future<OrderEntity> getOrderTracking(String orderId);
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
  });
  Future<UserProfile> getProfile();
  Future<UserProfile> updateProfile({
    String? fullName,
    String? email,
    String? phone,
  });
  Future<AddressEntity> addAddress({
    required String label,
    required String line1,
    required String city,
    required String state,
    required String postalCode,
    String? phone,
    bool isDefault = false,
  });
  Future<void> deleteAddress(String addressId);
  Future<void> setDefaultAddress(String addressId);
  Future<List<CartItem>> getCart();
  Future<List<CartItem>> mergeCart(List<Map<String, dynamic>> items);
  Future<List<CartItem>> addCartItem(String variantId, int quantity);
  Future<List<CartItem>> updateCartItem(String itemId, int quantity);
  Future<List<CartItem>> removeCartItem(String itemId);
  Future<void> clearCart();
  Future<List<String>> getWishlist();
  Future<List<String>> mergeWishlist(List<String> productIds);
  Future<void> addWishlistItem(String productId);
  Future<void> removeWishlistItem(String productId);
}
