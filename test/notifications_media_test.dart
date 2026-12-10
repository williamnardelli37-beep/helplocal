import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/paged.dart';
import 'package:helplocal_app/core/theme/app_colors.dart';
import 'package:helplocal_app/features/content/data/content_repository.dart';
import 'package:helplocal_app/features/content/data/mock_content_repository.dart';

import 'test_utils.dart';

/// Servidor v1.6: tipos do painel, imagem e mercado.
class _MediaContent extends MockContentRepository {
  _MediaContent(super.ref);

  static final items = [
    AppNotification.fromJson({
      'id': 1,
      'type': 'flash_sale',
      'type_info': {
        'key': 'flash_sale',
        'name': 'Promoção relâmpago',
        'icon': 'clock',
        'color': 'orange',
        'category': 'offers',
      },
      'title': 'Arroz a R\$ 19,90',
      'body': 'Só hoje no Zaffari',
      'image_url': 'https://cdn.test/banner.gif',
      'image_still_url': 'https://cdn.test/banner-still.jpg',
      'market': {
        'id': 1,
        'name': 'Zaffari',
        'logo_url': 'https://cdn.test/z.png',
      },
      'created_at': DateTime.now().toIso8601String(),
    }),
    AppNotification.fromJson({
      'id': 2,
      'type': 'lottery',
      'type_info': {
        'key': 'lottery',
        'name': 'Sorteio',
        'icon': 'rocket', // ícone que esta versão da app não conhece
        'color': 'purple',
        'category': 'rewards',
      },
      'title': 'Sorteio do mês',
      'created_at': DateTime.now().toIso8601String(),
    }),
  ];

  @override
  Future<Paged<AppNotification>> notifications({String? cursor}) async =>
      Paged(items: items);
}

Future<void> _openAlerts(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Notificações'),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('AppNotification.fromJson', () {
    test('v1.6: type_info, imagem e mercado', () {
      final n = _MediaContent.items.first;
      expect(n.type.key, 'flash_sale');
      expect(n.type.name, 'Promoção relâmpago');
      expect(n.type.icon, 'clock');
      expect(n.type.category, 'offers');
      expect(n.imageUrl, 'https://cdn.test/banner.gif');
      expect(n.imageStillUrl, 'https://cdn.test/banner-still.jpg');
      expect(n.market!.name, 'Zaffari');
      expect(n.market!.logoUrl, 'https://cdn.test/z.png');
    });

    test('servidor antigo (sem type_info) e tipo desconhecido', () {
      final legacy = AppNotification.fromJson({
        'id': 3,
        'type': 'offer',
        'title': 'x',
        'created_at': '2026-09-16T08:00:00-03:00',
      });
      expect(legacy.type.icon, 'tag');
      expect(legacy.type.name, isNull);
      expect(legacy.market, isNull);

      final unknown = AppNotification.fromJson({
        'id': 4,
        'type': 'algo_novo',
        'title': 'x',
        'market': null,
        'image_url': null,
        'created_at': '2026-09-16T08:00:00-03:00',
      });
      expect(unknown.type.key, 'algo_novo');
      expect(unknown.type.icon, 'bell');
      expect(unknown.type.category, 'system');
    });

    test('market incompleto não rebenta a lista: fica sem mercado', () {
      Map<String, dynamic> withMarket(Object? market) => {
            'id': 5,
            'type': 'offer',
            'title': 'x',
            'market': market,
            'created_at': '2026-09-16T08:00:00-03:00',
          };
      for (final broken in <Object?>[
        {'id': 1}, // sem nome
        {'name': 'Zaffari'}, // sem id
        {'id': 1, 'name': ''},
        {'id': '1', 'name': 'Zaffari'}, // id de outro tipo
        <String, dynamic>{},
        'Zaffari',
      ]) {
        expect(AppNotification.fromJson(withMarket(broken)).market, isNull,
            reason: '$broken');
      }
      final ok = AppNotification.fromJson(
          withMarket({'id': 1, 'name': 'Zaffari', 'logo_url': ''}));
      expect(ok.market!.name, 'Zaffari');
      expect(ok.market!.logoUrl, isNull, reason: 'vazio = ausente');
    });

    test('type_info sem key usa o type da notificação', () {
      final n = AppNotification.fromJson({
        'id': 6,
        'type': 'flash_sale',
        'type_info': {'name': 'Promoção relâmpago', 'icon': 7, 'color': null},
        'title': 'x',
        'created_at': '2026-09-16T08:00:00-03:00',
      });
      expect(n.type.key, 'flash_sale');
      expect(n.type.name, 'Promoção relâmpago');
      expect(n.type.icon, 'bell', reason: 'ícone de outro tipo = omissão');
      expect(n.type.color, 'teal');
    });
  });

  testWidgets('lista: nome do tipo, logótipo do mercado e imagem', (
    tester,
  ) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(content: (ref) => _MediaContent(ref)),
    );
    await _openAlerts(tester);

    expect(find.text('PROMOÇÃO RELÂMPAGO'), findsOneWidget);
    expect(find.byKey(const Key('notification-market-logo')), findsOneWidget);
    expect(find.byKey(const Key('notification-image')), findsOneWidget);

    // Tipo com ícone e cor que a app não conhece: fallback, sem erro.
    await tester.scrollUntilVisible(find.text('SORTEIO'), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('SORTEIO'), findsOneWidget);
    final label = tester.widget<Text>(find.text('SORTEIO'));
    expect(label.style!.color, AppColors.tealDark);
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('lista do seed (sem campos novos) fica como antes', (
    tester,
  ) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    await _openAlerts(tester);
    expect(find.byKey(const Key('notification-image')), findsNothing);
    expect(find.byKey(const Key('notification-market-logo')), findsNothing);
    expect(find.byKey(const Key('notification-type-icon')), findsWidgets);
  });

  testWidgets('GIF: a versão parada aparece enquanto o GIF carrega', (
    tester,
  ) async {
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(content: (ref) => _MediaContent(ref)),
    );
    await _openAlerts(tester);
    final gif = tester.widget<Image>(
        find.byKey(const Key('notification-image')));
    expect((gif.image as ResizeImage).imageProvider,
        const NetworkImage('https://cdn.test/banner.gif'));
    final still = tester.widget<Image>(
        find.byKey(const Key('notification-image-still')));
    expect((still.image as ResizeImage).imageProvider,
        const NetworkImage('https://cdn.test/banner-still.jpg'));
  });

  testWidgets('menos animação no sistema: só a versão parada, nunca o GIF', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpTestApp(
      tester,
      prefs: testSessionPrefs,
      repos: TestRepositories(content: (ref) => _MediaContent(ref)),
    );
    await _openAlerts(tester);
    expect(find.byKey(const Key('notification-image')), findsNothing);
    expect(find.byKey(const Key('notification-image-still')), findsOneWidget);
  });
}
