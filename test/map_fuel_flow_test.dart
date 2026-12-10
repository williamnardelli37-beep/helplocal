import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/features/map/application/gps_service.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/map/presentation/widgets/map_tools_fab.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_utils.dart';

/// RouteService falso — evita rede nos testes e conta as chamadas.
class _FakeRouteService implements RouteService {
  int calls = 0;

  @override
  Future<RouteResult> route(LatLng from, LatLng to) async {
    calls++;
    return RouteResult(distanceKm: 5.2, durationMin: 12, points: [from, to]);
  }
}

/// GPS falso — posições emitidas pelo teste.
class _FakeGps implements GpsService {
  _FakeGps({this.granted = true, required this.first});

  final bool granted;
  final LatLng first;
  final _positions = StreamController<LatLng>.broadcast();

  void emit(LatLng p) => _positions.add(p);

  @override
  Future<GpsAccess> access() async =>
      await requestAccess() ? GpsAccess.granted : GpsAccess.denied;

  @override
  Future<void> openSettings(GpsAccess reason) async {}

  @override
  Future<bool> requestAccess() async => granted;

  @override
  Future<LatLng> current() async => first;

  @override
  Stream<LatLng> watch() => _positions.stream;
}

// Centro de Caxias do Sul — a ~1 km do endereço registado do utilizador.
const _gpsStart = LatLng(-29.1685, -51.1795);

Future<void> _pumpMapApp(
  WidgetTester tester, {
  _FakeGps? gps,
  _FakeRouteService? routes,
}) async {
  tester.binding.platformDispatcher.localesTestValue = [const Locale('pt')];
  addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
  usePhoneByDefault(tester);
  SharedPreferences.setMockInitialValues(testSessionPrefs);
  seedTestTokens();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...testOverrides(),
        mapTilesEnabledProvider.overrideWith((ref) => false),
        routeServiceProvider
            .overrideWith((ref) => routes ?? _FakeRouteService()),
        gpsServiceProvider
            .overrideWith((ref) => gps ?? _FakeGps(first: _gpsStart)),
      ],
      child: const HelpLocalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Offset _dotCenter(WidgetTester tester) =>
    tester.getCenter(find.byType(PulsingLocationDot));

Future<void> _tapGps(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.my_location_rounded));
  await _pumpMap(tester);
}

