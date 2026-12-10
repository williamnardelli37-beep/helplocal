import 'dart:convert';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/layout/master_detail.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/core/widgets/scanner_frame.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';
import 'package:helplocal_app/features/cart/presentation/cart_screen.dart';
import 'package:helplocal_app/features/compare/presentation/compare_screen.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';
import 'package:helplocal_app/features/notifications/presentation/notifications_screen.dart';
import 'package:helplocal_app/features/profile/presentation/my_data_screen.dart';
import 'package:helplocal_app/features/profile/presentation/profile_screen.dart';

import 'devices.dart';
import 'test_utils.dart';

/// M4 do plano adaptativo: mestre-detalhe em Compras, Alertas e Perfil;
/// scanner no Flex mode; perfil de Locais por link destaca o mercado.
Future<void> _pump(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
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

void _go(WidgetTester tester, String path) => ProviderScope.containerOf(
  tester.element(find.byType(HelpLocalApp)),
).read(routerProvider).go(path);

/// O mestre está à esquerda do detalhe, lado a lado.
void _sideBySide(WidgetTester tester, Finder master, Finder detail) {
  final m = tester.getRect(master);
  final d = tester.getRect(detail);
  expect(m.right, lessThanOrEqualTo(d.left + 1));
  expect(m.top, moreOrLessEquals(d.top, epsilon: 80));
}

void main() {
  group('Compras → Comparar', () {
    testWidgets('telefone: comparação por cima do carrinho', (tester) async {
      await _open(tester, TestDevices.phone);
      _go(tester, AppRoutes.compare);
      await _pump(tester);
      expect(tester.getRect(find.byType(CompareScreen)).width, 390);
      expect(find.byType(DetailPlaceholder), findsNothing);
    });

    testWidgets('iPad: carrinho à esquerda, aviso à direita até comparar', (
      tester,
    ) async {
      await _open(tester, TestDevices.ipad11Landscape);
      _go(tester, AppRoutes.cart);
      await _pump(tester);
      expect(find.byType(DetailPlaceholder), findsOneWidget);
      _sideBySide(
        tester,
        find.byType(CartScreen),
        find.byType(DetailPlaceholder),
      );

      await tester.tap(find.text('COMPARAR'));
      await _pump(tester);
      expect(find.byType(CompareScreen), findsOneWidget);
      _sideBySide(tester, find.byType(CartScreen), find.byType(CompareScreen));
      expect(find.byType(DetailPlaceholder), findsNothing);
    });

    testWidgets('rodar o tablet com a comparação aberta: painel ↔ página', (
      tester,
    ) async {
      await _open(tester, TestDevices.ipad11Landscape);
      _go(tester, AppRoutes.compare);
      await _pump(tester);
      _sideBySide(tester, find.byType(CartScreen), find.byType(CompareScreen));

      TestDevices.galaxyZFold5Cover.apply(tester);
      await _pump(tester);
      expect(
        tester.getRect(find.byType(CompareScreen)).width,
        TestDevices.galaxyZFold5Cover.width,
      );
    });
  });

  testWidgets('Alertas: notificações e permissões lado a lado', (tester) async {
    await _open(tester, TestDevices.ipad11Landscape);
    _go(tester, AppRoutes.notificationSettings);
    await _pump(tester);
    _sideBySide(
      tester,
      find.byType(NotificationsScreen),
      find.byType(NotificationSettingsScreen),
    );
  });

  group('Perfil', () {
    testWidgets('iPad: menu à esquerda, Meus dados à direita', (tester) async {
      await _open(tester, TestDevices.ipad11Landscape);
      _go(tester, AppRoutes.profile);
      await _pump(tester);
      expect(find.byType(DetailPlaceholder), findsOneWidget);

      await tester.tap(find.text('Meus dados'));
      await _pump(tester);
      _sideBySide(
        tester,
        find.byType(ProfileScreen),
        find.byType(MyDataScreen),
      );
    });

    testWidgets('um só aviso, mesmo com mestre e detalhe à vista', (
      tester,
    ) async {
      await _open(tester, TestDevices.ipad11Landscape);
      _go(tester, AppRoutes.myData);
      await _pump(tester);
      ScaffoldMessenger.of(
        tester.element(find.byType(MyDataScreen)),
      ).showSnackBar(const SnackBar(content: Text('aviso de teste')));
      await _pump(tester);
      expect(find.text('aviso de teste'), findsOneWidget);
    });
  });

  testWidgets('Locais por link: o mercado do perfil fica seleccionado e '
      'centrado', (tester) async {
    await _open(tester, TestDevices.ipad11Landscape);
    _go(tester, AppRoutes.placesMarket(1));
    await _pump(tester);
    final camera = tester
        .widget<FlutterMap>(find.byType(FlutterMap))
        .mapController!
        .camera;
    expect(camera.zoom, 16);
    // O pin do mercado é o destacado.
    final pins = tester.widgetList<MarketPin>(find.byType(MarketPin));
    expect(pins.where((p) => p.best), hasLength(1));
  });

  testWidgets('Scanner no Flip meio aberto: câmara em cima da dobra', (
    tester,
  ) async {
    TestDevices.flipOpen.apply(tester);
    tester.view.displayFeatures = [
      const DisplayFeature(
        bounds: Rect.fromLTWH(0, 460, 390, 0),
        type: DisplayFeatureType.fold,
        state: DisplayFeatureState.postureHalfOpened,
      ),
    ];
    addTearDown(tester.view.resetDisplayFeatures);
    await pumpTestApp(tester, prefs: testSessionPrefs);
    _go(tester, AppRoutes.search);
    await _pump(tester);
    await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
    await _pump(tester);
    expect(
      tester.getRect(find.byType(ScannerFrame)).bottom,
      lessThanOrEqualTo(460),
    );
    // O scanner simulado fecha sozinho.
    await tester.pump(const Duration(seconds: 3));
    await _pump(tester);
  });
}
