import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/network/api_client.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/core/network/paged.dart';
import 'package:helplocal_app/features/auth/application/auth_controller.dart';
import 'package:helplocal_app/features/auth/data/mock_auth_repository.dart';
import 'package:helplocal_app/features/content/data/content_repository.dart';
import 'package:helplocal_app/features/content/data/mock_content_repository.dart';
import 'package:helplocal_app/features/notifications/presentation/notifications_screen.dart';
import 'package:helplocal_app/features/push/application/push_bootstrap.dart';
import 'package:helplocal_app/features/push/application/push_controller.dart';
import 'package:helplocal_app/features/push/data/device_repository.dart';
import 'package:helplocal_app/features/push/data/fake_push_service.dart';
import 'package:helplocal_app/features/push/data/mock_device_repository.dart';
import 'package:helplocal_app/features/push/data/push_service.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'test_utils.dart';

const _deviceToggle = 'Notificações neste dispositivo';

/// SO e servidor simulados, partilhados entre "reinícios" do mesmo teste.
class _Rig {
  _Rig({PushPermission permission = PushPermission.notDetermined})
      : push = FakePushService(permission: permission);

  final FakePushService push;
  final devices = MockDeviceRepository();

  TestRepositories get repos => TestRepositories(
        push: (_) => push,
        devices: (_) => devices,
        auth: (ref) => _LoggingAuth(ref, devices.calls),
      );

  List<String> get registers =>
      [for (final c in devices.calls) if (c.startsWith('register:')) c];
}

/// Regista o `logout` na mesma lista das chamadas de dispositivo, para se
/// verificar a ordem.
class _LoggingAuth extends MockAuthRepository {
  _LoggingAuth(super.ref, this.calls);

  final List<String> calls;

  @override
  Future<void> logout() async => calls.add('logout');
}

class _OfflineDevices extends MockDeviceRepository {
  @override
  Future<void> register({
    required String token,
    required String platform,
    String? appVersion,
  }) async =>
      throw const NetworkException();
}

/// Conta os pedidos à lista de notificações.
class _CountingContent extends MockContentRepository {
  _CountingContent(super.ref);

  static int listCalls = 0;

  @override
  Future<Paged<AppNotification>> notifications({String? cursor}) {
    listCalls++;
    return super.notifications(cursor: cursor);
  }
}

ProviderContainer _container(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HelpLocalApp)));

Future<void> _openSettings(WidgetTester tester) async {
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text('Notificações'),
  ));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.settings_outlined));
  await tester.pumpAndSettle();
}

SwitchListTile _toggle(WidgetTester tester) => tester
    .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, _deviceToggle));

Future<void> _tapToggle(WidgetTester tester) async {
  await tester.tap(find.widgetWithText(SwitchListTile, _deviceToggle));
  await tester.pumpAndSettle();
}

Future<void> _restart(WidgetTester tester, _Rig rig) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await pumpTestApp(tester, prefs: null, repos: rig.repos);
}

