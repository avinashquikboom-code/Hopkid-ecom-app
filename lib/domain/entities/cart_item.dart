import 'product.dart';

class CartItem {
  final String? id;
  final String? variantId;
  final Product product;
  final String selectedSize;
  final int quantity;

  const CartItem({
    this.id,
    this.variantId,
    required this.product,
    required this.selectedSize,
    required this.quantity,
  });

  double get lineTotal => product.price * quantity;
  double get lineOriginalTotal => product.originalPrice * quantity;

  CartItem copyWith({
    String? id,
    String? variantId,
    Product? product,
    String? selectedSize,
    int? quantity,
  }) {
    return CartItem(
      id: id ?? this.id,
      variantId: variantId ?? this.variantId,
      product: product ?? this.product,
      selectedSize: selectedSize ?? this.selectedSize,
      quantity: quantity ?? this.quantity,
    );
  }
}
