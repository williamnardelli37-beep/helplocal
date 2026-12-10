import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/paged.dart';
import '../../map/application/nearby_origin.dart';
import '../data/markets_repository.dart';

/// Mercados próximos (home) ou pins (mapa): com origem usa `/nearby`
/// (raio 15 km); sem origem cai em `/markets` sem distância.
///
/// A home e o separador Locais vivem no `IndexedStack` da shell e nunca
/// são desmontados, por isso `autoDispose` sozinho não chega: a shell
/// invalida este provider ao seleccionar esses separadores e ao voltar do
/// segundo plano, e a home tem pull-to-refresh (contrato v1.2: um mercado
/// suspenso desaparece na próxima leitura).
final nearbyMarketsProvider = FutureProvider.autoDispose
    .family<List<Market>, MarketType?>((ref, type) async {
  final repo = ref.watch(marketsRepositoryProvider);
  final origin = ref.watch(nearbyOriginProvider);
  if (origin == null) return (await repo.markets(type: type)).items;
  return repo.nearby(origin, type: type);
});

/// Perfil do mercado/posto com avaliação optimista.
class MarketProfileController extends AsyncNotifier<Market> {
  MarketProfileController(this.marketId);

  final int marketId;

  @override
  Future<Market> build() => ref
      .watch(marketsRepositoryProvider)
      .market(marketId, origin: ref.watch(nearbyOriginProvider));

  /// `PUT /markets/{id}/evaluation`: actualiza `rating`/`rating_count`
  /// a partir da resposta. Lança `ApiException(403 email_unverified)`
  /// se o email não estiver confirmado.
  Future<void> rate(int stars) async {
    final result =
        await ref.read(marketsRepositoryProvider).evaluate(marketId, stars);
    final current = state.value;
    if (current == null) return;
    state = AsyncData(current.copyWith(
      rating: result.marketRating,
      ratingCount: result.marketRatingCount,
      myEvaluation: result.rating,
    ));
  }
}

/// `autoDispose`: sair do perfil descarta o estado; voltar refaz o pedido
/// (preços importados no painel aparecem sem reiniciar a app).
final marketProfileProvider = AsyncNotifierProvider.autoDispose
    .family<MarketProfileController, Market, int>(MarketProfileController.new);

/// Filtro da lista de preços de um estabelecimento.
typedef PricesQuery = ({int marketId, String q, String sort, bool onlyCheapest});

final marketPricesProvider = FutureProvider.autoDispose
    .family<Paged<MarketPrice>, PricesQuery>((ref, query) => ref
        .watch(marketsRepositoryProvider)
        .prices(query.marketId,
            q: query.q, sort: query.sort, onlyCheapest: query.onlyCheapest));

final marketFuelPricesProvider =
    FutureProvider.autoDispose.family<List<MarketFuelPrice>, int>(
        (ref, id) => ref.watch(marketsRepositoryProvider).fuelPrices(id));
