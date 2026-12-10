import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/layout/adaptive_grid.dart';
import 'package:helplocal_app/core/layout/window_class.dart';
import 'package:helplocal_app/features/profile/presentation/profile_screen.dart';

import 'devices.dart';
import 'test_utils.dart';

/// M2 do plano adaptativo: rail em ecrãs largos (A5), barra em baixo nos
/// telefones, grelhas de 1/2/3 colunas.
Future<void> _open(WidgetTester tester, TestDevice device) async {
  device.apply(tester);
  await pumpTestApp(tester, prefs: testSessionPrefs);
}

int _homeColumns(WidgetTester tester) {
  final rows = tester.widgetList<GridRow>(find.byType(GridRow));
  return rows.isEmpty ? 1 : rows.first.columns;
}

void main() {
  group('navegação', () {
    for (final device in [
      TestDevices.phone,
      TestDevices.iphone18ProMax,
      TestDevices.iphoneDuoOuter,
      TestDevices.galaxyZFold5Cover,
    ]) {
      testWidgets('$device: barra em baixo, sem rail', (tester) async {
        await _open(tester, device);
        expect(find.byType(NavigationBar), findsOneWidget);
        expect(find.byType(NavigationRail), findsNothing);
      });
    }

    for (final device in [
      TestDevices.iphoneDuoInner,
      TestDevices.galaxyZFold5Inner,
      TestDevices.ipad11Portrait,
      TestDevices.ipad11Landscape,
    ]) {
      testWidgets('$device: rail só com ícones (< 1200)', (tester) async {
        await _open(tester, device);
        expect(find.byType(NavigationBar), findsNothing);
        final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
        expect(rail.extended, isFalse);
        // Sem rótulos à vista: o nome está no tooltip.
        expect(find.byTooltip('Locais'), findsOneWidget);
      });
    }

    testWidgets('≥ 1200 (iPad 13" em paisagem): rail com rótulos', (
      tester,
    ) async {
      await _open(
        tester,
        const TestDevice('ipad13Landscape', 1366, 1024, dpr: 2),
      );
      final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
      expect(rail.extended, isTrue);
      expect(find.text('Locais'), findsOneWidget);
    });

    testWidgets('rail: separadores e avatar do perfil funcionam', (
      tester,
    ) async {
      await _open(tester, TestDevices.ipad11Landscape);
      await tester.tap(find.byTooltip('Locais'));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .selectedIndex,
        1,
      );

      await tester.tap(find.byKey(const Key('rail-profile')));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
      expect(find.byType(ProfileScreen), findsOneWidget);
    });

    testWidgets('abrir o dobrável troca a barra pela rail sem perder o '
        'separador', (tester) async {
      await _open(tester, TestDevices.galaxyZFold5Cover);
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text('Compras'),
        ),
      );
      await tester.pumpAndSettle();

      TestDevices.galaxyZFold5Inner.apply(tester);
      await tester.pumpAndSettle();
      expect(find.byType(NavigationRail), findsOneWidget);
      expect(
        tester
            .widget<NavigationRail>(find.byType(NavigationRail))
            .selectedIndex,
        3,
      );
    });
  });

  group('grelhas', () {
    final expected = {
      TestDevices.phone: 1,
      TestDevices.galaxyZFold5Inner:
          1, // 609 dp sem a rail: cartões de 340 não cabem 2
      TestDevices.foldOpen: 2,
      TestDevices.ipad11Portrait: 2,
      TestDevices.ipad11Landscape: 3,
    };
    for (final MapEntry(key: device, value: columns) in expected.entries) {
      testWidgets('$device: mercados próximos em $columns coluna(s)', (
        tester,
      ) async {
        await _open(tester, device);
        expect(_homeColumns(tester), columns);
      });
    }

    test('gridColumnsFor nunca faz cartões mais estreitos do que 340', () {
      expect(gridColumnsFor(1049, WidthClass.expanded), 3);
      expect(gridColumnsFor(700, WidthClass.expanded), 2);
      expect(gridColumnsFor(500, WidthClass.medium), 1);
    });
  });
}
