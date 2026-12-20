import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/providers.dart';
import '../../../data/datasources/remote/hopkid_demo_data.dart';
import '../../../domain/entities/cart_item.dart';
import '../../../domain/entities/coupon.dart';
import '../../../domain/entities/product.dart';

class CartState {
  final List<CartItem> items;
  final Coupon? appliedCoupon;
  final bool isLoading;

  const CartState({
    this.items = const [],
    this.appliedCoupon,
    this.isLoading = false,
  });

  int get totalCount => items.fold(0, (sum, i) => sum + i.quantity);

  double get itemTotal => items.fold(0, (sum, i) => sum + i.lineTotal);

  double get discountAmount {
    if (appliedCoupon == null) return 0;
    return appliedCoupon!.calculateDiscount(itemTotal);
  }

  double get deliveryFee => itemTotal >= 999 || items.isEmpty ? 0 : 49;

  double get totalAmount =>
      (itemTotal - discountAmount + deliveryFee).clamp(0, double.infinity);

  CartState copyWith({
    List<CartItem>? items,
    Coupon? appliedCoupon,
    bool clearCoupon = false,
    bool? isLoading,
  }) {
    return CartState(
      items: items ?? this.items,
      appliedCoupon: clearCoupon ? null : (appliedCoupon ?? this.appliedCoupon),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class CartViewModel extends Notifier<CartState> {
  @override
  CartState build() {
    // Pre-populate with the 3 sample products from the specification
    final products = HopkidDemoData.products;
    return CartState(
      items: [
        CartItem(product: products[0], selectedSize: '3–4 Y', quantity: 1),
        CartItem(product: products[1], selectedSize: '5–6 Y', quantity: 1),
        CartItem(product: products[3], selectedSize: '3–4 Y', quantity: 1),
      ],
    );
  }

  Future<void> syncOnLogin() async {
    if (!ref.read(apiClientProvider).isConfigured) return;
    try {
      final guestItems = state.items
          .where((i) => (i.variantId ?? i.product.defaultVariantId) != null)
          .map((i) => {
                'variantId': i.variantId ?? i.product.defaultVariantId!,
                'quantity': i.quantity,
              })
          .toList();
      final synced = guestItems.isNotEmpty
          ? await ref.read(shopRepositoryProvider).mergeCart(guestItems)
          : await ref.read(shopRepositoryProvider).getCart();
      state = state.copyWith(items: synced);
      _persist();
    } catch (_) {}
  }

  void addToCart(Product product, {String size = '3–4 Y', int quantity = 1}) {
    final variantId = product.defaultVariantId;
    if (ref.read(apiClientProvider).isConfigured && variantId != null) {
      ref.read(shopRepositoryProvider).addCartItem(variantId, quantity).then((synced) {
        state = state.copyWith(items: synced);
        _persist();
      }).catchError((_) {});
    }
    final index = state.items.indexWhere(
      (i) => i.product.id == product.id && i.selectedSize == size,
    );
    final updated = List<CartItem>.from(state.items);
    if (index >= 0) {
      updated[index] = updated[index].copyWith(
        quantity: updated[index].quantity + quantity,
      );
    } else {
      updated.add(
        CartItem(
          variantId: variantId,
          product: product,
          selectedSize: size,
          quantity: quantity,
        ),
      );
    }
    state = state.copyWith(items: updated);
    _persist();
  }

  void increment(String productId, String size) {
    final target = state.items.where((i) => i.product.id == productId && i.selectedSize == size).firstOrNull;
    if (ref.read(apiClientProvider).isConfigured && target?.id != null) {
      ref.read(shopRepositoryProvider).updateCartItem(target!.id!, target.quantity + 1).then((synced) {
        state = state.copyWith(items: synced);
        _persist();
      }).catchError((_) {});
    }
    final updated = state.items.map((item) {
      if (item.product.id == productId && item.selectedSize == size) {
        return item.copyWith(quantity: item.quantity + 1);
      }
      return item;
    }).toList();
    state = state.copyWith(items: updated);
    _persist();
  }

  void decrement(String productId, String size) {
    final target = state.items.where((i) => i.product.id == productId && i.selectedSize == size).firstOrNull;
    if (ref.read(apiClientProvider).isConfigured && target?.id != null) {
      final repo = ref.read(shopRepositoryProvider);
      final future = target!.quantity > 1
          ? repo.updateCartItem(target.id!, target.quantity - 1)
          : repo.removeCartItem(target.id!);
      future.then((synced) {
        state = state.copyWith(items: synced);
        _persist();
      }).catchError((_) {});
    }
    final updated = <CartItem>[];
    for (final item in state.items) {
      if (item.product.id == productId && item.selectedSize == size) {
        if (item.quantity > 1) {
          updated.add(item.copyWith(quantity: item.quantity - 1));
        }
      } else {
        updated.add(item);
      }
    }
    state = state.copyWith(items: updated);
    _persist();
  }

  void removeItem(String productId, String size) {
    final target = state.items.where((i) => i.product.id == productId && i.selectedSize == size).firstOrNull;
    if (ref.read(apiClientProvider).isConfigured && target?.id != null) {
      ref.read(shopRepositoryProvider).removeCartItem(target!.id!).then((synced) {
        state = state.copyWith(items: synced);
        _persist();
      }).catchError((_) {});
    }
    final updated = state.items
        .where(
          (i) => !(i.product.id == productId && i.selectedSize == size),
        )
        .toList();
    state = state.copyWith(items: updated);
    _persist();
  }

  bool applyCoupon(Coupon coupon) {
    final discount = ref
        .read(validateCouponUseCaseProvider)
        .call(coupon: coupon, subtotal: state.itemTotal);
    if (discount <= 0) return false;
    state = state.copyWith(appliedCoupon: coupon);
    return true;
  }

  Future<({bool ok, String message})> verifyAndApplyGiftCoupon(
    String codeOrToken, {
    String? guardianMobile,
  }) async {
    final clean = codeOrToken.trim();
    if (clean.isEmpty) {
      return (ok: false, message: 'Enter a HopKid gift coupon code.');
    }
    try {
      final isToken = RegExp(r'^[a-f0-9]{32,}$', caseSensitive: false).hasMatch(clean);
      final coupon = await ref.read(shopRepositoryProvider).verifyHopKidGiftCoupon(
            code: isToken ? null : clean,
            token: isToken ? clean : null,
            guardianMobile: guardianMobile,
          );
      state = state.copyWith(appliedCoupon: coupon);
      return (
        ok: true,
        message: 'HopKid Gift Coupon ${coupon.code} applied (₹${coupon.fixedBenefitAmount?.toInt() ?? 1000} off)!',
      );
    } catch (e) {
      return (ok: false, message: e.toString());
    }
  }

  Future<void> redeemGiftCouponForOrder(String orderId) async {
    final coupon = state.appliedCoupon;
    if (coupon == null || !coupon.isGiftCoupon) return;
    await ref.read(shopRepositoryProvider).redeemHopKidGiftCoupon(
          code: coupon.code,
          orderId: orderId,
          orderSubtotal: state.itemTotal,
        );
  }

  void removeCoupon() {
    state = state.copyWith(clearCoupon: true);
  }

  void clearCart() {
    if (ref.read(apiClientProvider).isConfigured) {
      ref.read(shopRepositoryProvider).clearCart().catchError((_) {});
    }
    state = const CartState();
    _persist();
  }

  void _persist() {
    final entries = state.items
        .map(
          (i) => {
            'productId': i.product.id,
            'size': i.selectedSize,
            'qty': i.quantity,
          },
        )
        .toList();
    ref.read(localStorageProvider).saveCartEntries(entries);
  }
}

final cartViewModelProvider = NotifierProvider<CartViewModel, CartState>(
  CartViewModel.new,
);
