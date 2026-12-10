import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/widgets/scanner_frame.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';
import 'package:helplocal_app/features/markets/application/markets_providers.dart';
import 'package:helplocal_app/features/markets/domain/market.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/markets/presentation/market_profile_screen.dart';
import 'package:latlong2/latlong.dart';

import 'devices.dart';
import 'test_utils.dart';

/// Correcções da revisão a posteriori do layout adaptativo (grupo 1,
/// itens 1 a 3).

class _Routes implements RouteService {
  @override
  Future<RouteResult> route(LatLng from, LatLng to) async =>
      RouteResult(distanceKm: 5.2, durationMin: 12, points: [from, to]);
}

dynamic _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)))
        .read(routerProvider);

/// O mapa tem animação contínua: pumps fixos em vez de `pumpAndSettle`.
Future<void> _pumps(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _open(
  WidgetTester tester, {
  TestDevice device = TestDevices.phone,
}) async {
  device.apply(tester);
  await pumpTestApp(
    tester,
    prefs: {
      ...testSessionPrefs,
      MockCartRepository.key: jsonEncode({'1': 2, '2': 1}),
    },
    overrides: [
      mapTilesEnabledProvider.overrideWith((ref) => false),
      routeServiceProvider.overrideWith((ref) => _Routes()),
    ],
  );
}

void main() {
  group('botão Voltar do sistema', () {
    for (final (name, path) in [
      ('Locais', AppRoutes.places),
      ('Compras', AppRoutes.cart),
      ('Notificações', AppRoutes.notifications),
      ('Perfil', AppRoutes.profile),
    ]) {
      testWidgets('na raiz de $name não rebenta', (tester) async {
        await _open(tester);
        _router(tester).go(path);
        await _pumps(tester);

        await tester.binding.handlePopRoute();
        await _pumps(tester);
        expect(tester.takeException(), isNull);
      });
    }

    for (final (state, load) in <(String, Future<List<Market>> Function())>[
      ('a carregar', () => Completer<List<Market>>().future),
      ('em erro', () => Future.error(StateError('sem rede'))),
    ]) {
      testWidgets('Fold5 aberto, Locais com os mercados $state: não rebenta', (
        tester,
      ) async {
        TestDevices.galaxyZFold5Inner.apply(tester);
        await pumpTestApp(
          tester,
          prefs: testSessionPrefs,
          overrides: [
            mapTilesEnabledProvider.overrideWith((ref) => false),
            nearbyMarketsProvider(null).overrideWith((ref) => load()),
          ],
        );
        _router(tester).go(AppRoutes.places);
        await _pumps(tester);
        // Sem mercados não há lista nem mapa — mas o Voltar tem de
        // funcionar na mesma.
        expect(find.byType(MarketPin), findsNothing);

        await tester.binding.handlePopRoute();
        await _pumps(tester);
        expect(tester.takeException(), isNull);
        // Deixa esgotar as repetições automáticas do pedido em erro.
        await tester.pump(const Duration(minutes: 2));
      });
    }

    testWidgets('com um detalhe aberto fecha o detalhe e volta ao mestre', (
      tester,
    ) async {
      await _open(tester);
      _router(tester).go(AppRoutes.notifications);
      await _pumps(tester);
      _router(tester).push(AppRoutes.notificationSettings);
      await _pumps(tester);
      expect(find.text('Permissões de notificações'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await _pumps(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Permissões de notificações'), findsNothing);
      expect(find.text('Notificações'), findsWidgets);
    });

    testWidgets('no telefone o detalhe entra com animação', (tester) async {
      await _open(tester);
      _router(tester).go(AppRoutes.profile);
      await tester.pumpAndSettle();
      _router(tester).push(AppRoutes.changePassword);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      // A meio da transição: o ecrã novo ainda não chegou ao sítio.
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pumpAndSettle();
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  group('folhas em tablets', () {
    const ipadLandscape = TestDevice('ipad11Landscape', 1194, 834, dpr: 2);
    const ipad13Landscape = TestDevice('ipad13Landscape', 1366, 1024, dpr: 2);

    for (final device in [ipadLandscape, ipad13Landscape]) {
      testWidgets('${device.name}: em "Avaliar" a 5.ª estrela é tocável', (
        tester,
      ) async {
        await _open(tester, device: device);
        _router(tester).push(AppRoutes.marketProfile(1));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Avaliar'));
        await tester.pumpAndSettle();

        // Só as estrelas da folha (o perfil por trás também tem estrelas).
        final stars = find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(IconButton),
        );
        expect(stars, findsNWidgets(5));
        // Cada estrela tem largura útil e todas cabem na folha.
        final sheet = tester.getRect(find.byType(BottomSheet));
        for (var i = 0; i < 5; i++) {
          final star = tester.getRect(stars.at(i));
          expect(star.width, greaterThan(40), reason: 'estrela ${i + 1}');
          expect(star.left, greaterThanOrEqualTo(sheet.left));
          expect(star.right, lessThanOrEqualTo(sheet.right));
        }
        await tester.tap(stars.last);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(
          find.descendant(
              of: find.byType(BottomSheet),
              matching: find.byIcon(Icons.star_rounded)),
          findsNWidgets(5),
          reason: 'a 5.ª estrela ficou marcada',
        );
        // Cada estrela tem nome para leitores de ecrã.
        for (final name in ['1 estrela', '2 estrelas', '5 estrelas']) {
          expect(find.byTooltip(name), findsOneWidget);
        }
      });

      testWidgets('${device.name}: as folhas (histórico, idioma, scanner, '
          '"Perto de") usam a largura da folha, com a margem da folha', (
        tester,
      ) async {
        await _open(tester, device: device);

        /// A folha tem a margem da folha (20 a toda a volta), não a da
        /// janela inteira, e por isso sobra largura útil para o conteúdo.
        void expectSheetMargin({required String reason}) {
          final sheet = find.byType(BottomSheet);
          final padded = find.descendant(
            of: sheet,
            matching: find.byWidgetPredicate((w) =>
                w is Padding && w.padding == const EdgeInsets.all(20)),
          );
          expect(padded, findsWidgets, reason: reason);
          final inner = tester.getSize(padded.first).width - 40;
          expect(inner, greaterThan(500), reason: '$reason: largura útil');
        }

        Future<void> closeSheet() async {
          Navigator.of(tester.element(find.byType(BottomSheet))).pop();
          await tester.pumpAndSettle();
        }

        // Histórico de comparações (Compras).
        _router(tester).go(AppRoutes.cart);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.history_rounded));
        await tester.pumpAndSettle();
        expectSheetMargin(reason: 'histórico');
        await closeSheet();

        // "Perto de" (Comparação).
        _router(tester).go(AppRoutes.compare);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('compare-origin-selector')));
        await tester.pumpAndSettle();
        // O título fica a 20 da borda do conteúdo da folha (com a margem
        // da janela ficava muito mais para dentro).
        final near = tester.getRect(find.text('Comparar perto de'));
        final nearColumn = tester.getRect(find
            .ancestor(
                of: find.text('Comparar perto de'),
                matching: find.byType(Column))
            .first);
        expect(near.left - nearColumn.left, closeTo(20, 1),
            reason: 'perto de');
        await closeSheet();

        // Scanner (Pesquisar).
        _router(tester).go(AppRoutes.search);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
        await tester.pump(const Duration(milliseconds: 600));
        final frame = tester.getRect(find.byType(ScannerFrame));
        expect(frame.width, greaterThan(200), reason: 'scanner');
        final scanSheet = tester.getRect(find.byType(BottomSheet));
        expect(frame.left, greaterThanOrEqualTo(scanSheet.left + 19));
        expect(frame.right, lessThanOrEqualTo(scanSheet.right - 19));
        await closeSheet();

        // Idioma (Perfil).
        _router(tester).push(AppRoutes.profile);
        await tester.pumpAndSettle();
        final language = find.text('Idioma');
        await tester.scrollUntilVisible(language, 200,
            scrollable: find.byType(Scrollable).last);
        await tester.tap(language);
        await tester.pumpAndSettle();
        expectSheetMargin(reason: 'idioma');
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('Locais: "Ver perfil" não apaga a rota desenhada', (
    tester,
  ) async {
    await _open(tester);
    _router(tester).go(AppRoutes.places);
    await _pumps(tester);

    await tester.tap(find.byType(MarketPin).hitTestable().first);
    await _pumps(tester);
    await tester.tap(find.text('Rota'));
    await _pumps(tester);
    expect(find.text('5.2 km · 12 min de carro'), findsOneWidget);
    expect(find.byType(PolylineLayer), findsOneWidget);
    final zoom = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera
        .zoom;

    await tester.tap(find.text('Ver perfil'));
    await _pumps(tester);
    expect(find.byType(MarketProfileScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _pumps(tester);
    expect(find.byType(MarketProfileScreen), findsNothing);
    expect(find.text('5.2 km · 12 min de carro'), findsOneWidget);
    expect(find.byType(PolylineLayer), findsOneWidget);
    expect(
      tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .mapController!
          .camera
          .zoom,
      zoom,
      reason: 'o zoom não foi forçado',
    );
  });
}
