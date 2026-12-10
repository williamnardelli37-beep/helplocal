import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/features/auth/application/auth_controller.dart';
import 'package:helplocal_app/features/compare/application/compare_origin.dart';
import 'package:helplocal_app/features/compare/data/compare_repository.dart';
import 'package:helplocal_app/features/compare/data/mock_compare_repository.dart';
import 'package:latlong2/latlong.dart';

import 'test_utils.dart';

/// Regista a origem de cada `POST /compare`.
class _RecordingCompare extends MockCompareRepository {
  _RecordingCompare(super.ref);

  static final origins = <LatLng?>[];

  @override
  Future<Comparison> compare(List<CompareItem> items, {LatLng? origin}) {
    origins.add(origin);
    return super.compare(items, origin: origin);
  }
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
      of: find.byType(NavigationBar), matching: find.text(label)));
  await tester.pumpAndSettle();
}

Future<void> _openComparison(WidgetTester tester) async {
  await _tapTab(tester, 'Pesquisar');
  await tester.enterText(find.byType(TextField).first, 'nescafe');
  await debounce(tester);
  await tester.tap(find.text('ADICIONAR').first);
  await tester.pump(const Duration(milliseconds: 300));
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
      .clearSnackBars();
  await tester.pumpAndSettle();
  await _tapTab(tester, 'Compras');
  await tester.tap(find.text('COMPARAR'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(_RecordingCompare.origins.clear);

  testWidgets('comparar perto de um ponto escolhido no mapa', (tester) async {
    await pumpTestApp(tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(compare: (ref) => _RecordingCompare(ref)));
    await _openComparison(tester);

    final home = testUser.address.latLng!;
    expect(find.text('Localização actual'), findsOneWidget);
    expect(_RecordingCompare.origins.last, home);

    await tester.tap(find.byKey(const Key('compare-origin-selector')));
    await tester.pumpAndSettle();
    expect(find.text('Comparar perto de'), findsOneWidget);
    await tester.tap(find.text('Escolher no mapa'));
    await tester.pumpAndSettle();
    // Arrastar para a esquerda e para baixo: o ponto vai para nordeste.
    await tester.drag(find.byType(FlutterMap), const Offset(-300, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CONFIRMAR LOCALIZAÇÃO'));
    await tester.pumpAndSettle();

    final picked = _RecordingCompare.origins.last!;
    expect(picked, isNot(home));
    expect(picked.latitude, greaterThan(home.latitude));
    expect(picked.longitude, greaterThan(home.longitude));
    expect(find.text('Ponto no mapa'), findsOneWidget);

    // O perfil da sessão não mudou.
    final container =
        ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)));
    expect(
      container.read(authControllerProvider).value?.user.address.latLng,
      home,
    );

    // Voltar à localização actual refaz o pedido a partir de casa.
    await tester.tap(find.byKey(const Key('compare-origin-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Localização actual'));
    await tester.pumpAndSettle();
    expect(_RecordingCompare.origins.last, home);
  });

  testWidgets('voltar atrás do mapa mantém a origem', (tester) async {
    await pumpTestApp(tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(compare: (ref) => _RecordingCompare(ref)));
    await _openComparison(tester);
    final calls = _RecordingCompare.origins.length;

    await tester.tap(find.byKey(const Key('compare-origin-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escolher no mapa'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    expect(_RecordingCompare.origins.length, calls);
    expect(find.text('Localização actual'), findsOneWidget);
  });

  testWidgets('o ponto escolhido por uma conta não passa para a seguinte: '
      'logout e outra conta voltam à origem normal', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    final container =
        ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)));
    final auth = container.read(authControllerProvider.notifier);
    const mother = LatLng(-29.20, -51.10);

    container.read(compareOriginProvider.notifier).usePicked(mother);
    expect(container.read(compareOriginProvider).mode,
        CompareOriginMode.picked);
    expect(container.read(compareApiOriginProvider), mother);

    // O mock tem latência: avança-se o relógio em vez de esperar pelo
    // future (que só completa com pumps).
    Future<void> settle(Future<void> action) async {
      var done = false;
      unawaited(action.whenComplete(() => done = true));
      for (var i = 0; i < 50 && !done; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(done, isTrue);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await settle(auth.logout());
    expect(container.read(compareOriginProvider).mode,
        CompareOriginMode.current);
    expect(container.read(compareOriginProvider).picked, isNull);

    // Outra conta entra no mesmo aparelho.
    final other = testDb.users[1];
    await settle(
        auth.login(identifier: other.email, password: other.password));
    expect(container.read(authControllerProvider).value?.user.email,
        other.email);
    expect(container.read(compareOriginProvider).mode,
        CompareOriginMode.current);
    expect(container.read(compareApiOriginProvider), isNot(mother));
  });
}
