import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/mock/mock_db.dart';
import '../../../core/mock/mock_mappers.dart';
import '../../../core/utils/money.dart';
import 'compare_repository.dart';

/// Comparação sobre o `db.json` — só em `flutter test`. Mesma regra do
/// `BasketComparator` do backend: `available_items` desc, `total` asc,
/// somas em centavos.
class MockCompareRepository implements CompareRepository {
  MockCompareRepository(Ref ref)
      : _map = MockMappers(ref.read(mockDbProvider));

  final MockMappers _map;

  /// Reutilizado pelo carrinho mock (`GET /cart/totals`).
  Comparison compareSync(List<CompareItem> items, {LatLng? origin}) {
    final totals = <MarketTotal>[];
    for (final m in _map.db.markets) {
      var cents = 0;
      var available = 0;
      final missing = <MissingItem>[];
      for (final item in items) {
        final mock = _map.mockProduct(item.productId);
        final price = mock == null ? null : m.productPrices[mock.id];
        if (mock == null) continue;
        if (price == null) {
          missing.add(MissingItem(id: item.productId, name: mock.name));
        } else {
          available++;
          cents += (price * 100).round() * item.quantity;
        }
      }
      // Contrato v1.1: só mercados com pelo menos um dos itens.
      if (available == 0) continue;
      totals.add(MarketTotal(
        market: _map.market(m, origin: origin, summary: true),
        total: centsToMoney(cents),
        availableItems: available,
        missingItems: missing,
      ));
    }
    totals.sort((a, b) {
      final byAvailable = b.availableItems.compareTo(a.availableItems);
      return byAvailable != 0 ? byAvailable : a.totalCents.compareTo(b.totalCents);
    });
    return Comparison(
      // Contrato v1.1: linhas distintas, não soma de quantidades.
      itemsCount: items.length,
      totals: totals,
      cheapestMarketId: totals.firstOrNull?.market.id,
    );
  }

  @override
  Future<Comparison> compare(List<CompareItem> items,
          {LatLng? origin}) async =>
      compareSync(items, origin: origin);
}
