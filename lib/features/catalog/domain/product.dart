import '../../../core/utils/money.dart';

class Category {
  const Category({required this.id, required this.name});

  factory Category.fromJson(Map<String, dynamic> json) => Category(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String,
      );

  final int id;
  final String name;
}

class Brand {
  const Brand({required this.id, required this.name});

  factory Brand.fromJson(Map<String, dynamic> json) => Brand(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String,
      );

  final int id;
  final String name;
}

/// Recurso `product` (`docs/consumer-contract.md`).
class Product {
  const Product({
    required this.id,
    required this.name,
    this.ean,
    this.unit,
    this.imageUrl,
    this.brand,
    this.category,
    this.minPrice,
    this.sourceLabel,
    this.offersCount = 0,
  });

  factory Product.fromJson(Map<String, dynamic> json) => Product(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String,
        ean: json['ean'] as String?,
        unit: json['unit'] as String?,
        imageUrl: json['image_url'] as String?,
        brand: json['brand'] == null
            ? null
            : Brand.fromJson(json['brand'] as Map<String, dynamic>),
        category: json['category'] == null
            ? null
            : Category.fromJson(json['category'] as Map<String, dynamic>),
        minPrice: json['min_price'] as String?,
        sourceLabel: json['source_label'] as String?,
        offersCount: (json['offers_count'] as num?)?.toInt() ?? 0,
      );

  final int id;
  final String name;
  final String? ean;
  final String? unit;
  final String? imageUrl;
  final Brand? brand;
  final Category? category;

  /// Menor preço entre todos os mercados, `"24.74"`; `null` sem ofertas.
  final String? minPrice;
  /// Mercado/origem da oferta quando veio da busca local.
  final String? sourceLabel;
  final int offersCount;

  int? get minPriceCents => minPrice == null ? null : moneyToCents(minPrice);

  Product copyWith({String? sourceLabel, String? minPrice}) => Product(
        id: id,
        name: name,
        ean: ean,
        unit: unit,
        imageUrl: imageUrl,
        brand: brand,
        category: category,
        minPrice: minPrice ?? this.minPrice,
        sourceLabel: sourceLabel ?? this.sourceLabel,
        offersCount: offersCount,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ean': ean,
        'unit': unit,
        'image_url': imageUrl,
        'brand': brand == null ? null : {'id': brand!.id, 'name': brand!.name},
        'category': category == null
            ? null
            : {'id': category!.id, 'name': category!.name},
        'min_price': minPrice,
        'source_label': sourceLabel,
        'offers_count': offersCount,
      };
}