void main() {
  group('toggle "Notificações neste dispositivo"', () {
    testWidgets('liga: pede permissão, regista o token e persiste',
        (tester) async {
      final rig = _Rig();
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      // Nunca se pede permissão no arranque.
      expect(rig.push.requestCount, 0);
      expect(rig.devices.calls, isEmpty);

      await _openSettings(tester);
      expect(find.text('Desligadas'), findsOneWidget);
      await _tapToggle(tester);

      expect(rig.push.requestCount, 1);
      expect(rig.registers, ['register:${rig.push.token}:android']);
      expect(find.text('Activas'), findsOneWidget);
      expect(_toggle(tester).value, isTrue);

      // "Reinício": continua activo e, com o mesmo token, sem novo POST.
      await _restart(tester, rig);
      await _openSettings(tester);
      expect(find.text('Activas'), findsOneWidget);
      expect(rig.registers, hasLength(1));
    });

    testWidgets('permissão recusada: sem registo e sem segundo pedido',
        (tester) async {
      final rig = _Rig()..push.afterRequest = PushPermission.denied;
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      await _openSettings(tester);

      await _tapToggle(tester);
      expect(rig.push.requestCount, 1);
      expect(rig.devices.calls, isEmpty);
      expect(find.text('Recusadas nas definições do telemóvel'), findsOneWidget);
      expect(_toggle(tester).value, isFalse);

      await _tapToggle(tester);
      expect(rig.push.requestCount, 1, reason: 'não se reinsiste');
      expect(rig.devices.calls, isEmpty);
    });

    testWidgets('recusa permanente: oferece "Abrir definições"',
        (tester) async {
      final rig = _Rig(permission: PushPermission.permanentlyDenied);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      await _openSettings(tester);

      expect(_toggle(tester).value, isFalse);
      await tester.tap(find.text('Abrir definições'));
      await tester.pumpAndSettle();
      expect(rig.push.openSettingsCount, 1);
      expect(rig.push.requestCount, 0);
    });

    testWidgets('desliga: tira o token do servidor e não volta a registar',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      await _openSettings(tester);
      expect(find.text('Activas'), findsOneWidget);
      final token = rig.push.token;

      await _tapToggle(tester);
      expect(rig.devices.calls.last, 'unregister:$token');
      expect(rig.devices.devices, isEmpty);
      expect(rig.push.deleteTokenCount, 1);
      expect(find.text('Desligadas'), findsOneWidget);
      // As categorias continuam visíveis, com o aviso.
      expect(find.textContaining('Sem push até activar acima'), findsOneWidget);
      expect(find.text('Informativo HelpLocal'), findsOneWidget);

      final before = rig.registers.length;
      await _restart(tester, rig);
      expect(rig.registers, hasLength(before));
      await _openSettings(tester);
      expect(_toggle(tester).value, isFalse);
    });

    testWidgets('registo falha no servidor: avisa e o toggle volta atrás',
        (tester) async {
      final rig = _Rig();
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
          push: (_) => rig.push,
          devices: (_) => _OfflineDevices(),
        ),
      );
      await _openSettings(tester);
      await _tapToggle(tester);

      expect(find.text('Não foi possível activar as notificações. Tente novamente.'),
          findsOneWidget);
      expect(_toggle(tester).value, isFalse);
    });

    testWidgets('sem token FCM (sem Play Services): não fica "Activas"',
        (tester) async {
      final rig = _Rig()..push.token = null;
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      await _openSettings(tester);
      await _tapToggle(tester);

      expect(find.text('Não foi possível activar as notificações. Tente novamente.'),
          findsOneWidget);
      expect(find.text('Activas'), findsNothing);
      expect(_toggle(tester).value, isFalse);
      expect(rig.devices.calls, isEmpty);
    });

    testWidgets('sem Firebase: "Indisponível neste dispositivo"',
        (tester) async {
      final rig = _Rig(permission: PushPermission.unsupported);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      await _openSettings(tester);

      expect(find.text('Indisponível neste dispositivo'), findsOneWidget);
      expect(_toggle(tester).onChanged, isNull);
      expect(rig.devices.calls, isEmpty);
    });
  });

  group('sessão', () {
    testWidgets('arranque: token igual não repete o POST; token novo repete',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      // Permissão já dada e push nunca desligado ⇒ regista sem prompt.
      expect(rig.push.requestCount, 0);
      expect(rig.registers, hasLength(1));

      await _restart(tester, rig);
      expect(rig.registers, hasLength(1));

      rig.push.token = 'fake-fcm-token-0000000000000002';
      await _restart(tester, rig);
      expect(rig.registers.last,
          'register:fake-fcm-token-0000000000000002:android');
    });

    testWidgets('outro utilizador no mesmo telemóvel: o mesmo token repete o POST',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      // O token já foi registado, mas por outra conta.
      await pumpTestApp(
        tester,
        prefs: {
          ...testSessionPrefs,
          PushController.tokenKey: rig.push.token!,
          PushController.userKey: testUser.id + 1,
        },
        repos: rig.repos,
      );
      expect(rig.registers, ['register:${rig.push.token}:android']);
    });

    testWidgets('onTokenRefresh regista o novo e tira o antigo',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      final old = rig.push.token;

      rig.push.emitTokenRefresh('fake-fcm-token-0000000000000003');
      await tester.pumpAndSettle();
      expect(rig.registers.last,
          'register:fake-fcm-token-0000000000000003:android');
      expect(rig.devices.calls.last, 'unregister:$old');
      expect(rig.devices.devices.keys, ['fake-fcm-token-0000000000000003']);
    });

    testWidgets('logout: DELETE /me/devices antes do logout', (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      final token = rig.push.token;

      final done = _container(tester).read(authControllerProvider.notifier).logout();
      await tester.pumpAndSettle();
      await done;

      final calls = rig.devices.calls;
      expect(calls.indexOf('unregister:$token'), greaterThanOrEqualTo(0));
      expect(calls.indexOf('unregister:$token'), lessThan(calls.indexOf('logout')));
      expect(find.text('ENTRAR'), findsOneWidget);
    });

    testWidgets('sessão expirada: não chama o DELETE (já não há bearer)',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);

      _container(tester).read(sessionExpiredProvider.notifier).expire();
      await tester.pumpAndSettle();

      expect(rig.devices.calls.where((c) => c.startsWith('unregister')), isEmpty);
      expect(find.text('ENTRAR'), findsOneWidget);
      // O token local foi esquecido: o próximo login regista de novo.
      expect(_container(tester).read(pushControllerProvider).registeredToken,
          isNull);
    });
  });

  group('mensagens', () {
    const message = PushMessage(
      title: 'Oferta relâmpago',
      body: 'Arroz a R\$ 19,99 no Zaffari',
      data: {'notification_id': '42', 'type': 'offer', 'channel': 'default'},
    );

    testWidgets('em primeiro plano: mostra a local e refresca a lista',
        (tester) async {
      _CountingContent.listCalls = 0;
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
          push: (_) => rig.push,
          devices: (_) => rig.devices,
          content: (ref) => _CountingContent(ref),
        ),
      );
      final before = _CountingContent.listCalls;
      expect(before, greaterThan(0));

      rig.push.emitMessage(message);
      await tester.pumpAndSettle();

      expect(rig.push.shown.single.notificationId, 42);
      expect(_CountingContent.listCalls, before + 1);
    });

    testWidgets('toque na notificação abre a lista', (tester) async {
      final rig = _Rig(permission: PushPermission.granted);
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      expect(find.byType(NotificationsScreen), findsNothing);

      rig.push.emitOpened(message);
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });

    testWidgets('app aberta pelo toque (terminada) abre a lista',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted)
        ..push.initialMessage = message;
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });
  });

  group('mensagem inicial', () {
    const message = PushMessage(title: 'Oferta', data: {'notification_id': '7'});

    testWidgets('abre a lista mesmo que o registo no servidor falhe',
        (tester) async {
      final push = FakePushService(
          permission: PushPermission.granted, initialMessage: message);
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
            push: (_) => push, devices: (_) => _OfflineDevices()),
      );
      expect(find.byType(NotificationsScreen), findsOneWidget);
    });

    testWidgets('só navega uma vez por processo (o plugin local não consome)',
        (tester) async {
      final rig = _Rig(permission: PushPermission.granted)
        ..push.initialMessage = message
        ..push.consumeInitial = false;
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: rig.repos);
      expect(find.byType(NotificationsScreen), findsOneWidget);

      // O utilizador volta à home; um novo sync (login, resume) não pode
      // voltar a saltar para a lista.
      await tester.tap(find.descendant(
          of: find.byType(NavigationBar), matching: find.text('Início')));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationsScreen), findsNothing);

      final done = _container(tester)
          .read(pushControllerProvider.notifier)
          .syncOnStart(testUser.id);
      await tester.pumpAndSettle();
      await done;
      expect(find.byType(NotificationsScreen), findsNothing);
    });
  });

  group('PushBootstrap', () {
    tearDown(PushBootstrap.reset);

    test('Firebase a falhar ⇒ indisponível, sem rebentar', () async {
      await PushBootstrap.init(
          initialize: () async => throw StateError('sem google-services.json'));
      expect(PushBootstrap.available, isFalse);

      // E o serviço por omissão passa a ser o inerte.
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(await container.read(pushServiceProvider).permissionStatus(),
          PushPermission.unsupported);
    });

    test('Firebase OK ⇒ disponível', () async {
      await PushBootstrap.init(initialize: () async {});
      expect(PushBootstrap.available, isTrue);
    });
  });

  group('ApiDeviceRepository', () {
    const base = 'http://test.local/api/v2';
    late Dio dio;
    late DioAdapter adapter;
    late ApiDeviceRepository repo;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: base));
      adapter = DioAdapter(dio: dio);
      repo = ApiDeviceRepository(dio);
    });

    test('POST /me/devices com o corpo do contrato', () async {
      adapter.onPost('/me/devices', (s) => s.reply(204, null), data: {
        'token': 'abc-token-00000000000000',
        'platform': 'android',
        'app_version': '2.0.0',
      });
      await repo.register(
          token: 'abc-token-00000000000000',
          platform: 'android',
          appVersion: '2.0.0');
    });

    test('DELETE /me/devices leva o token no corpo', () async {
      adapter.onDelete('/me/devices', (s) => s.reply(204, null),
          data: {'token': 'abc-token-00000000000000'});
      await repo.unregister('abc-token-00000000000000');
    });

    test('401 sobe como ApiException', () async {
      adapter.onPost('/me/devices',
          (s) => s.reply(401, {'message': 'Unauthenticated.'}),
          data: Matchers.any);
      await expectLater(
        repo.register(token: 'abc-token-00000000000000', platform: 'ios'),
        throwsA(isA<ApiException>()
            .having((e) => e.isUnauthorized, 'isUnauthorized', isTrue)),
      );
    });
  });
}
