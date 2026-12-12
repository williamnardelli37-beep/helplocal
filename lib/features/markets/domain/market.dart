import 'package:latlong2/latlong.dart';

import '../../../core/utils/money.dart';
import '../../auth/domain/user.dart';
import '../../catalog/domain/product.dart';
import '../../fuel/domain/fuel.dart';

enum MarketType {
  market('market'),
  fuelStation('fuel_station');

  const MarketType(this.apiValue);

  final String apiValue;

  static MarketType fromApi(String? value) =>
      value == fuelStation.apiValue ? fuelStation : market;
}

/// Horário de um dia (`day`: 0=domingo…6=sábado). `closesAt` ≤ `opensAt`
/// significa que fecha no dia seguinte.
class OpeningHours {
  const OpeningHours({
    required this.day,
    required this.opensAt,
    required this.closesAt,
  });

  factory OpeningHours.fromJson(Map<String, dynamic> json) => OpeningHours(
        day: (json['day'] as num?)?.toInt() ?? 0,
        opensAt: json['opens_at'] as String,
        closesAt: json['closes_at'] as String,
      );

  final int day;
  final String opensAt;
  final String closesAt;

  String get range => '$opensAt–$closesAt';
}

/// Recurso `market` — mercados **e** postos (`type` distingue).
class Market {
  const Market({
    required this.id,
    required this.name,
    required this.tradeName,
    required this.type,
    required this.address,
    required this.location,
    this.logoUrl,
    this.coverUrl,
    this.phone,
    this.distanceKm,
    this.rating,
    this.ratingCount = 0,
    this.pricesUpdatedAt,
    this.isOpen,
    this.hours = const [],
    this.myEvaluation,
  });

  factory Market.fromJson(Map<String, dynamic> json) {
    final loc = json['location'] as Map<String, dynamic>? ?? const {};
    final eval = json['my_evaluation'];
    return Market(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String,
      tradeName: json['trade_name'] as String? ?? json['name'] as String,
      type: MarketType.fromApi(json['type'] as String?),
      logoUrl: json['logo_url'] as String?,
      coverUrl: json['cover_url'] as String?,
      phone: json['phone'] as String?,
      address: Address.fromJson(json['address'] as Map<String, dynamic>?),
      location: LatLng(
        (loc['lat'] as num?)?.toDouble() ?? 0,
        (loc['lng'] as num?)?.toDouble() ?? 0,
      ),
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      rating: (json['rating'] as num?)?.toDouble(),
      ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
      pricesUpdatedAt: json['prices_updated_at'] == null
          ? null
          : DateTime.parse(json['prices_updated_at'] as String),
      isOpen: json['is_open'] as bool?,
      hours: [
        for (final h in (json['hours'] as List?) ?? const [])
          OpeningHours.fromJson(h as Map<String, dynamic>),
      ],
      myEvaluation: eval is Map<String, dynamic>
          ? (eval['rating'] as num?)?.toInt()
          : null,
    );
  }

  final int id;
  final String name;
  final String tradeName;
  final MarketType type;

  /// URL absoluto do logótipo (contrato v1.3); `null` quando não há.
  final String? logoUrl;

  /// Capa do perfil, proporção 3:1 recomendada (contrato v1.8). Vem no
  /// `market` completo; o market resumido das listas não a traz.
  final String? coverUrl;
  final String? phone;
  final Address address;
  final LatLng location;

  /// Distância calculada pelo servidor (só com `lat/lng` na query).
  final double? distanceKm;
  final double? rating;
  final int ratingCount;
  final DateTime? pricesUpdatedAt;
  final bool? isOpen;
  final List<OpeningHours> hours;

  /// Avaliação do utilizador (só em `GET /markets/{id}`).
  final int? myEvaluation;

  bool get isFuelStation => type == MarketType.fuelStation;

  /// Distância local a partir de uma origem exacta (GPS em movimento);
  /// cai no `distanceKm` do servidor se não houver origem.
  double? distanceFrom(LatLng? origin) => origin == null
      ? distanceKm
      : const Distance().as(LengthUnit.Kilometer, origin, location);

