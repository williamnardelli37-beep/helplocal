import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/features/auth/data/api_auth_repository.dart';
import 'package:helplocal_app/features/auth/data/auth_repository.dart';
import 'package:helplocal_app/features/auth/data/mock_auth_repository.dart';
import 'package:helplocal_app/features/map/application/gps_service.dart';
import 'package:helplocal_app/features/profile/presentation/change_password_screen.dart';
import 'package:helplocal_app/features/profile/presentation/my_data_screen.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_utils.dart';

/// A lista do formulário aberto: com um detalhe aberto, o menu do perfil
/// continua por baixo no Stack (e o seu scroll é o primeiro na árvore).
Finder get _topScrollable {
  for (final screen in [MyDataScreen, ChangePasswordScreen]) {
    final inScreen = find.descendant(
        of: find.byType(screen), matching: find.byType(Scrollable));
    if (inScreen.evaluate().isNotEmpty) return inScreen.first;
  }
  return find.byType(Scrollable).first;
}

Future<void> _tapSave(WidgetTester tester) async {
  await tester.scrollUntilVisible(find.text('GUARDAR'), 200,
      scrollable: _topScrollable);
  await tester.tap(find.text('GUARDAR'));
  await tester.pumpAndSettle();
}

Future<void> _openMyData(WidgetTester tester) async {
  await tester.tap(find.text('A').first); // avatar → perfil
  await tester.pumpAndSettle();
  await tester.tap(find.text('Meus dados'));
  await tester.pumpAndSettle();
}

/// Backend a recusar o perfil com um 422 configurável; regista o pedido.
class _RejectingAuth extends MockAuthRepository {
  _RejectingAuth(super.ref, this.error);

  final Exception error;

  @override
  Future<User> updateProfile(ProfileUpdate data) async => throw error;

  @override
  Future<void> changePassword(
      {required String currentPassword, required String password}) async {
    throw error;
  }
}

/// Backend que aceita e regista o `ProfileUpdate` recebido.
class _RecordingAuth extends MockAuthRepository {
  _RecordingAuth(super.ref);

  static ProfileUpdate? lastUpdate;

  @override
  Future<User> updateProfile(ProfileUpdate data) {
    lastUpdate = data;
    return super.updateProfile(data);
  }
}

/// GPS fixo à porta do Zaffari (m001), a ~1 km da morada do Alisson.
class _GpsAtZaffari implements GpsService {
  @override
  Future<GpsAccess> access() async =>
      await requestAccess() ? GpsAccess.granted : GpsAccess.denied;

  @override
  Future<void> openSettings(GpsAccess reason) async {}

  @override
  Future<bool> requestAccess() async => true;
  @override
  Future<LatLng> current() async => const LatLng(-29.1601, -51.1685);
  @override
  Stream<LatLng> watch() => const Stream.empty();
}

ApiException _validation(Map<String, List<String>> errors) => ApiException(
    statusCode: 422, message: 'Os dados enviados são inválidos.', fieldErrors: errors);

Future<void> _openChangePassword(WidgetTester tester) async {
  await tester.tap(find.text('A').first);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Alterar senha'));
  await tester.pumpAndSettle();
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Senha actual'), '123456');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Nova senha'), 'novasenha8');
  await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirmar senha'), 'novasenha8');
}

