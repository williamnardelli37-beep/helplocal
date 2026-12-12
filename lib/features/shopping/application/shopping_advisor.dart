import 'package:latlong2/latlong.dart';

import '../../compare/domain/comparison.dart';

/// Regras compartilhadas da análise de compras.
/// Só recomenda mercados que tenham todos os itens do carrinho; preço é o
/// critério principal e distância desempata quando os totais são iguais.
class ShoppingAdvice {
  const ShoppingAdvice({required this.market, required this.distanceKm,
    required this.completeMarkets, required this.incompleteMarkets});

  final MarketTotal? market;
  final double? distanceKm;
  final int completeMarkets;
  final int incompleteMarkets;

  bool get hasRecommendation => market != null;
}

class ShoppingAdvisor {
  const ShoppingAdvisor._();

  static ShoppingAdvice analyze(Comparison comparison, LatLng? origin) {
    final complete = comparison.totals.where((t) => t.isComplete).toList();
    final incomplete = comparison.totals.length - complete.length;
    if (complete.isEmpty) {
      return ShoppingAdvice(market: null, distanceKm: null,
        completeMarkets: 0, incompleteMarkets: incomplete);
    }

    double? distance(MarketTotal total) => total.market.distanceFrom(origin);
    complete.sort((a, b) {
      final byPrice = a.totalCents.compareTo(b.totalCents);
      if (byPrice != 0) return byPrice;
      final da = distance(a);
      final db = distance(b);
      if (da == null) return db == null ? 0 : 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

    final best = complete.first;
    return ShoppingAdvice(market: best, distanceKm: distance(best),
      completeMarkets: complete.length, incompleteMarkets: incomplete);
  }
}
