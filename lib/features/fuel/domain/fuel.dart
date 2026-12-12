import '../../../core/utils/money.dart';
import '../../markets/domain/market.dart';

/// Recurso `fuel_type` (slugs: `gasolina_comum`, `gasolina_aditivada`,
/// `etanol`, `diesel`, `gnv`).
class FuelType {
  const FuelType({required this.id, required this.slug, required this.name});

  factory FuelType.fromJson(Map<String, dynamic> json) => FuelType(
        id: (json['id'] as num?)?.toInt() ?? 0,
        slug: json['slug'] as String,
        name: json['name'] as String,
      );

  final int id;
  final String slug;
  final String name;
}

/// Recurso `fuel_offer`: um posto e o seu preço/L para um combustível.
class FuelOffer {
  const FuelOffer({
    required this.market,
    required this.fuelType,
    required this.price,
    this.updatedAt,
  });

  factory FuelOffer.fromJson(Map<String, dynamic> json) => FuelOffer(
        market: Market.fromJson(json['market'] as Map<String, dynamic>),
        fuelType: FuelType.fromJson(json['fuel_type'] as Map<String, dynamic>),
        price: json['price'] as String,
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final Market market;
  final FuelType fuelType;
  final String price;
  final DateTime? updatedAt;

  int get priceCents => moneyToCents(price);
}
