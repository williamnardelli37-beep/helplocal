import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';
import 'package:helplocal_app/features/cart/presentation/cart_screen.dart';
import 'package:helplocal_app/features/compare/presentation/compare_screen.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/markets/presentation/market_profile_screen.dart';
import 'package:helplocal_app/features/profile/presentation/change_password_screen.dart';
import 'package:helplocal_app/features/profile/presentation/my_data_screen.dart';
import 'package:helplocal_app/features/profile/presentation/profile_screen.dart';

import 'devices.dart';
import 'test_utils.dart';

/// Revisão a posteriori do layout adaptativo, grupo 1, itens 4 a 6.

dynamic _router(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)))
        .read(routerProvider);

Future<void> _pumps(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

Future<void> _open(WidgetTester tester, TestDevice device) async {
  device.apply(tester);
  await pumpTestApp(
    tester,
    prefs: {
      ...testSessionPrefs,
      MockCartRepository.key: jsonEncode({'1': 2, '2': 1}),
    },
    overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
  );
}

const _ipad = TestDevices.ipad11Landscape;

void main() {
  group('um só detalhe por mestre', () {
    testWidgets('COMPARAR três vezes não empilha três ecrãs', (tester) async {
      await _open(tester, _ipad);
      _router(tester).go(AppRoutes.cart);
      await _pumps(tester);

      for (var i = 0; i < 3; i++) {
        await tester.tap(find.text('COMPARAR'));
        await _pumps(tester);
      }
      expect(find.byType(CompareScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await _pumps(tester);
      expect(find.byType(CompareScreen), findsNothing,
          reason: 'um só Voltar fecha a comparação');
      expect(find.byType(CartScreen), findsOneWidget);
    });

    testWidgets('Perfil: outro item do menu troca o painel em vez de '
        'empilhar; a seta do menu fecha o perfil', (tester) async {
      await _open(tester, _ipad);
      _router(tester).push(AppRoutes.profile);
      await _pumps(tester);

      await tester.tap(find.text('Meus dados'));
      await _pumps(tester);
      expect(find.byType(MyDataScreen), findsOneWidget);

      await tester.tap(find.text('Alterar senha'));
      await _pumps(tester);
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
      expect(find.byType(MyDataScreen), findsNothing);

      // A seta do menu, com um formulário aberto ao lado.
      await tester.tap(find.descendant(
          of: find.byType(ProfileScreen), matching: find.byType(BackButton)));
      await _pumps(tester);
      expect(find.byType(ProfileScreen), findsNothing);
      expect(find.byType(ChangePasswordScreen), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Locais: tocar noutro pin com um perfil aberto troca o perfil',
        (tester) async {
      await _open(tester, _ipad);
      _router(tester).go(AppRoutes.places);
      await _pumps(tester);

      final pins = find.byType(MarketPin).hitTestable();
      await tester.tap(pins.at(0));
      await _pumps(tester);
      await tester.tap(find.text('Ver perfil'));
      await _pumps(tester);
      final first = tester
          .widget<MarketProfileScreen>(find.byType(MarketProfileScreen))
          .marketId;

      await tester.tap(find.byType(MarketPin).hitTestable().at(3));
      await _pumps(tester);
      final profiles = find.byType(MarketProfileScreen);
      expect(profiles, findsOneWidget);
      expect(tester.widget<MarketProfileScreen>(profiles).marketId,
          isNot(first));
    });
  });

  group('detalhe aberto por link tem o mestre por baixo', () {
    for (final (name, path, master, detail) in [
      ('Comparar', AppRoutes.compare, CartScreen, CompareScreen),
      ('Meus dados', AppRoutes.myData, ProfileScreen, MyDataScreen),
    ]) {
      testWidgets('$name: o Voltar regressa ao mestre em vez de sair da app', (
        tester,
      ) async {
        await _open(tester, TestDevices.phone);
        _router(tester).go(path);
        await _pumps(tester);
        expect(find.byType(detail), findsOneWidget);
        expect(_router(tester).canPop(), isTrue,
            reason: 'há seta de voltar');

        await tester.binding.handlePopRoute();
        await _pumps(tester);
        expect(find.byType(detail), findsNothing);
        expect(find.byType(master), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  testWidgets('ecrã largo: a rail e os dois painéis estão na árvore de '
      'acessibilidade', (tester) async {
    final handle = tester.ensureSemantics();
    await _open(tester, _ipad);
    _router(tester).go(AppRoutes.cart);
    await _pumps(tester);

    // Navegação: cada destino da rail lê-se pelo nome ("Locais, guia 2
    // de 5"), apesar de só ter o ícone à vista.
    for (final name in ['Início', 'Locais', 'Pesquisar', 'Compras']) {
      // (o destino com contador começa pelo número: "3, Compras, …")
      expect(find.semantics.byLabel(RegExp('$name[\\s\\S]*Guia')),
          findsOne,
          reason: 'rail: $name');
    }
    // Com o detalhe ABERTO (é aí que a página do detalhe podia tapar o
    // mestre para os leitores de ecrã): o botão do mestre, pelo rótulo
    // exacto, e o conteúdo do detalhe, ao mesmo tempo.
    await tester.tap(find.text('COMPARAR'));
    await _pumps(tester);
    expect(find.byType(CompareScreen), findsOneWidget);
    expect(find.semantics.byLabel('COMPARAR'), findsOne,
        reason: 'mestre legível com o detalhe aberto');
    expect(find.semantics.byLabel(RegExp('itens comparados em')), findsOne,
        reason: 'detalhe legível');
    for (final name in ['Início', 'Locais', 'Pesquisar', 'Compras']) {
      expect(find.semantics.byLabel(RegExp('$name[\\s\\S]*Guia')),
          findsOne,
          reason: 'rail com o detalhe aberto: $name');
    }
    handle.dispose();
  });
}
