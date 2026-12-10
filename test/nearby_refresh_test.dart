import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/features/markets/data/markets_repository.dart';
import 'package:helplocal_app/features/markets/data/mock_markets_repository.dart';
import 'package:latlong2/latlong.dart';

import 'test_utils.dart';

/// O admin suspende o Sam's Club (id 6) a meio da sessão: a API deixa de o
/// devolver (contrato v1.2).
class _SuspendableMarkets extends MockMarketsRepository {
  _SuspendableMarkets(super.ref);

  static bool samsSuspended = false;
  static bool offline = false;

  @override
  Future<List<Market>> nearby(LatLng origin,
      {double radiusKm = 15, MarketType? type}) async {
    if (offline) throw const NetworkException();
    final all = await super.nearby(origin, radiusKm: radiusKm, type: type);
    return [for (final m in all) if (!(samsSuspended && m.id == 6)) m];
  }
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    _SuspendableMarkets.samsSuspended = false;
    _SuspendableMarkets.offline = false;
  });

  testWidgets('mercado suspenso sai da home ao voltar ao separador Início',
      (tester) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(markets: (ref) => _SuspendableMarkets(ref)),
    );
    expect(find.text("Sam's Club"), findsOneWidget);

    _SuspendableMarkets.samsSuspended = true;
    await _tapTab(tester, 'Compras');
    await _tapTab(tester, 'Início');

    expect(find.text("Sam's Club"), findsNothing);
    // Os seguintes mais próximos continuam lá — sem reiniciar a app.
    expect(find.text('Zaffari'), findsOneWidget);
  });

  testWidgets('pull-to-refresh na home refaz o pedido', (tester) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(markets: (ref) => _SuspendableMarkets(ref)),
    );
    expect(find.text("Sam's Club"), findsOneWidget);

    _SuspendableMarkets.samsSuspended = true;
    await tester.drag(find.text('MERCADOS PERTO DE VOCÊ'), const Offset(0, 400));
    await tester.pumpAndSettle();

    expect(find.text("Sam's Club"), findsNothing);
  });

  testWidgets('refresh falhado mantém a lista e avisa, sem excepção solta',
      (tester) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(markets: (ref) => _SuspendableMarkets(ref)),
    );
    expect(find.text("Sam's Club"), findsOneWidget);

    _SuspendableMarkets.offline = true;
    await tester.drag(find.text('MERCADOS PERTO DE VOCÊ'), const Offset(0, 400));
    // Vários frames: o RefreshIndicator só chama o onRefresh depois de a
    // animação de encaixe assentar.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    // Enquanto o Riverpod volta a tentar (retry automático de Exceptions),
    // a lista não dá lugar ao spinner.
    expect(find.text("Sam's Club"), findsOneWidget);
    // O future só falharia esgotadas as tentativas: o pull-to-refresh
    // desiste aos 8 s e avisa.
    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(milliseconds: 500));

    // A lista anterior continua no ecrã; nada de ecrã de erro.
    expect(find.text("Sam's Club"), findsOneWidget);
    expect(find.text('Tentar novamente'), findsNothing);
    expect(find.text('Não foi possível carregar. Verifique a ligação.'),
        findsOneWidget);
    expect(tester.takeException(), isNull);

    // Voltar ao separador também não derruba a home.
    await _tapTab(tester, 'Compras');
    await _tapTab(tester, 'Início');
    expect(find.text("Sam's Club"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