void main() {
  const base = 'http://api.test/api/v2';

  group('422 nunca é engolido', () {
    testWidgets('erro sem campo ligado (address.lat, role) aparece em snackbar',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
            auth: (ref) => _RejectingAuth(
                ref,
                _validation({
                  'address.lat': ['Latitude inválida.'],
                  'role': ['Campo não editável.'],
                }))),
      );
      await _openMyData(tester);
      await _tapSave(tester);

      expect(find.text('Os dados enviados são inválidos.'), findsOneWidget);
      expect(find.text('Editar dados'), findsOneWidget); // continua no ecrã
    });

    testWidgets('gender e address.cep aparecem no próprio campo',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
            auth: (ref) => _RejectingAuth(
                ref,
                _validation({
                  'gender': ['Gênero inválido.'],
                  'address.cep': ['O CEP deve ter 8 dígitos.'],
                }))),
      );
      await _openMyData(tester);
      await _tapSave(tester);

      await tester.scrollUntilVisible(find.text('Gênero inválido.'), -200,
          scrollable: _topScrollable);
      expect(find.text('Gênero inválido.'), findsOneWidget);
      await tester.scrollUntilVisible(
          find.text('O CEP deve ter 8 dígitos.'), 200,
          scrollable: _topScrollable);
      expect(find.text('O CEP deve ter 8 dígitos.'), findsOneWidget);
      // Todas as chaves têm campo: sem snackbar genérico a duplicar.
      expect(find.text('Os dados enviados são inválidos.'), findsNothing);
    });

    testWidgets('alterar senha: errors.password vai para o campo "Nova senha"',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
            auth: (ref) => _RejectingAuth(
                ref,
                _validation({
                  'password': ['A nova senha deve ser diferente da actual.'],
                }))),
      );
      await _openChangePassword(tester);
      await _tapSave(tester);

      expect(find.text('A nova senha deve ser diferente da actual.'),
          findsOneWidget);
      expect(find.text('Senha actual incorrecta.'), findsNothing);
    });

    testWidgets('alterar senha: sem rede mostra mensagem própria',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(
            auth: (ref) => _RejectingAuth(ref, const NetworkException())),
      );
      await _openChangePassword(tester);
      await _tapSave(tester);

      expect(find.text('Sem ligação à internet. Tente novamente.'),
          findsOneWidget);
      expect(find.text('Algo correu mal. Tente novamente.'), findsNothing);
    });
  });

  group('contrato do PATCH', () {
    testWidgets('cep vai em 8 dígitos, sem hífen', (tester) async {
      _RecordingAuth.lastUpdate = null;
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        repos: TestRepositories(auth: (ref) => _RecordingAuth(ref)),
      );
      await _openMyData(tester);
      await _tapSave(tester);

      // O Alisson do db.json tem "95020-450".
      expect(_RecordingAuth.lastUpdate?.cep, '95020450');
      expect(_RecordingAuth.lastUpdate?.phone, '5554999110001');
      expect(_RecordingAuth.lastUpdate?.birthDate, '1994-03-12');
    });
  });

  group('morada e home', () {
    testWidgets('mudar lat/lng pelo GPS reordena os mercados da home',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        overrides: [gpsServiceProvider.overrideWithValue(_GpsAtZaffari())],
      );
      // Da morada do Alisson, o Sam's Club vem antes do Zaffari.
      double top(String name) => tester.getTopLeft(find.text(name)).dy;
      expect(top("Sam's Club"), lessThan(top('Zaffari')));

      await _openMyData(tester);
      await tester.scrollUntilVisible(
          find.text('Usar a minha localização actual'), 200,
          scrollable: _topScrollable);
      await tester.ensureVisible(find.text('Usar a minha localização actual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar a minha localização actual'));
      await tester.pumpAndSettle();
      expect(find.text('Localização capturada.'), findsOneWidget);
      // O snackbar flutua sobre o GUARDAR e interceptaria o toque.
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .clearSnackBars();
      await tester.pumpAndSettle();
      await _tapSave(tester); // guarda e volta ao perfil

      await tester.tap(find.byType(BackButton)); // perfil → home
      await tester.pumpAndSettle();

      // À porta do Zaffari, ele passa a ser o 1.º cartão da home.
      expect(find.text('± 0.0 km'), findsOneWidget);
      expect(top('Zaffari'), lessThan(top("Sam's Club")));
    });
  });

  group('morada e localização', () {
    const warning = 'A morada mudou, mas a localização guardada';

    testWidgets('mudar a morada avisa que as coordenadas são as antigas',
        (tester) async {
      await pumpTestApp(
        tester,
        prefs: testSessionPrefs,
        overrides: [gpsServiceProvider.overrideWithValue(_GpsAtZaffari())],
      );
      await _openMyData(tester);
      expect(find.textContaining(warning), findsNothing);

      final street = find.widgetWithText(
          TextFormField, testUser.address.street!);
      await tester.scrollUntilVisible(street, 200,
          scrollable: _topScrollable);
      await tester.enterText(street, 'Rua Sinimbu');
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.textContaining(warning), 200,
          scrollable: _topScrollable);
      expect(find.textContaining(warning), findsOneWidget);

      // Recapturar a localização resolve o aviso.
      await tester.tap(find.text('Usar a minha localização actual'));
      await tester.pumpAndSettle();
      expect(find.textContaining(warning), findsNothing);
    });

    testWidgets('repor a morada original retira o aviso', (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs);
      await _openMyData(tester);
      final original = testUser.address.street!;
      final street = find.widgetWithText(TextFormField, original);
      await tester.scrollUntilVisible(street, 200,
          scrollable: _topScrollable);
      await tester.enterText(street, 'Outra rua');
      await tester.pumpAndSettle();
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Outra rua'), original);
      await tester.pumpAndSettle();
      expect(find.textContaining(warning), findsNothing);
    });
  });

  group('escolher no mapa', () {
    testWidgets('arrastar o mapa e confirmar grava o ponto escolhido',
        (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: TestRepositories(
        auth: (ref) => _RecordingAuth(ref),
      ));
      await _openMyData(tester);
      await tester.scrollUntilVisible(find.text('Escolher no mapa'), 200,
          scrollable: _topScrollable);
      await tester.tap(find.text('Escolher no mapa'));
      await tester.pumpAndSettle();

      // Parte da localização guardada; arrastar move o ponto sob o pino.
      expect(find.text('Escolher localização'), findsOneWidget);
      await tester.drag(find.byType(FlutterMap), const Offset(-150, 120));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CONFIRMAR LOCALIZAÇÃO'));
      await tester.pumpAndSettle();

      expect(find.text('Editar dados'), findsOneWidget);
      expect(find.text('Localização capturada.'), findsOneWidget);
      tester
          .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
          .clearSnackBars();
      await tester.pumpAndSettle();
      await _tapSave(tester);

      final sent = _RecordingAuth.lastUpdate!;
      final saved = testUser.address;
      expect(sent.lat, isNot(saved.lat));
      expect(sent.lng, isNot(saved.lng));
      // Arrastar para a esquerda leva o centro para leste; para baixo, norte.
      expect(sent.lng!, greaterThan(saved.lng!));
      expect(sent.lat!, greaterThan(saved.lat!));
    });

    testWidgets('voltar atrás não mexe na localização', (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs, repos: TestRepositories(
        auth: (ref) => _RecordingAuth(ref),
      ));
      await _openMyData(tester);
      await tester.scrollUntilVisible(find.text('Escolher no mapa'), 200,
          scrollable: _topScrollable);
      await tester.tap(find.text('Escolher no mapa'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(FlutterMap), const Offset(-150, 120));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      expect(find.text('Localização capturada.'), findsNothing);
      await _tapSave(tester);
      expect(_RecordingAuth.lastUpdate!.lat, testUser.address.lat);
      expect(_RecordingAuth.lastUpdate!.lng, testUser.address.lng);
    });
  });

  group('MockAuthRepository', () {
    test('depois de trocar a senha, o login só aceita a nova', () async {
      SharedPreferences.setMockInitialValues({});
      seedTestTokens();
      final container = ProviderContainer(overrides: testOverrides());
      addTearDown(container.dispose);
      final auth = container.read(authRepositoryProvider);

      await auth.changePassword(
          currentPassword: '123456', password: 'NovaSenha#2026');

      await expectLater(
        auth.login(identifier: testUser.email, password: '123456'),
        throwsA(isA<InvalidCredentialsException>()),
      );
      final session = await auth.login(
          identifier: testUser.email, password: 'NovaSenha#2026');
      expect(session.user.id, testUser.id);
    });
  });

  group('fluxo de edição (mock)', () {
    testWidgets('editar nome persiste entre "reinícios" da app',
        (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs);
      await _openMyData(tester);

      final nome = find.widgetWithText(TextFormField, 'Alisson Agostinetto');
      expect(nome, findsOneWidget);
      await tester.enterText(nome, 'Alisson A. Editado');
      await _tapSave(tester);

      // Voltou ao perfil e o cabeçalho reflecte o novo nome.
      expect(find.text('Alisson A. Editado'), findsOneWidget);

      // "Reinicia" no mesmo storage: a edição sobrevive (via /auth/me mock).
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpTestApp(tester, prefs: null);
      await tester.tap(find.text('A').first);
      await tester.pumpAndSettle();
      expect(find.text('Alisson A. Editado'), findsOneWidget);
    });

    testWidgets('alterar senha: senha actual errada é recusada',
        (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs);
      await tester.tap(find.text('A').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alterar senha'));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Senha actual'), 'errada');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nova senha'), 'novasenha8');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirmar senha'), 'novasenha8');
      await _tapSave(tester);

      expect(find.text('Senha actual incorrecta.'), findsOneWidget);
      expect(find.text('Alterar senha'), findsWidgets); // continua no ecrã
    });

    testWidgets('alterar senha: senha certa muda e volta ao perfil',
        (tester) async {
      await pumpTestApp(tester, prefs: testSessionPrefs);
      await tester.tap(find.text('A').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alterar senha'));
      await tester.pumpAndSettle();

      await tester.enterText(
          find.widgetWithText(TextFormField, 'Senha actual'), '123456');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Nova senha'), 'novasenha8');
      await tester.enterText(
          find.widgetWithText(TextFormField, 'Confirmar senha'), 'novasenha8');
      await _tapSave(tester);

      expect(find.text('Senha alterada com sucesso.'), findsOneWidget);
    });
  });

  group('ApiAuthRepository', () {
    late Dio dio;
    late DioAdapter adapter;
    late ApiAuthRepository repo;

    setUp(() {
      dio = Dio(BaseOptions(baseUrl: base));
      adapter = DioAdapter(dio: dio);
      repo = ApiAuthRepository(dio);
    });

    test('updateProfile faz PATCH /auth/me com address aninhado', () async {
      adapter.onPatch(
        '/auth/me',
        (server) => server.reply(200, {
          'data': {
            'id': 1,
            'name': 'Novo Nome',
            'email': 'alisson@helplocal.com.br',
            'phone': '5554999110001',
            'cpf': '03516947063',
            'birth_date': '1994-03-12',
            'gender': 'male',
            'role': 'consumer',
            'status': 'active',
            'address': {'city': 'Caxias do Sul', 'state': 'RS', 'lat': -29.1, 'lng': -51.1},
          },
        }),
        data: {
          'name': 'Novo Nome',
          'phone': '5554999110001',
          'birth_date': '1994-03-12',
          'gender': 'male',
          'address': {
            'street': null, 'number': null, 'district': null,
            'city': 'Caxias do Sul', 'state': 'RS', 'cep': null,
            'lat': -29.1, 'lng': -51.1,
          },
        },
      );
      final user = await repo.updateProfile(const ProfileUpdate(
        name: 'Novo Nome',
        phone: '5554999110001',
        birthDate: '1994-03-12',
        gender: Gender.male,
        street: null, number: null, district: null,
        city: 'Caxias do Sul', state: 'RS', cep: null,
        lat: -29.1, lng: -51.1,
      ));
      expect(user.name, 'Novo Nome');
      expect(user.address.latLng, isNotNull);
    });

    test('updateProfile 422 sobe como ApiException com fieldErrors', () async {
      adapter.onPatch(
        '/auth/me',
        (server) => server.reply(422, {
          'message': 'Inválido',
          'errors': {'phone': ['Telefone já em uso.']},
        }),
        data: Matchers.any,
      );
      await expectLater(
        repo.updateProfile(const ProfileUpdate(
          name: 'X', phone: '5554999110001', birthDate: '1994-03-12',
          gender: null, street: null, number: null, district: null,
          city: 'Caxias', state: 'RS', cep: null, lat: null, lng: null,
        )),
        throwsA(isA<ApiException>()
            .having((e) => e.fieldError('phone'), 'phone', 'Telefone já em uso.')),
      );
    });

    test('changePassword 422 em current_password → WrongPasswordException',
        () async {
      adapter.onPut(
        '/auth/password',
        (server) => server.reply(422, {
          'message': 'Inválido',
          'errors': {'current_password': ['A senha actual está errada.']},
        }),
        data: {
          'current_password': 'errada',
          'password': 'novasenha8',
          'password_confirmation': 'novasenha8',
        },
      );
      await expectLater(
        repo.changePassword(currentPassword: 'errada', password: 'novasenha8'),
        throwsA(isA<WrongPasswordException>()),
      );
    });
  });
}
