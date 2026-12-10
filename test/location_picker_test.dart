import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/features/map/application/gps_service.dart';
import 'package:helplocal_app/features/map/presentation/location_picker_screen.dart';
import 'package:latlong2/latlong.dart';

import 'test_utils.dart';

class _Gps implements GpsService {
  _Gps(this.result, {this.hangs = false});

  final GpsAccess result;

  /// A leitura nunca chega (GPS sem sinal).
  final bool hangs;
  final opened = <GpsAccess>[];

  @override
  Future<GpsAccess> access() async => result;

  @override
  Future<bool> requestAccess() async => result.isGranted;

  @override
  Future<void> openSettings(GpsAccess reason) async => opened.add(reason);

  @override
  Future<LatLng> current() =>
      hangs ? Completer<LatLng>().future : Future.value(const LatLng(-29, -51));

  @override
  Stream<LatLng> watch() => const Stream.empty();
}

Future<void> _openPicker(WidgetTester tester, _Gps gps, {Object? extra}) async {
  await pumpTestApp(tester,
      prefs: testSessionPrefs,
      overrides: [gpsServiceProvider.overrideWithValue(gps)]);
  final GoRouter router =
      ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)))
          .read(routerProvider);
  unawaited(router.push(AppRoutes.pickLocation, extra: extra));
  await tester.pumpAndSettle();
  expect(find.byType(LocationPickerScreen), findsOneWidget);
}

Future<void> _tapGps(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.my_location_rounded));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('permissão recusada para sempre: explica e leva às definições '
      'da app', (tester) async {
    final gps = _Gps(GpsAccess.deniedForever);
    await _openPicker(tester, gps);
    await _tapGps(tester);

    expect(find.textContaining('bloqueada'), findsOneWidget);
    await tester.tap(find.text('Abrir configurações'));
    await tester.pump();
    expect(gps.opened, [GpsAccess.deniedForever]);
  });

  testWidgets('localização do aparelho desligada: leva às definições do '
      'aparelho', (tester) async {
    final gps = _Gps(GpsAccess.serviceOff);
    await _openPicker(tester, gps);
    await _tapGps(tester);

    expect(find.textContaining('desligada'), findsOneWidget);
    await tester.tap(find.text('Abrir configurações'));
    await tester.pump();
    expect(gps.opened, [GpsAccess.serviceOff]);
  });

  testWidgets('permissão recusada desta vez: avisa, sem atalho (pode voltar '
      'a tentar)', (tester) async {
    await _openPicker(tester, _Gps(GpsAccess.denied));
    await _tapGps(tester);

    expect(find.text('Sem permissão de localização.'), findsOneWidget);
    expect(find.text('Abrir configurações'), findsNothing);
  });

  testWidgets('GPS sem sinal: desiste ao fim de 10 s e liberta o botão',
      (tester) async {
    await _openPicker(tester, _Gps(GpsAccess.granted, hangs: true));
    await _tapGps(tester);
    expect(find.byIcon(Icons.my_location_rounded), findsNothing,
        reason: 'a procurar');

    await tester.pump(LocationPickerScreen.gpsTimeout);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Não foi possível obter a localização.'), findsOneWidget);
    expect(find.byIcon(Icons.my_location_rounded), findsOneWidget);
  });

  testWidgets('rota aberta com um extra de outro tipo não rebenta',
      (tester) async {
    await _openPicker(tester, _Gps(GpsAccess.granted), extra: 'não é um ponto');
    expect(tester.takeException(), isNull);
  });
}
