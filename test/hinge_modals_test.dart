import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/map/presentation/widgets/map_tools_fab.dart';

import 'devices.dart';
import 'test_utils.dart';

/// M5 do plano adaptativo: num dobrável meio aberto como um livro, nada
/// fica por cima da dobra — folhas e diálogos abrem numa só metade (a de
/// onde foram pedidos) e os ecrãs de uma coluna ficam à esquerda dela.
///
/// Fold aberto (840×900) meio aberto, dobra vertical a meio: x = 420.
const _fold = 420.0;

Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _openHalfFolded(
  WidgetTester tester, {
  bool loggedIn = true,
}) async {
  TestDevices.foldOpen.apply(tester);
  tester.view.displayFeatures = [
    const DisplayFeature(
      bounds: Rect.fromLTWH(_fold, 0, 0, 900),
      type: DisplayFeatureType.fold,
      state: DisplayFeatureState.postureHalfOpened,
    ),
  ];
  addTearDown(tester.view.resetDisplayFeatures);
  await pumpTestApp(
    tester,
    prefs: loggedIn
        ? {
            ...testSessionPrefs,
            MockCartRepository.key: jsonEncode({'1': 2, '2': 1}),
          }
        : const {},
    overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
  );
}

void _go(WidgetTester tester, String path) => ProviderScope.containerOf(
  tester.element(find.byType(HelpLocalApp)),
).read(routerProvider).go(path);

/// O retângulo fica todo de um lado da dobra.
void _onSide(Rect r, {required bool left}) {
  if (left) {
    expect(r.right, lessThanOrEqualTo(_fold + 0.5), reason: '$r');
  } else {
    expect(r.left, greaterThanOrEqualTo(_fold - 0.5), reason: '$r');
  }
}

Rect _sheet(WidgetTester tester) =>
    tester.getRect(find.byType(BottomSheet).last);

void main() {
  testWidgets('pesquisa no mapa abre na metade do mapa (direita)', (
    tester,
  ) async {
    await _openHalfFolded(tester);
    _go(tester, AppRoutes.places);
    await _pump(tester);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    await _pump(tester);
    await tester.tap(
      find.descendant(
        of: find.byType(MapToolsFab),
        matching: find.byIcon(Icons.search_rounded),
      ),
    );
    await _pump(tester);
    _onSide(_sheet(tester), left: false);
  });

  testWidgets('"Perto de" da comparação abre na metade da comparação', (
    tester,
  ) async {
    await _openHalfFolded(tester);
    _go(tester, AppRoutes.compare);
    await _pump(tester);
    await tester.tap(find.byKey(const Key('compare-origin-selector')));
    await _pump(tester);
    _onSide(_sheet(tester), left: false);
  });

  testWidgets('histórico do carrinho abre na metade do carrinho', (
    tester,
  ) async {
    await _openHalfFolded(tester);
    _go(tester, AppRoutes.cart);
    await _pump(tester);
    await tester.tap(find.byIcon(Icons.history_rounded));
    await _pump(tester);
    _onSide(_sheet(tester), left: true);
  });

  testWidgets('perfil: idioma e sair abrem na metade do menu', (tester) async {
    await _openHalfFolded(tester);
    _go(tester, AppRoutes.profile);
    await _pump(tester);

    await tester.tap(find.text('Idioma'));
    await _pump(tester);
    _onSide(_sheet(tester), left: true);
    Navigator.of(tester.element(find.byType(BottomSheet).last)).pop();
    await _pump(tester);

    await tester.scrollUntilVisible(
      find.text('Sair do aplicativo'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sair do aplicativo'));
    await _pump(tester);
    _onSide(tester.getRect(find.byType(AlertDialog)), left: true);
  });

  testWidgets('avaliar um mercado: a folha abre por cima do perfil', (
    tester,
  ) async {
    await _openHalfFolded(tester);
    _go(tester, AppRoutes.placesMarket(1));
    await _pump(tester);
    await tester.scrollUntilVisible(
      find.text('Avaliar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Avaliar'));
    await _pump(tester);
    // O perfil está no painel da lista, à esquerda da dobra.
    _onSide(_sheet(tester), left: true);
  });

  testWidgets('ecrãs de uma coluna ficam à esquerda da dobra', (tester) async {
    await _openHalfFolded(tester, loggedIn: false);
    await _pump(tester);
    _onSide(tester.getRect(find.text('ENTRAR')), left: true);
    _onSide(tester.getRect(find.byType(TextField).first), left: true);
  });

  testWidgets('aberto e plano: a coluna pode passar a dobra (ecrã contínuo)', (
    tester,
  ) async {
    TestDevices.foldOpen.apply(tester);
    tester.view.displayFeatures = [
      const DisplayFeature(
        bounds: Rect.fromLTWH(_fold, 0, 0, 900),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureFlat,
      ),
    ];
    addTearDown(tester.view.resetDisplayFeatures);
    await pumpTestApp(tester);
    await _pump(tester);
    final field = tester.getRect(find.byType(TextField).first);
    expect(field.left, lessThan(_fold));
    expect(field.right, greaterThan(_fold));
  });
}
