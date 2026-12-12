import '../../../core/utils/money.dart';
import '../../../core/utils/price_rank.dart';
import '../../markets/domain/market.dart';

/// Item pedido a `POST /compare` (produto + quantidade).
class CompareItem {
  const CompareItem({required this.productId, required this.quantity});

  final int productId;
  final int quantity;

  Map<String, dynamic> toJson() =>
      {'product_id': productId, 'quantity': quantity};

  /// Chave canónica e estável (ordenada por produto) para providers
  /// `family` e cache: `"12:2,15:1"`.
  static String keyOf(Iterable<CompareItem> items) {
    final sorted = [...items]
      ..sort((a, b) => a.productId.compareTo(b.productId));
    return [for (final i in sorted) '${i.productId}:${i.quantity}'].join(',');
  }

  static List<CompareItem> fromKey(String key) => [
        for (final part in key.split(','))
          if (part.contains(':'))
            CompareItem(
              productId: int.parse(part.split(':')[0]),
              quantity: int.parse(part.split(':')[1]),
            ),
      ];
}

class MissingItem {
  const MissingItem({required this.id, required this.name});

  factory MissingItem.fromJson(Map<String, dynamic> json) => MissingItem(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String,
      );

  final int id;
  final String name;
}

/// Total do cabaz num mercado.
class MarketTotal {
  const MarketTotal({
    required this.market,
    required this.total,
    required this.availableItems,
    this.missingItems = const [],
  });

  factory MarketTotal.fromJson(Map<String, dynamic> json) => MarketTotal(
        market: Market.fromJson(json['market'] as Map<String, dynamic>),
        total: json['total'] as String,
        availableItems: (json['available_items'] as num?)?.toInt() ?? 0,
        missingItems: [
          for (final m in (json['missing_items'] as List?) ?? const [])
            MissingItem.fromJson(m as Map<String, dynamic>),
        ],
      );

  final Market market;

  /// `"82.15"`.
  final String total;
  final int availableItems;
  final List<MissingItem> missingItems;

  int get totalCents => moneyToCents(total);
  bool get isComplete => missingItems.isEmpty;
}

/// Recurso `comparison`: `totals` já ordenados pelo servidor
/// (`available_items` desc, `total` asc).
class Comparison {
  const Comparison({
    required this.itemsCount,
    required this.totals,
    this.cheapestMarketId,
  });

  factory Comparison.fromJson(Map<String, dynamic> json) => Comparison(
        itemsCount: (json['items_count'] as num?)?.toInt() ?? 0,
        totals: [
          for (final t in json['totals'] as List)
            MarketTotal.fromJson(t as Map<String, dynamic>),
        ],
        cheapestMarketId: (json['cheapest_market_id'] as num?)?.toInt(),
      );

  final int itemsCount;
  final List<MarketTotal> totals;
  final int? cheapestMarketId;

  /// Totais que se podem comparar entre si: só os cabazes completos. Um
  /// cabaz com itens em falta soma menos produtos — o seu total não é
  /// comparável (nem "mais barato", nem base para diferenças).
  Iterable<MarketTotal> get _complete => totals.where((t) => t.isComplete);

  /// O mercado mais barato entre os cabazes completos — pelo valor, não
  /// pela posição na lista; `null` se nenhum cabaz está completo. Em
  /// empate, o primeiro dos empatados pela ordem do servidor.
  MarketTotal? get bestTotal {
    MarketTotal? best;
    for (final t in _complete) {
      if (best == null || t.totalCents < best.totalCents) best = t;
    }
    return best;
  }

  /// O total mais baixo entre os cabazes completos; `null` se não há
  /// nenhum.
  int? get bestTotalCents => bestTotal?.totalCents;

  /// "Você economiza": o mais caro − o mais barato entre os cabazes
  /// completos, em centavos. `0` se não houver dois.
  int get savingsCents {
    final complete = _complete.map((t) => t.totalCents).toList();
    if (complete.length < 2) return 0;
    final max = complete.reduce((a, b) => a > b ? a : b);
    return max - bestTotalCents!;
  }

  /// Lugar de cada total, pela ordem de [totals]: calculado pelo valor
  /// (não pela posição nem por `cheapest_market_id`) e só entre cabazes
  /// completos.
  List<PriceRank> get ranks => rankPrices([
        for (final t in totals) t.isComplete ? t.totalCents : null,
      ]);

  /// Quanto [total] custa a mais do que o mais barato, em centavos.
  /// `null` se não se pode comparar (cabaz incompleto, nenhum completo)
  /// ou se não custa mais (é o mais barato, ou está empatado).
  int? deltaCents(MarketTotal total) {
    final best = bestTotalCents;
    if (best == null || !total.isComplete) return null;
    final diff = total.totalCents - best;
    return diff > 0 ? diff : null;
  }
}
