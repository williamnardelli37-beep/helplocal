import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/features/auth/domain/user.dart';
import 'package:helplocal_app/features/compare/domain/comparison.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';
import 'package:helplocal_app/features/shopping/application/shopping_advisor.dart';
import 'package:latlong2/latlong.dart';

MarketTotal total({required int id, required String price,
    double? distance, List<MissingItem> missing = const []}) {
  return MarketTotal(
    market: Market(
      id: id,
      name: 'Mercado $id',
      tradeName: 'Mercado $id',
      type: MarketType.market,
      address: const Address(),
      location: const LatLng(0, 0),
      distanceKm: distance,
    ),
    total: price,
    availableItems: 2 - missing.length,
    missingItems: missing,
  );
}

void main() {
  test('recomenda o menor preço somente entre cestas completas', () {
    final result = ShoppingAdvisor.analyze(
      Comparison(itemsCount: 2, totals: [
        total(id: 1, price: '20.00', distance: 1),
        total(id: 2, price: '18.50', distance: 8),
        total(id: 3, price: '10.00', distance: 0,
            missing: [const MissingItem(id: 9, name: 'Leite')]),
      ]),
      null,
    );
    expect(result.market?.market.id, 2);
    expect(result.completeMarkets, 2);
    expect(result.incompleteMarkets, 1);
  });

  test('usa distância somente para desempatar preços iguais', () {
    final result = ShoppingAdvisor.analyze(
      Comparison(itemsCount: 2, totals: [
        total(id: 1, price: '20.00', distance: 5),
        total(id: 2, price: '20.00', distance: 2),
      ]),
      null,
    );
    expect(result.market?.market.id, 2);
    expect(result.distanceKm, 2);
  });

  test('não recomenda mercado quando todas as cestas estão incompletas', () {
    final result = ShoppingAdvisor.analyze(
      Comparison(itemsCount: 2, totals: [
        total(id: 1, price: '10.00', missing: [
          const MissingItem(id: 9, name: 'Leite'),
        ]),
      ]),
      const LatLng(0, 0),
    );
    expect(result.hasRecommendation, isFalse);
    expect(result.incompleteMarkets, 1);
  });
}
