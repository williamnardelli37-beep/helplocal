import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/network/api_exception.dart';
import 'package:helplocal_app/features/auth/data/api_auth_repository.dart';
import 'package:helplocal_app/features/auth/data/auth_repository.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

const _base = 'http://api.test/api/v2';

Map<String, dynamic> _tokensPayload() => {
      'data': {
        'token_type': 'Bearer',
        'access_token': 'cmpk_1|abc',
        'access_expires_at': '2026-09-16T11:30:00-03:00',
        'refresh_token': 'cmpkr_xyz',
        'refresh_expires_at': '2026-10-16T10:30:00-03:00',
        'user': {
          'id': 42,
          'name': 'Alisson Agostinetto',
          'email': 'alisson@helplocal.com.br',
          'email_verified_at': null,
          'phone': '5554999110001',
          'cpf': '03516947063',
          'birth_date': '1994-03-12',
          'gender': 'male',
          'role': 'consumer',
          'status': 'active',
          'address': {
            'street': null,
            'number': null,
            'district': null,
            'city': 'Caxias do Sul',
            'state': 'RS',
            'cep': null,
            'lat': null,
            'lng': null,
          },
          'created_at': '2026-09-16T10:30:00-03:00',
        },
      },
    };

void main() {
  late Dio dio;
  late DioAdapter adapter;
  late ApiAuthRepository repo;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: _base));
    adapter = DioAdapter(dio: dio);
    repo = ApiAuthRepository(dio, deviceName: 'ios');
  });

  test('register envia o body canónico do contrato', () async {
    const data = RegisterData(
      name: 'Alisson Agostinetto',
      email: 'alisson@helplocal.com.br',
      phone: '5554999110001',
      cpf: '03516947063',
      birthDate: '1994-03-12',
      state: 'RS',
      city: 'Caxias do Sul',
      gender: Gender.male,
      password: 'senha-forte-8',
    );
    adapter.onPost(
      '/auth/register',
      (server) => server.reply(201, _tokensPayload()),
      data: {
        'name': 'Alisson Agostinetto',
        'email': 'alisson@helplocal.com.br',
        'phone': '5554999110001',
        'cpf': '03516947063',
        'birth_date': '1994-03-12',
        'state': 'RS',
        'city': 'Caxias do Sul',
        'gender': 'male',
        'password': 'senha-forte-8',
        'password_confirmation': 'senha-forte-8',
        'device_name': 'ios',
      },
    );

    final session = await repo.register(data);

    expect(session.tokens.accessToken, 'cmpk_1|abc');
    expect(session.user.id, 42);
    expect(session.user.gender, Gender.male);
    expect(session.user.emailVerified, isFalse);
    expect(session.user.address.city, 'Caxias do Sul');
    expect(session.user.address.latLng, isNull);
  });

  test('422 no registo vira ApiException com fieldErrors', () async {
    adapter.onPost(
      '/auth/register',
      (server) => server.reply(422, {
        'message': 'Os dados fornecidos são inválidos.',
        'errors': {
          'email': ['Este email já está em uso.'],
          'cpf': ['Este CPF já está cadastrado.'],
        },
      }),
      data: Matchers.any,
    );

    final future = repo.register(const RegisterData(
      name: 'A',
      email: 'a@b.co',
      phone: '5554999110001',
      cpf: '03516947063',
      birthDate: '1994-03-12',
      state: 'RS',
      city: 'Caxias',
      gender: null,
      password: '12345678',
    ));

    await expectLater(
      future,
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'status', 422)
          .having((e) => e.isValidation, 'isValidation', isTrue)
          .having((e) => e.fieldError('email'), 'email',
              'Este email já está em uso.')
          .having((e) => e.fieldError('cpf'), 'cpf',
              'Este CPF já está cadastrado.')),
    );
  });

  test('login 401 vira InvalidCredentialsException', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(401, {
        'message': 'Email ou senha incorretos.',
        'code': 'invalid_credentials',
      }),
      data: {'login': 'alisson@helplocal.com.br', 'password': 'x', 'device_name': 'ios'},
    );

    await expectLater(
      repo.login(identifier: 'alisson@helplocal.com.br', password: 'x'),
      throwsA(isA<InvalidCredentialsException>()),
    );
  });

  test('login 403 (suspenso) preserva message e code', () async {
    adapter.onPost(
      '/auth/login',
      (server) => server.reply(403, {
        'message': 'Conta suspensa.',
        'code': 'account_suspended',
      }),
      data: Matchers.any,
    );

    await expectLater(
      repo.login(identifier: '5554999110001', password: 'x'),
      throwsA(isA<ApiException>()
          .having((e) => e.code, 'code', 'account_suspended')
          .having((e) => e.message, 'message', 'Conta suspensa.')),
    );
  });

  test('forgot → verify-otp → reset percorre os endpoints do contrato',
      () async {
    adapter
      ..onPost(
        '/auth/password/forgot',
        (server) => server.reply(202, {
          'data': {'challenge_id': 'ch-1', 'channel': 'email'},
        }),
        data: {'identifier': '03516947063'},
      )
      ..onPost(
        '/auth/password/verify-otp',
        (server) => server.reply(200, {
          'data': {'reset_token': 'rt-1', 'expires_at': '2026-09-16T11:00:00-03:00'},
        }),
        data: {'challenge_id': 'ch-1', 'code': '123456'},
      )
      ..onPost(
        '/auth/password/reset',
        (server) => server.reply(204, null),
        data: {
          'reset_token': 'rt-1',
          'password': 'novasenha8',
          'password_confirmation': 'novasenha8',
        },
      );

    final challenge = await repo.forgotPassword(identifier: '03516947063');
    expect(challenge.challengeId, 'ch-1');
    final resetToken =
        await repo.verifyOtp(challengeId: 'ch-1', code: '123456');
    expect(resetToken, 'rt-1');
    await repo.resetPassword(resetToken: 'rt-1', password: 'novasenha8');
  });

  test('sem ligação vira NetworkException', () async {
    adapter.onGet(
      '/auth/me',
      (server) => server.throws(
        0,
        DioException.connectionError(
          requestOptions: RequestOptions(path: '/auth/me'),
          reason: 'offline',
        ),
      ),
    );

    await expectLater(repo.me(), throwsA(isA<NetworkException>()));
  });
}
