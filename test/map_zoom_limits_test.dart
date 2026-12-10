import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:helplocal_app/features/map/application/map_limits.dart';
import 'package:helplocal_app/features/map/application/route_service.dart';

import 'test_utils.dart';

Future<void> _openPlaces(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Locais'),
    ),
  );
  // Animação contínua (localização pulsante): pumps fixos.
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
}

/// Roda do rato sobre o mapa: dy < 0 aproxima, dy > 0 afasta.
Future<void> _wheel(WidgetTester tester, double dy, {int times = 40}) async {
  final center = tester.getCenter(find.byType(FlutterMap));
  for (var i = 0; i < times; i++) {
    await tester.sendEventToBinding(
      PointerScrollEvent(position: center, scrollDelta: Offset(0, dy)),
    );
    await tester.pump(const Duration(milliseconds: 16));
  }
  await tester.pump(const Duration(milliseconds: 600));
}

MapCamera _camera(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!.camera;

void main() {
  Future<void> open(WidgetTester tester) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      overrides: [mapTilesEnabledProvider.overrideWith((ref) => false)],
    );
    await _openPlaces(tester);
  }

  testWidgets('aproximar muito pára no zoom máximo dos tiles', (tester) async {
    await open(tester);
    await _wheel(tester, -400);
    expect(_camera(tester).zoom, MapLimits.maxZoom);
  });

  testWidgets('afastar muito pára no zoom mínimo', (tester) async {
    await open(tester);
    await _wheel(tester, 400);
    expect(_camera(tester).zoom, MapLimits.minZoom);
  });

  testWidgets('arrastar não passa dos polos', (tester) async {
    await open(tester);
    await _wheel(tester, 400);
    await tester.drag(find.byType(FlutterMap), const Offset(0, 900));
    await tester.pump(const Duration(milliseconds: 600));
    // A borda de cima do ecrã fica dentro do mapa (Mercator ≈ 85°).
    final top = _camera(tester).visibleBounds.north;
    expect(top, lessThanOrEqualTo(85.06));
  });

  testWidgets('botões + e − respeitam os mesmos limites', (tester) async {
    await open(tester);
    await tester.tap(find.byIcon(Icons.tune_rounded));
    // O menu abre com animação escalonada: esperar até o + ser tocável.
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
    expect(find.byIcon(Icons.add_rounded).hitTestable(), findsOneWidget);
    for (var i = 0; i < 12; i++) {
      await tester.tap(find.byIcon(Icons.add_rounded));
      for (var j = 0; j < 6; j++) {
        await tester.pump(const Duration(milliseconds: 150));
      }
    }
    expect(_camera(tester).zoom, MapLimits.maxZoom);
  });
}
