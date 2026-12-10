import 'package:latlong2/latlong.dart';

import '../../features/auth/domain/user.dart';
import '../../features/catalog/domain/product.dart';
import '../../features/content/domain/content.dart';
import '../../features/fuel/domain/fuel.dart';
import '../../features/markets/domain/market.dart';
import '../utils/format.dart';
import '../utils/money.dart';
import 'mock_db.dart';

/// Converte a base fictícia (`db.json`, ids `m001`/`p012`/`f003`) para os
/// recursos do contrato (`docs/consumer-contract.md`), com as mesmas
/// regras do seed do backend: `m001`→1, `p012`→12, `f003`→103.
///
/// Só é usado pelos `Mock*Repository` em `flutter test`.
class MockMappers {
  MockMappers(this.db);

  final MockDb db;

  static int idOf(String mockId) {
    final n = int.parse(digitsOnly(mockId));
    return mockId.startsWith('f') ? 100 + n : n;
  }

  static String money(double value) => centsToMoney((value * 100).round());

  late final List<String> _brands = {
    for (final p in db.products) p.brand,
  }.toList()
    ..sort();
  late final List<String> _categories = {
    for (final p in db.products) p.category,
  }.toList()
    ..sort();

  List<Category> get categories => [
        for (final (i, name) in _categories.indexed)
          Category(id: i + 1, name: name),
      ];

  List<FuelType> get fuelTypes => [
        for (final (i, f) in db.fuelTypes.indexed)
          FuelType(id: i + 1, slug: f.id, name: f.name),
      ];

  FuelType fuelType(String slug) =>
      fuelTypes.firstWhere((f) => f.slug == slug);

  /// Menor preço do produto entre todos os mercados.
  double? minPrice(String productId) {
    double? min;
    for (final m in db.markets) {
      final p = m.productPrices[productId];
      if (p != null && (min == null || p < min)) min = p;
    }
    return min;
  }

  Product product(MockProduct p) {
    final min = minPrice(p.id);
    return Product(
      id: idOf(p.id),
      name: p.name,
      ean: p.ean,
      unit: p.unit,
      brand: Brand(id: _brands.indexOf(p.brand) + 1, name: p.brand),
      category:
          Category(id: _categories.indexOf(p.category) + 1, name: p.category),
      minPrice: min == null ? null : money(min),
      offersCount:
          db.markets.where((m) => m.productPrices.containsKey(p.id)).length,
    );
  }

  MockProduct? mockProduct(int id) =>
      db.products.where((p) => idOf(p.id) == id).firstOrNull;

  MockMarket? mockMarket(int id) => [...db.markets, ...db.fuelStations]
      .where((m) => idOf(m.id) == id)
      .firstOrNull;

  /// `"08:00-22:00"` → horas de um dia.
  static OpeningHours _hours(int day, String range) {
    final parts = range.split('-');
    return OpeningHours(day: day, opensAt: parts[0], closesAt: parts[1]);
  }

  static bool _openAt(List<OpeningHours> hours, DateTime now) {
    final day = now.weekday % 7; // DateTime: 1=seg…7=dom → 0=dom
    final minutes = now.hour * 60 + now.minute;
    int toMin(String hhmm) =>
        int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));
    for (final h in hours) {
      final opens = toMin(h.opensAt);
      var closes = toMin(h.closesAt);
      if (closes <= opens) closes += 24 * 60;
      if (h.day == day && minutes >= opens && minutes < closes) return true;
      // Fecho depois da meia-noite do dia anterior.
      if ((h.day + 1) % 7 == day && closes > 24 * 60 &&
          minutes < closes - 24 * 60) {
        return true;
      }
    }
    return false;
  }

  /// [summary] = mercado "resumido" (contrato v1.1: em `offer`,
  /// `comparison.totals[]` e `/markets/nearby` não vêm `phone`, `hours`,
  /// `is_open` nem `my_evaluation`).
  Market market(
    MockMarket m, {
    LatLng? origin,
    bool summary = false,
    int? myEvaluation,
    DateTime? now,
  }) {
    final hours = [
      for (var d = 1; d <= 6; d++) _hours(d, m.weekdayHours),
      _hours(0, m.sundayHours),
    ];
    final at = now ?? DateTime.now();
    // "…, Caxias do Sul - RS" → cidade/UF.
    final tail = m.address.split(', ').last.split(' - ');
    return Market(
      id: idOf(m.id),
      name: m.name,
      tradeName: m.tradeName,
      type: m.type == 'fuelStation' ? MarketType.fuelStation : MarketType.market,
      phone: summary ? null : '55${digitsOnly(m.phone)}',
      address: Address(
        city: tail.first,
        state: tail.length > 1 ? tail.last : null,
        formatted: m.address,
      ),
      location: m.location,
      distanceKm: origin == null
          ? null
          : double.parse(m.distanceKmFrom(origin).toStringAsFixed(1)),
      rating: m.rating,
      ratingCount: m.ratingCount,
      pricesUpdatedAt: at.subtract(Duration(minutes: m.pricesUpdatedMinutesAgo)),
      isOpen: summary ? null : _openAt(hours, at),
      hours: summary ? const [] : hours,
      myEvaluation: summary ? null : myEvaluation,
    );
  }

  bool isCheapest(MockMarket m, String productId) {
    final min = minPrice(productId);
    final price = m.productPrices[productId];
    return min != null && price != null && (price - min).abs() < 0.005;
  }

  bool isCheapestFuel(MockMarket s, String slug) {
    final price = s.fuelPrices[slug];
    if (price == null) return false;
    for (final o in db.fuelStations) {
      final p = o.fuelPrices[slug];
      if (p != null && p < price - 0.005) return false;
    }
    return true;
  }

  Banner banner(MockBanner b, int position) =>
      Banner(id: idOf(b.id), title: b.title, tag: b.tag, position: position);

  AppNotification notification(MockNotification n, {DateTime? now}) =>
      AppNotification(
        id: idOf(n.id),
        // `tip`/`alert` do seed são `system` (como no import do backend).
        type: NotificationTypeInfo.legacy(
            const {'news', 'reward', 'offer'}.contains(n.type) ? n.type : 'system'),
        title: n.title,
        createdAt:
            (now ?? DateTime.now()).subtract(Duration(minutes: n.minutesAgo)),
      );
}
