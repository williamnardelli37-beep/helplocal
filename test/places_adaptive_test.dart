import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/markets/presentation/market_profile_screen.dart';

import 'devices.dart';
import 'test_utils.dart';

/// M3 do plano adaptativo: Locais em mestre-detalhe (checkpoint AD2).

/// O mapa tem animação contínua (localização pulsante): pumps fixos.
Future<void> _pumpMap(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _open(WidgetTester tester, TestDevice device) async {
  device.apply(tester);
  await pumpTestApp(
    tester,
    prefs: testSessionPrefs,
    overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
  );
  _router(tester).go(AppRoutes.places);
  await _pumpMap(tester);
}

GoRouterLike _router(WidgetTester tester) => GoRouterLike(
  ProviderScope.containerOf(
    tester.element(find.byType(HelpLocalApp)),
  ).read(routerProvider),
);

/// Só o necessário do GoRouter sem importar go_router no teste.
class GoRouterLike {
  GoRouterLike(this._r);
  final dynamic _r;
  void go(String path) => _r.go(path);
}

MapCamera _camera(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

final _list = find.byKey(const Key('places-list'));

void main() {
  testWidgets('telefone: só o mapa, o seleccionado num cartão', (tester) async {
    await _open(tester, TestDevices.phone);
    expect(find.byType(FlutterMap), findsOneWidget);
    expect(_list, findsNothing);
  });

  testWidgets('iPad: lista à esquerda e mapa à direita', (tester) async {
    await _open(tester, TestDevices.ipad11Landscape);
    expect(_list, findsOneWidget);
    final list = tester.getRect(_list);
    final map = tester.getRect(find.byType(FlutterMap));
    expect(list.right, lessThanOrEqualTo(map.left));
  });

  testWidgets('Fold5 aberto: a lista cabe à esquerda da dobra', (tester) async {
    TestDevices.galaxyZFold5Inner.apply(tester);
    // Dobra vertical a meio do ecrã (aberto e plano), em pontos lógicos.
    tester.view.displayFeatures = [
      DisplayFeature(
        bounds: const Rect.fromLTWH(345, 0, 0, 829),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      ),
    ];
    addTearDown(tester.view.resetDisplayFeatures);
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
    );
    _router(tester).go(AppRoutes.places);
    await _pumpMap(tester);

    expect(tester.getRect(_list).right, moreOrLessEquals(345, epsilon: 1));
    expect(
      tester.getRect(find.byType(FlutterMap)).left,
      moreOrLessEquals(345, epsilon: 1),
    );
  });

  testWidgets('tocar na lista selecciona e voa para o pin; o perfil abre '
      'no painel e o mapa fica', (tester) async {
    await _open(tester, TestDevices.ipad11Landscape);
    final zoomBefore = _camera(tester).zoom;

    await tester.tap(
      find.descendant(of: _list, matching: find.text('Zaffari')),
    );
    await _pumpMap(tester);
    // O item seleccionado mostra as acções e o mapa aproximou.
    expect(
      find.descendant(of: _list, matching: find.text('Rota')),
      findsOneWidget,
    );
    expect(_camera(tester).zoom, greaterThan(zoomBefore));
    final camera = _camera(tester).center;

    await tester.tap(
      find.descendant(of: _list, matching: find.text('Ver perfil')),
    );
    await _pumpMap(tester);
    expect(find.byType(MarketProfileScreen), findsOneWidget);
    expect(find.byType(FlutterMap), findsOneWidget);
    // O perfil ocupa o painel da esquerda; o mapa não mexeu.
    expect(
      tester.getRect(find.byType(MarketProfileScreen)).right,
      lessThanOrEqualTo(tester.getRect(find.byType(FlutterMap)).left),
    );
    expect(_camera(tester).center, camera);

    // Voltar devolve a lista.
    await tester.tap(
      find.descendant(
        of: find.byType(MarketProfileScreen),
        matching: find.byType(BackButton),
      ),
    );
    await _pumpMap(tester);
    expect(find.byType(MarketProfileScreen), findsNothing);
    expect(_list, findsOneWidget);
  });

  testWidgets('abrir o dobrável com um mercado aberto: o perfil passa para o '
      'painel e o mapa mantém a câmara', (tester) async {
    await _open(tester, TestDevices.galaxyZFold5Cover);
    _router(tester).go(AppRoutes.placesMarket(1));
    await _pumpMap(tester);
    // Telefone: perfil por cima do mapa, a ocupar o ecrã.
    expect(find.byType(MarketProfileScreen), findsOneWidget);
    expect(
      tester.getRect(find.byType(MarketProfileScreen)).width,
      TestDevices.galaxyZFold5Cover.width,
    );
    final camera = _camera(tester);

    TestDevices.ipad11Landscape.apply(tester);
    await _pumpMap(tester);
    expect(find.byType(MarketProfileScreen), findsOneWidget);
    expect(
      tester.getRect(find.byType(MarketProfileScreen)).right,
      lessThanOrEqualTo(tester.getRect(find.byType(FlutterMap)).left),
    );
    expect(_camera(tester).center, camera.center);
    expect(_camera(tester).zoom, camera.zoom);

    // E ao voltar a dobrar, o perfil volta a ocupar o ecrã.
    TestDevices.galaxyZFold5Cover.apply(tester);
    await _pumpMap(tester);
    expect(
      tester.getRect(find.byType(MarketProfileScreen)).width,
      TestDevices.galaxyZFold5Cover.width,
    );
  });

  testWidgets('Flip meio aberto (Flex mode): mapa em cima, lista em baixo', (
    tester,
  ) async {
    TestDevices.flipOpen.apply(tester);
    tester.view.displayFeatures = [
      DisplayFeature(
        bounds: const Rect.fromLTWH(0, 460, 390, 0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    addTearDown(tester.view.resetDisplayFeatures);
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
    );
    _router(tester).go(AppRoutes.places);
    await _pumpMap(tester);

    final map = tester.getRect(find.byType(FlutterMap));
    final list = tester.getRect(_list);
    expect(map.bottom, moreOrLessEquals(460, epsilon: 1));
    expect(list.top, moreOrLessEquals(460, epsilon: 1));
  });

  testWidgets('tocar num pin selecciona o item da lista', (tester) async {
    await _open(tester, TestDevices.ipad11Landscape);
    expect(
      find.descendant(of: _list, matching: find.text('Rota')),
      findsNothing,
    );
    await tester.tap(find.byType(MarketPin).hitTestable().first);
    await _pumpMap(tester);
    expect(
      find.descendant(of: _list, matching: find.text('Rota')),
      findsOneWidget,
    );
  });

  // "Ver perfil" em Locais funciona em todos os layouts: no cartão do
  // mapa (telefone) e no item seleccionado da lista (ecrã largo).
  for (final device in [
    TestDevices.phone,
    TestDevices.galaxyZFold5Cover,
    TestDevices.galaxyZFold5Inner,
    TestDevices.ipad11Landscape,
  ]) {
    testWidgets('$device: tocar num pin e em "Ver perfil" abre o perfil', (
      tester,
    ) async {
      await _open(tester, device);
      await tester.tap(find.byType(MarketPin).hitTestable().first);
      await _pumpMap(tester);
      await tester.tap(find.text('Ver perfil'));
      await _pumpMap(tester);
      expect(find.byType(MarketProfileScreen), findsOneWidget);
    });
  }

  testWidgets('tocar num pin cujo item está longe na lista leva a lista '
      'até ele', (tester) async {
    // Telefone deitado: lista baixa, cabem poucos itens.
    await _open(tester, TestDevices.phoneLandscape);
    // Um pin cujo item não está à vista (a lista é preguiçosa: pode nem
    // estar construído).
    MarketPin? far;
    for (final e in find.byType(MarketPin).hitTestable().evaluate()) {
      final pin = e.widget as MarketPin;
      final inList = find.descendant(of: _list, matching: find.text(pin.label));
      if (inList.hitTestable().evaluate().isEmpty) {
        far = pin;
        break;
      }
    }
    expect(far, isNotNull, reason: 'é preciso um item fora do ecrã');
    await tester.tap(find.byWidget(far!));
    await _pumpMap(tester);
    // O item seleccionado (com as acções) está à vista na lista.
    expect(
      find.descendant(of: _list, matching: find.text('Rota')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('lista estreita (tablet de 10" ao alto): "Rota" e "Ver perfil" '
      'com o mesmo tamanho de letra', (tester) async {
    await _open(tester, const TestDevice('tablet10', 800, 1280, dpr: 2));
    await tester.tap(find.byType(MarketPin).hitTestable().first);
    await _pumpMap(tester);

    // O rect global inclui a escala do FittedBox: alturas iguais = nenhum
    // dos rótulos encolheu.
    final route = tester.getRect(find.text('Rota'));
    final profile = tester.getRect(find.text('Ver perfil'));
    expect(profile.height, moreOrLessEquals(route.height, epsilon: 0.5));
  });
}
