// Capturas para as lojas (M6 do plano adaptativo), a partir do app real
// com os dados de teste, as fontes da app e os tiles verdadeiros do mapa.
//
// NÃO CARREGAR O RESULTADO NAS LOJAS: os dados de teste têm marcas reais
// (Zaffari, Carrefour, Shell…) com preços, telefones e selos de "mais
// barato" inventados — seria uma comparação falsa entre retalhistas
// reais. Isto é um ensaio de layout; as definitivas fazem-se com marcas
// fictícias ou com dados e autorização reais.
//
//   flutter test tool/store_screenshots_test.dart --update-goldens
//
// Escreve em store/screenshots/<loja>/<ecrã>.png. Precisa de rede (tiles
// do OSM). Não faz parte da suíte do CI (vive em tool/).
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/core/theme/app_typography.dart';
import 'package:helplocal_app/core/widgets/map_preview.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';

import '../test/devices.dart';
import '../test/test_utils.dart';

/// Tamanhos pedidos pelas lojas (píxeis = pontos × densidade).
const _stores = [
  // App Store: iPhone 6,9" (1320×2868) e iPad 13" (2064×2752).
  TestDevice('appstore-iphone-6.9', 440, 956),
  TestDevice('appstore-ipad-13', 1032, 1376, dpr: 2),
  // Google Play: telefone, tablet de 7" e de 10".
  TestDevice('play-phone', 412, 915, dpr: 2.625),
  TestDevice('play-tablet-7', 600, 960, dpr: 2),
  TestDevice('play-tablet-10', 800, 1280, dpr: 2),
];

/// Espera pelas imagens de rede (tiles do mapa, logótipos).
///
/// Cada passo de um descarregamento (pedido, cache, descodificação) só
/// avança num ciclo `runAsync` + `pump`: são precisos muitos ciclos
/// curtos, não poucos longos. Pára quando todas as imagens chegaram e
/// assim ficaram durante alguns ciclos.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(const Duration(milliseconds: 150));
  }
  var stable = 0;
  for (var i = 0; i < 200 && stable < 12; i++) {
    await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)));
    await tester.pump(const Duration(milliseconds: 50));
    final images = tester.widgetList<RawImage>(find.byType(RawImage));
    stable = images.every((r) => r.image != null) ? stable + 1 : 0;
  }
  // Fade-in dos tiles.
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    HttpOverrides.global = null; // rede real para os tiles
    // A cache de tiles do flutter_map pede uma pasta ao path_provider.
    final cache = Directory.systemTemp.createTempSync('store_tiles');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('plugins.flutter.io/path_provider'),
            (_) async => cache.path);
    GoogleFonts.config.allowRuntimeFetching = false; // fontes dos assets
    final root = Platform.environment['FLUTTER_ROOT']!;
    final icons = File(
            '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytesSync();
    await (FontLoader('MaterialIcons')
          ..addFont(Future.value(ByteData.sublistView(icons))))
        .load();
    // Texto sem estilo da app (contadores da barra) usa a fonte do sistema.
    final roboto = FontLoader('Roboto');
    for (final w in ['Regular', 'Medium', 'Bold']) {
      roboto.addFont(Future.value(ByteData.sublistView(
          File('$root/bin/cache/artifacts/material_fonts/Roboto-$w.ttf')
              .readAsBytesSync())));
    }
    await roboto.load();
  });

  for (final store in _stores) {
    testWidgets(store.name, (tester) async {
      store.apply(tester);
      <Object>[
        AppTypography.display,
        AppTypography.headline,
        AppTypography.title,
        AppTypography.price,
        AppTypography.body,
        AppTypography.bodyStrong,
        AppTypography.caption,
        AppTypography.label,
        AppTypography.button,
      ];
      await tester.runAsync(GoogleFonts.pendingFonts);
      await pumpTestApp(
        tester,
        prefs: {
          ...testSessionPrefs,
          MockCartRepository.key:
              jsonEncode({'1': 2, '2': 1, '3': 1, '4': 1}),
        },
        // Os testes correm em debug: sem isto o atalho da galeria do
        // design system aparecia nas capturas.
        overrides: [devToolsProvider.overrideWithValue(false)],
      );
      final router = ProviderScope.containerOf(
              tester.element(find.byType(HelpLocalApp)))
          .read(routerProvider);

      Future<void> shot(String name) async {
        await _settle(tester);
        await expectLater(find.byType(MaterialApp).first,
            matchesGoldenFile('../store/screenshots/${store.name}/$name.png'));
      }

      await shot('01_inicio');
      router.go(AppRoutes.places);
      await _settle(tester);
      await tester.tap(find.byType(MarketPin).hitTestable().first);
      await shot('02_locais');
      router.go(AppRoutes.search);
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, 'arroz');
      await debounce(tester);
      await shot('03_pesquisa');
      router.go(AppRoutes.compare);
      await shot('04_comparacao');
      router.go(AppRoutes.fuel);
      await shot('05_combustivel');
      router.go(AppRoutes.marketProfile(1));
      await shot('06_mercado');

      // Tentativas de tiles e esperas de rede ainda em curso: desmonta e
      // deixa os temporizadores acabarem.
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 1));
    });
  }
}
