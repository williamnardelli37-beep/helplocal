import 'package:helplocal_app/core/widgets/market_summary_card.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/features/markets/data/markets_repository.dart';
import 'package:helplocal_app/features/markets/data/mock_markets_repository.dart';
import 'package:latlong2/latlong.dart';

import 'test_utils.dart';

/// Mercado 1 (Zaffari) foi suspenso entretanto: a API responde 404.
class _SuspendedZaffari extends MockMarketsRepository {
  _SuspendedZaffari(super.ref);

  @override
  Future<Market> market(int id, {LatLng? origin}) {
    if (id == 1) {
      throw const ApiException(
          statusCode: 404, message: 'Não encontrado', code: 'not_found');
    }
    return super.market(id, origin: origin);
  }
}

void main() {
  testWidgets('perfil de mercado não activo mostra "indisponível" sem crash',
      (tester) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(markets: (ref) => _SuspendedZaffari(ref)),
    );

    // Abre o perfil directamente (ex.: deep link ou cartão em cache).
    final container = ProviderScope.containerOf(
        tester.element(find.byType(HelpLocalApp)));
    container.read(routerProvider).push(AppRoutes.marketProfile(1));
    await tester.pumpAndSettle();

    expect(find.text('Estabelecimento indisponível'), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);
    expect(tester.takeException(), isNull);

    // Outros mercados continuam a abrir normalmente.
    container.read(routerProvider).push(AppRoutes.marketProfile(6));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
          of: find.byType(MarketSummaryCard), matching: find.text("Sam's Club")),
      findsOneWidget,
    );
  });
}