  Market copyWith({double? rating, int? ratingCount, int? myEvaluation}) =>
      Market(
        id: id,
        name: name,
        tradeName: tradeName,
        type: type,
        logoUrl: logoUrl,
        coverUrl: coverUrl,
        phone: phone,
        address: address,
        location: location,
        distanceKm: distanceKm,
        rating: rating ?? this.rating,
        ratingCount: ratingCount ?? this.ratingCount,
        pricesUpdatedAt: pricesUpdatedAt,
        isOpen: isOpen,
        hours: hours,
        myEvaluation: myEvaluation ?? this.myEvaluation,
      );
}

/// Linha de `GET /markets/{id}/prices`.
class MarketPrice {
  const MarketPrice({
    required this.product,
    required this.price,
    required this.isCheapest,
    this.updatedAt,
  });

  factory MarketPrice.fromJson(Map<String, dynamic> json) => MarketPrice(
        product: Product.fromJson(json['product'] as Map<String, dynamic>),
        price: json['price'] as String,
        isCheapest: json['is_cheapest'] as bool? ?? false,
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final Product product;
  final String price;
  final bool isCheapest;
  final DateTime? updatedAt;

  int get priceCents => moneyToCents(price);
}

/// Linha de `GET /markets/{id}/fuel-prices`.
class MarketFuelPrice {
  const MarketFuelPrice({
    required this.fuelType,
    required this.price,
    required this.isCheapest,
    this.updatedAt,
  });

  factory MarketFuelPrice.fromJson(Map<String, dynamic> json) =>
      MarketFuelPrice(
        fuelType: FuelType.fromJson(json['fuel_type'] as Map<String, dynamic>),
        price: json['price'] as String,
        isCheapest: json['is_cheapest'] as bool? ?? false,
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final FuelType fuelType;
  final String price;
  final bool isCheapest;
  final DateTime? updatedAt;

  int get priceCents => moneyToCents(price);
}

/// Recurso `offer`: um mercado e o seu preço para um produto.
class Offer {
  const Offer({required this.market, required this.price, this.updatedAt});

  factory Offer.fromJson(Map<String, dynamic> json) => Offer(
        market: Market.fromJson(json['market'] as Map<String, dynamic>),
        price: json['price'] as String,
        updatedAt: json['updated_at'] == null
            ? null
            : DateTime.parse(json['updated_at'] as String),
      );

  final Market market;
  final String price;
  final DateTime? updatedAt;

  int get priceCents => moneyToCents(price);
}

/// `GET /products/{id}/compare`.
class ProductCompare {
  const ProductCompare({
    required this.product,
    required this.offers,
    this.cheapestMarketId,
  });

  factory ProductCompare.fromJson(Map<String, dynamic> json) =>
      ProductCompare(
        product: Product.fromJson(json['product'] as Map<String, dynamic>),
        offers: [
          for (final o in json['offers'] as List)
            Offer.fromJson(o as Map<String, dynamic>),
        ],
        cheapestMarketId: (json['cheapest_market_id'] as num?)?.toInt(),
      );

  final Product product;
  final List<Offer> offers;
  final int? cheapestMarketId;
}

/// Resposta de `PUT /markets/{id}/evaluation`.
class EvaluationResult {
  const EvaluationResult({
    required this.rating,
    required this.marketRating,
    required this.marketRatingCount,
  });

  factory EvaluationResult.fromJson(Map<String, dynamic> json) {
    final market = json['market'] as Map<String, dynamic>? ?? const {};
    return EvaluationResult(
      rating: (json['rating'] as num?)?.toInt() ?? 0,
      marketRating: (market['rating'] as num?)?.toDouble() ?? 0,
      marketRatingCount: (market['rating_count'] as num?)?.toInt() ?? 0,
    );
  }

  final int rating;
  final double marketRating;
  final int marketRatingCount;
}
