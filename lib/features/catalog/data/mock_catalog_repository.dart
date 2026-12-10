import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../../../core/utils/format.dart';
import '../../markets/domain/market.dart';
import 'catalog_repository.dart';

/// Catálogo sobre o `db.json` — só em `flutter test`.
class MockCatalogRepository implements CatalogRepository {
  MockCatalogRepository(Ref ref) : _map = MockMappers(ref.read(mockDbProvider));

  final MockMappers _map;

  MockDb get _db => _map.db;

  @override
  Future<List<Category>> categories() async => _map.categories;

  @override
  Future<Paged<Product>> searchProducts({
    String? q,
    int? categoryId,
    String? ean,
    String? cursor,
  }) async {
    final folded = searchFold(q ?? '');
    final categoryName = categoryId == null
        ? null
        : _map.categories.where((c) => c.id == categoryId).firstOrNull?.name;
    final results = [
      for (final p in _db.products)
        if ((ean == null || p.ean == ean) &&
            (categoryName == null || p.category == categoryName) &&
            (folded.isEmpty ||
                searchFold('${p.name} ${p.brand} ${p.ean}').contains(folded)))
          _map.product(p),
    ];
    if (folded.isEmpty && ean == null) {
      results.sort((a, b) => a.name.compareTo(b.name));
    }
    return Paged(items: results);
  }

  @override
  Future<Product> product(int id) async {
    final p = _map.mockProduct(id);
    if (p == null) {
      throw const ApiException(statusCode: 404, message: 'Produto não encontrado');
    }
    return _map.product(p);
  }

  @override
  Future<ProductCompare> compareProduct(int id, {LatLng? origin}) async {
    final p = await product(id);
    final mock = _map.mockProduct(id)!;
    final offers = [
      for (final m in _db.markets)
        if (m.productPrices[mock.id] != null)
          Offer(
            market: _map.market(m, origin: origin, summary: true),
            price: MockMappers.money(m.productPrices[mock.id]!),
          ),
    ]..sort((a, b) => a.priceCents.compareTo(b.priceCents));
    return ProductCompare(
      product: p,
      offers: offers,
      cheapestMarketId: offers.firstOrNull?.market.id,
    );
  }
}
