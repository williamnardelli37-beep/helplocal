import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/core/widgets/market_logo.dart';
import 'package:helplocal_app/features/auth/domain/user.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/markets/application/markets_providers.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';
import 'package:latlong2/latlong.dart';

import 'test_utils.dart';

const _logo = 'http://test.local/storage/markets/zaffari.png';

Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(body: Center(child: child)),
  ),
);

Color? _headColor(WidgetTester tester) {
  final head = tester.widget<Container>(
    find
        .descendant(
          of: find.byType(MarketPin),
          matching: find.byType(Container),
        )
        .first,
  );
  return (head.decoration! as BoxDecoration).color;
}

Market _market(int id, String name, LatLng at) => Market(
  id: id,
  name: name,
  tradeName: name,
  type: MarketType.market,
  address: const Address(formatted: 'Caxias do Sul'),
  location: at,
  logoUrl: _logo,
);

void main() {
  group('MarketLogo', () {
    testWidgets('sem logo_url mostra o fallback', (tester) async {
      await _pump(
        tester,
        const MarketLogo(url: null, size: 40, fallback: Text('Z')),
      );
      expect(find.text('Z'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('descodifica ao tamanho mostrado e, se a imagem falhar, '
        'cai no fallback', (tester) async {
      await _pump(
        tester,
        const MarketLogo(url: _logo, size: 40, fallback: Text('Z')),
      );
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as ResizeImage;
      expect(provider.width, (40 * tester.view.devicePixelRatio).round());
      // Enquanto carrega já se vê a inicial (sem buraco no mapa).
      expect(find.text('Z'), findsOneWidget);

      // Nos widget tests a rede devolve 400: entra o errorBuilder.
      await tester.pumpAndSettle();
      expect(find.text('Z'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('MarketPin', () {
    testWidgets('sem logótipo: inicial no círculo da cor do pin', (
      tester,
    ) async {
      await _pump(tester, const MarketPin(label: 'zaffari'));
      expect(find.text('Z'), findsOneWidget);
      expect(find.byType(MarketLogo), findsNothing);
      expect(_headColor(tester), AppColors.ink);
    });

    testWidgets('com logótipo: anel na cor do pin (verde no mais barato)', (
      tester,
    ) async {
      await _pump(tester, const MarketPin(label: 'Zaffari', logoUrl: _logo));
      expect(find.byType(MarketLogo), findsOneWidget);
      expect(_headColor(tester), AppColors.ink);

      await _pump(
        tester,
        const MarketPin(label: 'Zaffari', logoUrl: _logo, best: true),
      );
      expect(_headColor(tester), AppColors.priceBest);
      await tester.pumpAndSettle();
      expect(find.text('Z'), findsOneWidget, reason: 'fallback se falhar');
    });
  });

  testWidgets('Locais: logótipos nos pins só com o mapa próximo', (
    tester,
  ) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      overrides: [
        mapTilesEnabledProvider.overrideWith((ref) => false),
        nearbyMarketsProvider(null).overrideWith(
          (ref) async => [
            _market(1, 'Zaffari', const LatLng(-29.168, -51.179)),
            _market(2, 'Carrefour', const LatLng(-29.175, -51.165)),
          ],
        ),
      ],
    );
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Locais'),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }

    List<String?> logos() => [
      for (final p in tester.widgetList<MarketPin>(find.byType(MarketPin)))
        p.logoUrl,
    ];
    Future<void> zoomTo(double zoom) async {
      final controller = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!;
      controller.move(controller.camera.center, zoom);
      await tester.pump();
      await tester.pump(); // o post-frame troca os pins
    }

    expect(logos(), [_logo, _logo], reason: 'zoom inicial 13');

    await zoomTo(11); // afastado: os pins sobrepõem-se
    expect(logos(), [null, null]);

    await zoomTo(13);
    expect(logos(), [_logo, _logo]);
  });

  testWidgets('Locais: tecto de logótipos no mapa e pins com nome para o '
      'leitor de ecrã', (tester) async {
    final handle = tester.ensureSemantics();
    // 60 mercados com logótipo, todos à vista, por ordem de distância.
    final many = [
      for (var i = 0; i < 60; i++)
        _market(
          i + 1,
          'Mercado ${i + 1}',
          LatLng(-29.168 + (i ~/ 10) * 0.004, -51.179 + (i % 10) * 0.004),
        ),
    ];
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      overrides: [
        mapTilesEnabledProvider.overrideWith((ref) => false),
        nearbyMarketsProvider(null).overrideWith((ref) async => many),
      ],
    );
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Locais')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }

    final pins = tester.widgetList<MarketPin>(find.byType(MarketPin)).toList();
    expect(pins.length, greaterThan(40), reason: 'a maioria está à vista');
    final withLogo = pins.where((p) => p.logoUrl != null).map((p) => p.label);
    expect(withLogo.length, lessThanOrEqualTo(40));
    // São os mais próximos (os primeiros da lista), não uns quaisquer.
    expect(withLogo, everyElement(isIn([
      for (var i = 0; i < 40; i++) 'Mercado ${i + 1}',
    ])));

    // Com logótipo, o pin continua a ter o nome do mercado e é um botão.
    final node = tester.getSemantics(find.bySemanticsLabel('Mercado 1'));
    expect(node.label, 'Mercado 1');
    expect(node.flagsCollection.isButton, isTrue);
    handle.dispose();
  });
}
