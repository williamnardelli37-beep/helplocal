import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/network/api_client.dart';
import 'package:helplocal_app/core/network/token_storage.dart';
import 'package:helplocal_app/features/auth/domain/auth_tokens.dart';
import 'package:helplocal_app/features/auth/domain/user.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';

import 'test_utils.dart';

const _base = 'http://api.test/api/v2';

/// Storage em memória — sem plugins.
class MemoryTokenStorage implements TokenStorage {
  MemoryTokenStorage({this.tokens, this.user});

  AuthTokens? tokens;
  User? user;
  int clears = 0;

  @override
  Future<AuthTokens?> readTokens() async => tokens;
  @override
  Future<void> writeTokens(AuthTokens t) async => tokens = t;
  @override
  Future<User?> readUser() async => user;
  @override
  Future<void> writeUser(User u) async => user = u;
  @override
  Future<void> clear() async {
    clears++;
    tokens = null;
    user = null;
  }
}

AuthTokens _tokens(String access, String refresh) => AuthTokens(
      accessToken: access,
      accessExpiresAt: DateTime(2099),
      refreshToken: refresh,
      refreshExpiresAt: DateTime(2099),
    );

Map<String, dynamic> _refreshPayload(String access, String refresh) => {
      'data': {
        'token_type': 'Bearer',
        'access_token': access,
        'access_expires_at': '2099-01-01T00:00:00Z',
        'refresh_token': refresh,
        'refresh_expires_at': '2099-01-01T00:00:00Z',
      },
    };

void main() {
  group('AuthInterceptor', () {
    late MemoryTokenStorage storage;
    late Dio dio;
    late DioAdapter apiAdapter;
    late DioAdapter refreshAdapter;
    var expired = 0;

    setUp(() {
      expired = 0;
      storage = MemoryTokenStorage(tokens: _tokens('old-access', 'old-refresh'));
      final client = buildApiClient(
        baseUrl: _base,
        storage: storage,
        onSessionExpired: () => expired++,
      );
      dio = client.dio;
      apiAdapter = DioAdapter(dio: dio);
      refreshAdapter = DioAdapter(dio: client.refreshClient);
    });

    test('anexa o Bearer do storage', () async {
      apiAdapter.onGet(
        '/auth/me',
        (server) => server.reply(200, {'ok': true}),
        headers: {'Authorization': 'Bearer old-access'},
      );
      final r = await dio.get<Map<String, dynamic>>('/auth/me');
      expect(r.data, {'ok': true});
    });

    test('401 em rota protegida → refresh → repete com o token novo',
        () async {
      apiAdapter.onGet(
        '/auth/me',
        (server) => server.reply(401, {'message': 'x', 'code': 'token_invalid'}),
        headers: {'Authorization': 'Bearer old-access'},
      );
      refreshAdapter
        ..onPost(
          '/auth/refresh',
          (server) => server.reply(200, _refreshPayload('new-access', 'new-refresh')),
          data: {'refresh_token': 'old-refresh'},
        )
        ..onGet(
          '/auth/me',
          (server) => server.reply(200, {'data': {'id': 1}}),
          headers: {'Authorization': 'Bearer new-access'},
        );

      final r = await dio.get<Map<String, dynamic>>('/auth/me');

      expect(r.statusCode, 200);
      expect(storage.tokens?.accessToken, 'new-access');
      expect(storage.tokens?.refreshToken, 'new-refresh');
      expect(expired, 0);
    });

    test('refresh falhado limpa o storage e sinaliza sessão expirada',
        () async {
      apiAdapter.onGet(
        '/auth/me',
        (server) => server.reply(401, {'message': 'x'}),
      );
      refreshAdapter.onPost(
        '/auth/refresh',
        (server) => server.reply(401, {'message': 'x', 'code': 'refresh_reused'}),
        data: Matchers.any,
      );

      await expectLater(
        dio.get<dynamic>('/auth/me'),
        throwsA(isA<DioException>()
            .having((e) => e.response?.statusCode, 'status', 401)),
      );
      expect(storage.tokens, isNull);
      expect(storage.clears, 1);
      expect(expired, 1);
    });

    test('401 em /auth/login não tenta refresh nem faz logout', () async {
      apiAdapter.onPost(
        '/auth/login',
        (server) => server.reply(401, {'code': 'invalid_credentials'}),
        data: Matchers.any,
      );

      await expectLater(
        dio.post<dynamic>(
          '/auth/login',
          data: {'login': 'a@b.co', 'password': 'x'},
          options: Options(extra: const {AuthInterceptor.skipAuthRefresh: true}),
        ),
        throwsA(isA<DioException>()),
      );
      expect(storage.tokens?.accessToken, 'old-access');
      expect(expired, 0);
    });
  });

  testWidgets('sessão expirada → estado null → redirect para /login',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    expect(find.text('Olá, Alisson!'), findsOneWidget);

    final container = ProviderScope.containerOf(
        tester.element(find.byType(HelpLocalApp)));
    container.read(sessionExpiredProvider.notifier).expire();
    await tester.pumpAndSettle();

    expect(find.text('Bem-vindo de volta'), findsOneWidget);
    expect(find.text('Olá, Alisson!'), findsNothing);
  });
}
