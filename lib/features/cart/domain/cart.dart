import '../../catalog/domain/product.dart';

class CartItem {
  const CartItem({required this.product, required this.quantity, this.updatedAt});

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        product: Product.fromJson(json['product'] as Map<String, dynamic>),
        quantity: (json['quantity'] as num).toInt(),
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final Product product;
  final int quantity;
  final DateTime? updatedAt;

  int get productId => product.id;

  CartItem copyWith({int? quantity}) =>
      CartItem(product: product, quantity: quantity ?? this.quantity);

  Map<String, dynamic> toJson() => {
        'product': product.toJson(),
        'quantity': quantity,
        'updated_at': updatedAt?.toIso8601String(),
      };
}

/// Recurso `cart` (o servidor guarda só produto + quantidade).
class Cart {
  const Cart({required this.items, this.updatedAt});

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
        items: [
          for (final i in json['items'] as List)
            CartItem.fromJson(i as Map<String, dynamic>),
        ],
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final List<CartItem> items;
  final DateTime? updatedAt;

  int get itemsCount => items.fold(0, (a, i) => a + i.quantity);
  bool get isEmpty => items.isEmpty;
}
