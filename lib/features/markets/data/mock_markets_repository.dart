import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../../../core/utils/format.dart';
import '../presentation/catalog_products.dart';
import 'markets_repository.dart';

/// Mercados sobre o `db.json` — só em `flutter test`. As avaliações
/// ficam em `shared_preferences` para simular o servidor entre
/// "reinícios" dentro do mesmo teste.
class MockMarketsRepository implements MarketsRepository {
  MockMarketsRepository(Ref ref) : _map = MockMappers(ref.read(mockDbProvider));

  final MockMappers _map;

  MockDb get _db => _map.db;

  // Só aparecem mercados em que a busca de produtos funciona.
  List<MockMarket> get _searchable => [
        for (final m in _db.markets)
          if (catalogStores.contains(m.tradeName)) m,
      ];

  List<MockMarket> _all(MarketType? type) => switch (type) {
        MarketType.market => _searchable,
        MarketType.fuelStation => _db.fuelStations,
        null => [..._searchable, ..._db.fuelStations],
      };

  Future<int?> _myRating(int id) async =>
      (await SharedPreferences.getInstance()).getInt('mock.eval.$id');

  @override
  Future<Paged<Market>> markets({
    LatLng? origin,
    MarketType? type,
    String? q,
    String? cursor,
  }) async {
    final folded = searchFold(q ?? '');
    final items = [
      for (final m in _all(type))
        if (folded.isEmpty ||
            searchFold('${m.tradeName} ${m.name}').contains(folded))
          _map.market(m, origin: origin),
    ];
    if (origin != null) {
      items.sort((a, b) {
        final byDistance = a.distanceKm!.compareTo(b.distanceKm!);
        return byDistance != 0 ? byDistance : a.id.compareTo(b.id);
      });
    } else {
      items.sort((a, b) => a.name.compareTo(b.name));
    }
    return Paged(items: items);
  }

  @override
  Future<List<Market>> nearby(LatLng origin,
      {double radiusKm = 15, MarketType? type}) async {
    final items = [
      for (final m in _all(type))
        if (m.distanceKmFrom(origin) <= radiusKm)
          _map.market(m, origin: origin, summary: true),
    ]..sort((a, b) {
        final byDistance = a.distanceKm!.compareTo(b.distanceKm!);
        return byDistance != 0 ? byDistance : a.id.compareTo(b.id);
      });
    return items;
  }

  @override
  Future<Market> market(int id, {LatLng? origin}) async {
    final m = _map.mockMarket(id);
    if (m == null) {
      throw const ApiException(statusCode: 404, message: 'Não encontrado');
    }
    return _map.market(m, origin: origin, myEvaluation: await _myRating(id));
  }

  @override
  Future<Paged<MarketPrice>> prices(
    int id, {
    String? q,
    String sort = 'name',
    bool onlyCheapest = false,
    String? cursor,
  }) async {
    final m = _map.mockMarket(id);
    if (m == null) {
      throw const ApiException(statusCode: 404, message: 'Não encontrado');
    }
    final folded = searchFold(q ?? '');
    final rows = [
      for (final e in m.productPrices.entries)
        if (_db.productById(e.key) case final p?)
          if (folded.isEmpty || searchFold(p.name).contains(folded))
            if (!onlyCheapest || _map.isCheapest(m, e.key))
              MarketPrice(
                product: _map.product(p),
                price: MockMappers.money(e.value),
                isCheapest: _map.isCheapest(m, e.key),
              ),
    ]..sort(sort == 'price'
        ? (a, b) => a.priceCents.compareTo(b.priceCents)
        : (a, b) => a.product.name.compareTo(b.product.name));
    return Paged(items: rows);
  }

  @override
  Future<List<MarketFuelPrice>> fuelPrices(int id) async {
    final s = _map.mockMarket(id);
    if (s == null || s.type != 'fuelStation') {
      throw const ApiException(statusCode: 404, message: 'Não é um posto');
    }
    return [
      for (final f in _map.fuelTypes)
        if (s.fuelPrices[f.slug] case final price?)
          MarketFuelPrice(
            fuelType: f,
            price: MockMappers.money(price),
            isCheapest: _map.isCheapestFuel(s, f.slug),
          ),
    ];
  }

  @override
  Future<EvaluationResult> evaluate(int id, int rating) async {
    final m = _map.mockMarket(id);
    if (m == null) {
      throw const ApiException(statusCode: 404, message: 'Não encontrado');
    }
    final prefs = await SharedPreferences.getInstance();
    final previous = prefs.getInt('mock.eval.$id');
    await prefs.setInt('mock.eval.$id', rating);
    // Recalcula a média como o backend faria (uma avaliação por user).
    final count = m.ratingCount + (previous == null ? 1 : 0);
    final sum = m.rating * m.ratingCount - (previous ?? 0) + rating;
    return EvaluationResult(
      rating: rating,
      marketRating: double.parse((sum / count).toStringAsFixed(2)),
      marketRatingCount: count,
    );
  }
}
