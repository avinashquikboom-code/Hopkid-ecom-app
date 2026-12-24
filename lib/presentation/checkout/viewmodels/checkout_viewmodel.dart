import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/failures.dart';
import '../../../core/services/providers.dart';
import '../../../domain/entities/order_entity.dart';
import '../../cart/viewmodels/cart_viewmodel.dart';
import '../../orders/viewmodels/orders_viewmodel.dart';
import '../../profile/viewmodels/profile_viewmodel.dart';

enum DeliveryOption { standard, express }

enum PaymentMethod { upi, card, netBanking, cod }

class CheckoutState {
  final String addressTitle;
  final String addressLine;
  final DeliveryOption deliveryOption;
  final PaymentMethod paymentMethod;
  final bool isPlacingOrder;
  final String? errorMessage;

  const CheckoutState({
    this.addressTitle = 'Home',
    this.addressLine = 'Flat 402, Blossom Heights, Baner Road, Pune - 411045',
    this.deliveryOption = DeliveryOption.standard,
    this.paymentMethod = PaymentMethod.upi,
    this.isPlacingOrder = false,
    this.errorMessage,
  });

  double get extraDeliveryFee =>
      deliveryOption == DeliveryOption.express ? 49 : 0;

  CheckoutState copyWith({
    String? addressTitle,
    String? addressLine,
    DeliveryOption? deliveryOption,
    PaymentMethod? paymentMethod,
    bool? isPlacingOrder,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CheckoutState(
      addressTitle: addressTitle ?? this.addressTitle,
      addressLine: addressLine ?? this.addressLine,
      deliveryOption: deliveryOption ?? this.deliveryOption,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      isPlacingOrder: isPlacingOrder ?? this.isPlacingOrder,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class CheckoutViewModel extends Notifier<CheckoutState> {
  String? _pendingIdempotencyKey;

  @override
  CheckoutState build() => const CheckoutState();

  void updateAddress(String title, String line) {
    _pendingIdempotencyKey = null;
    state = state.copyWith(addressTitle: title, addressLine: line, clearError: true);
  }

  void selectDelivery(DeliveryOption option) {
    _pendingIdempotencyKey = null;
    state = state.copyWith(deliveryOption: option, clearError: true);
  }

  void selectPayment(PaymentMethod method) {
    _pendingIdempotencyKey = null;
    state = state.copyWith(paymentMethod: method, clearError: true);
  }

  Future<OrderEntity?> placeOrder() async {
    if (state.isPlacingOrder) return null;
    final cart = ref.read(cartViewModelProvider);
    if (cart.items.isEmpty) {
      state = state.copyWith(errorMessage: 'Your cart is empty.');
      return null;
    }
    if (state.addressLine.trim().isEmpty) {
      state = state.copyWith(errorMessage: 'Please provide a delivery address.');
      return null;
    }

    final profile = ref.read(profileViewModelProvider).value;
    final defaultAddr = (profile != null && profile.addresses.isNotEmpty)
        ? profile.addresses.firstWhere(
            (a) => a.isDefault,
            orElse: () => profile.addresses.first,
          )
        : null;
    final shippingName = (profile?.name.trim().isNotEmpty == true)
        ? profile!.name.trim()
        : 'Customer';
    final shippingPhone = (defaultAddr?.phone.trim().isNotEmpty == true)
        ? defaultAddr!.phone.trim()
        : (profile?.phone.trim() ?? '');

    final orderItems = cart.items
        .map((it) => <String, dynamic>{
              if (it.variantId != null && it.variantId!.isNotEmpty)
                'variantId': int.tryParse(it.variantId!) ?? it.variantId,
              'productId': int.tryParse(it.product.id) ?? it.product.id,
              'quantity': it.quantity,
              'size': it.selectedSize,
            })
        .toList();

    _pendingIdempotencyKey ??= 'app-${DateTime.now().millisecondsSinceEpoch}-${cart.items.length}';

    state = state.copyWith(isPlacingOrder: true, clearError: true);
    try {
      final total = cart.itemTotal - cart.discountAmount + state.extraDeliveryFee;
      final order = await ref.read(placeOrderUseCaseProvider).call(
            totalAmount: total,
            address: '${state.addressTitle}: ${state.addressLine}',
            paymentMethod: state.paymentMethod.name,
            deliveryOption: state.deliveryOption.name,
            primaryProductName: cart.items.first.product.name,
            primaryProductImage: cart.items.first.product.images.isNotEmpty
                ? cart.items.first.product.images.first
                : '',
            totalQuantity: cart.totalCount,
            items: orderItems,
            couponCode: cart.appliedCoupon?.code,
            shippingName: shippingName,
            shippingPhone: shippingPhone,
            idempotencyKey: _pendingIdempotencyKey,
          );
      _pendingIdempotencyKey = null;
      await ref.read(cartViewModelProvider.notifier).redeemGiftCouponForOrder(order.id);
      ref.read(cartViewModelProvider.notifier).clearCart();
      await ref.read(ordersViewModelProvider.notifier).refresh();
      state = state.copyWith(isPlacingOrder: false);
      return order;
    } on Failure catch (e) {
      state = state.copyWith(
        isPlacingOrder: false,
        errorMessage: e.message,
      );
      return null;
    } catch (_) {
      state = state.copyWith(
        isPlacingOrder: false,
        errorMessage: 'Unable to place order. Please try again.',
      );
      return null;
    }
  }
}

final checkoutViewModelProvider =
    NotifierProvider<CheckoutViewModel, CheckoutState>(
  CheckoutViewModel.new,
);