/// O mapa tem animação contínua (localização pulsante) — settle nunca
/// estabiliza; usar pumps fixos.
Future<void> _pumpMap(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _openPlaces(WidgetTester tester) async {
  await tester.tap(find.descendant(
      of: find.byType(NavigationBar), matching: find.text('Locais')));
  await _pumpMap(tester);
}

void main() {
  testWidgets('mapa mostra os 14 estabelecimentos e a localização',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);

    // O mapa faz culling de markers fora do viewport — exige-se a
    // maioria visível, não os 14 exactos.
    expect(find.byType(MarketPin).evaluate().length, greaterThan(9));
    expect(find.byType(PulsingLocationDot), findsOneWidget);
    expect(find.text('Mercados'), findsOneWidget);
    expect(find.text('Postos'), findsOneWidget);
  });

  testWidgets('filtro Postos esconde os mercados', (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);
    final before = find.byType(MarketPin).evaluate().length;

    await tester.tap(find.text('Mercados'));
    await _pumpMap(tester);

    final after = find.byType(MarketPin).evaluate().length;
    expect(after, lessThan(before));
    expect(after, lessThanOrEqualTo(7));
    expect(after, greaterThan(0));
  });

  testWidgets('seleccionar um pin abre o cartão e a rota OSRM aparece',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);

    await tester.tap(find.byType(MarketPin).first);
    await _pumpMap(tester);

    expect(find.text('Rota'), findsOneWidget);
    expect(find.text('Ver perfil'), findsOneWidget);

    await tester.tap(find.text('Rota'));
    await _pumpMap(tester);

    expect(find.text('5.2 km · 12 min de carro'), findsOneWidget);
  });

  testWidgets('GPS: a câmara segue a posição até o utilizador arrastar',
      (tester) async {
    final gps = _FakeGps(first: _gpsStart);
    await _pumpMapApp(tester, gps: gps);
    await _openPlaces(tester);

    await _tapGps(tester);
    // Em modo GPS o FAB muda para "fixo" e o ponto fica centrado.
    expect(find.byIcon(Icons.gps_fixed_rounded), findsOneWidget);
    final mapCenter = tester.getCenter(find.byType(FlutterMap));
    expect((_dotCenter(tester) - mapCenter).distance, lessThan(2));

    // Anda ~500 m para norte: a câmara acompanha, o ponto continua
    // centrado.
    gps.emit(const LatLng(-29.1640, -51.1795));
    await _pumpMap(tester);
    expect((_dotCenter(tester) - mapCenter).distance, lessThan(2));

    // O utilizador arrasta o mapa → deixa de seguir.
    await tester.drag(find.byType(FlutterMap), const Offset(0, 120));
    await _pumpMap(tester);
    final afterDrag = _dotCenter(tester);

    gps.emit(const LatLng(-29.1600, -51.1795));
    await _pumpMap(tester);
    // O ponto moveu-se no ecrã porque a câmara ficou onde o utilizador
    // a deixou.
    expect((_dotCenter(tester) - afterDrag).distance, greaterThan(20));
  });

  testWidgets('GPS: o marcador desliza entre leituras em vez de saltar',
      (tester) async {
    final gps = _FakeGps(first: _gpsStart);
    await _pumpMapApp(tester, gps: gps);
    await _openPlaces(tester);
    await _tapGps(tester);

    // Sem seguimento da câmara, para medir o marcador no ecrã.
    await tester.drag(find.byType(FlutterMap), const Offset(0, 120));
    await _pumpMap(tester);
    final start = _dotCenter(tester);

    // ~500 m para norte: a animação dura 800 ms.
    gps.emit(const LatLng(-29.1640, -51.1795));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final mid = _dotCenter(tester);
    await tester.pump(const Duration(milliseconds: 700));
    final end = _dotCenter(tester);

    // Norte = para cima no ecrã (dy menor). A meio está entre os dois.
    expect(end.dy, lessThan(start.dy - 20));
    expect(mid.dy, lessThan(start.dy - 2));
    expect(mid.dy, greaterThan(end.dy + 2));
  });

  testWidgets('GPS: desligar volta ao endereço registado', (tester) async {
    final gps = _FakeGps(first: _gpsStart);
    await _pumpMapApp(tester, gps: gps);
    await _openPlaces(tester);
    final registered = _dotCenter(tester);

    await _tapGps(tester);
    expect(find.byIcon(Icons.gps_fixed_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.gps_fixed_rounded));
    await _pumpMap(tester);
    expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
    final afterStop = _dotCenter(tester);

    // Posições posteriores do stream já não contam: o ponto não mexe.
    gps.emit(const LatLng(-29.1600, -51.1795));
    await _pumpMap(tester);
    expect(_dotCenter(tester), afterStop);
    // E o ponto já não está onde o GPS o tinha posto (voltou ao endereço).
    expect(afterStop, isNot(registered));
  });

  testWidgets('GPS: permissão negada mantém o endereço e avisa',
      (tester) async {
    await _pumpMapApp(
        tester, gps: _FakeGps(granted: false, first: _gpsStart));
    await _openPlaces(tester);

    await _tapGps(tester);
    expect(find.text('Sem permissão de localização — usando seu endereço'),
        findsOneWidget);
    expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
    expect(find.byIcon(Icons.gps_fixed_rounded), findsNothing);
  });

  testWidgets('GPS: a rota é refeita quando o utilizador se afasta 100 m',
      (tester) async {
    final gps = _FakeGps(first: _gpsStart);
    final routes = _FakeRouteService();
    await _pumpMapApp(tester, gps: gps, routes: routes);
    await _openPlaces(tester);
    await _tapGps(tester);

    // Com zoom 15 centrado no GPS, só alguns pins estão no ecrã.
    await tester.tap(find.byType(MarketPin).hitTestable().first);
    await _pumpMap(tester);
    await tester.tap(find.text('Rota'));
    await _pumpMap(tester);
    expect(routes.calls, 1);

    // 30 m: abaixo do limiar, não refaz.
    gps.emit(const LatLng(-29.16823, -51.1795));
    await _pumpMap(tester);
    expect(routes.calls, 1);

    // ~500 m: refaz a rota a partir da nova posição.
    gps.emit(const LatLng(-29.1640, -51.1795));
    await _pumpMap(tester);
    expect(routes.calls, 2);
    expect(find.text('5.2 km · 12 min de carro'), findsOneWidget);
  });

  testWidgets('ferramentas: menu abre, zoom in aproxima e fecha ao tocar',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);

    // Fechado: etiquetas não são tocáveis.
    expect(find.text('Aproximar').hitTestable(), findsNothing);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await _pumpMap(tester);
    expect(find.text('Aproximar').hitTestable(), findsOneWidget);
    expect(find.text('Satélite').hitTestable(), findsOneWidget);
    expect(find.text('Trânsito (em breve)').hitTestable(), findsOneWidget);

    // Dois pins perto do centro (continuam no ecrã depois do zoom): a
    // distância entre eles duplica com zoom +1, seja qual for o centro
    // exacto da câmara. O pin desenha só a inicial, por isso
    // identifica-se pelo `label` do widget — só nomes únicos na base.
    final labelCounts = <String, int>{};
    for (final m in [...testDb.markets, ...testDb.fuelStations]) {
      labelCounts[m.tradeName] = (labelCounts[m.tradeName] ?? 0) + 1;
    }
    final mapCenter = tester.getCenter(find.byType(FlutterMap));
    Finder pinNamed(String label) => find.byWidgetPredicate(
        (w) => w is MarketPin && w.label == label);
    final near = <String>[];
    for (final e in find.byType(MarketPin).hitTestable().evaluate()) {
      final w = e.widget as MarketPin;
      if (labelCounts[w.label] != 1) continue;
      final d = (tester.getCenter(find.byWidget(w)) - mapCenter).distance;
      if (d < 150) near.add(w.label);
    }
    expect(near.length, greaterThanOrEqualTo(2));
    double gap() =>
        (tester.getCenter(pinNamed(near[0])) -
                tester.getCenter(pinNamed(near[1])))
            .distance;
    final before = gap();

    await tester.tap(find.byIcon(Icons.add_rounded));
    await _pumpMap(tester);
    // Zoom mantém o menu aberto.
    expect(find.text('Aproximar').hitTestable(), findsOneWidget);
    expect(gap() / before, closeTo(2, 0.05));

    // Tocar no mapa (zona livre, longe do menu) fecha o menu.
    await tester.tapAt(mapCenter + const Offset(-120, -120));
    await _pumpMap(tester);
    expect(find.text('Aproximar').hitTestable(), findsNothing);
  });

  testWidgets('ferramentas: pesquisar um posto selecciona-o no mapa',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await _pumpMap(tester);
    // A barra inferior também tem um ícone de pesquisa.
    await tester.tap(find.descendant(
        of: find.byType(MapToolsFab),
        matching: find.byIcon(Icons.search_rounded)));
    await _pumpMap(tester);

    expect(find.text('Pesquisar no mapa'), findsWidgets);
    await tester.enterText(find.byType(TextField), 'shell');
    await _pumpMap(tester);
    // A folha mostra o nome fantasia (a pesquisa continua a aceitar os dois).
    expect(find.text('Shell'), findsOneWidget);
    expect(find.text('Ipiranga'), findsNothing);

    await tester.tap(find.text('Shell'));
    await _pumpMap(tester);
    // Folha fechada, cartão do posto aberto com rota disponível.
    expect(find.byType(TextField), findsNothing);
    // O cartão mostra o nome fantasia, não a razão social.
    expect(find.text('Shell'), findsOneWidget);
    expect(find.text('Rota'), findsOneWidget);
  });

  testWidgets('ferramentas: satélite troca os tiles e a atribuição',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);
    expect(find.textContaining('OpenStreetMap'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.tune_rounded));
    await _pumpMap(tester);
    await tester.tap(find.byIcon(Icons.satellite_alt_rounded));
    await _pumpMap(tester);

    expect(find.textContaining('Esri'), findsOneWidget);
    expect(find.textContaining('OpenStreetMap'), findsNothing);
    // Menu fechou; ao reabrir, a acção passa a "Mapa normal".
    expect(find.text('Mapa normal').hitTestable(), findsNothing);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await _pumpMap(tester);
    expect(find.text('Mapa normal').hitTestable(), findsOneWidget);
  });

  testWidgets('atribuição do mapa fica sempre visível, por baixo do cartão',
      (tester) async {
    await _pumpMapApp(tester);
    await _openPlaces(tester);
    final attribution = find.textContaining('OpenStreetMap');
    final mapBottom = tester.getBottomRight(find.byType(FlutterMap)).dy;
    final before = tester.getRect(attribution);
    expect(before.bottom, lessThanOrEqualTo(mapBottom));

    await tester.tap(find.byType(MarketPin).hitTestable().first);
    await _pumpMap(tester);

    // O cartão empilha-se por cima da atribuição, sem a tapar.
    final after = tester.getRect(attribution);
    expect(attribution.hitTestable(), findsOneWidget);
    expect(after.top, greaterThanOrEqualTo(tester.getBottomLeft(find.text('Rota')).dy));
    expect(after.bottom, lessThanOrEqualTo(mapBottom));

    // Fechar o cartão devolve a atribuição ao sítio.
    await tester.tapAt(tester.getCenter(find.byType(FlutterMap)) +
        const Offset(-120, -120));
    await _pumpMap(tester);
    expect(tester.getRect(attribution), before);
  });

  testWidgets('ecrã de combustível ordena os postos por preço',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // Atalho Combustível na home.
    await tester.tap(find.text('Combustível'));
    await tester.pumpAndSettle();

    expect(find.text('Gasolina comum'), findsOneWidget);
    // Shell tem o factor mais baixo — vence sempre.
    expect(find.text('MAIS BARATO'), findsOneWidget);
    final shell = tester.getTopLeft(find.text('Shell'));
    final ipiranga = tester.getTopLeft(find.text('Ipiranga'));
    // O vencedor não tem diferença; os restantes mostram quanto a mais.
    expect(find.textContaining('+R\$'), findsWidgets);
    final firstDelta = tester.getTopLeft(find.textContaining('+R\$').first);
    expect(firstDelta.dy, greaterThan(shell.dy + 40));
    expect(shell.dy < ipiranga.dy, isTrue);

    // Trocar de combustível mantém a ordenação (Shell continua primeiro).
    // O chip Etanol está fora do ecrã na lista horizontal — drag primeiro.
    await tester.drag(
        find.text('Gasolina comum'), const Offset(-350, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Etanol'));
    await tester.pumpAndSettle();
    expect(find.text('MAIS BARATO'), findsOneWidget);
  });
}
