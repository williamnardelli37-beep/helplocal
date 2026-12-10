import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/domain/auth_tokens.dart';
import '../config/app_config.dart';
import 'token_storage.dart';

/// Contador que sobe quando a sessão morre (refresh falhou). O
/// `AuthController` escuta-o para fazer logout — o interceptor **não**
/// lê o controller directamente (evita o ciclo controller→repo→dio→controller).
class SessionExpiredNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void expire() => state++;
}

final sessionExpiredProvider =
    NotifierProvider<SessionExpiredNotifier, int>(SessionExpiredNotifier.new);

/// Anexa o Bearer e, num `401` fora de `/auth/*`, tenta **um** refresh
/// (com lock partilhado para pedidos concorrentes) e repete o pedido.
class AuthInterceptor extends Interceptor {
  AuthInterceptor({
    required this.storage,
    required this.refreshClient,
    required this.onSessionExpired,
  });

  /// Marca nas `RequestOptions.extra` para rotas de auth (login, refresh,
  /// logout…): um 401 aqui é resposta legítima, não sessão expirada.
  static const skipAuthRefresh = 'skipAuthRefresh';
  static const _retried = 'authRetried';

  final TokenStorage storage;

  /// Dio **sem** interceptores, com as mesmas `BaseOptions` — usado para o
  /// refresh e para repetir o pedido original sem voltar a entrar aqui.
  final Dio refreshClient;
  final VoidCallback onSessionExpired;

  Completer<bool>? _refreshing;

  @override
  Future<void> onRequest(
      RequestOptions options, RequestInterceptorHandler handler) async {
    final tokens = await storage.readTokens();
    if (tokens != null && !options.headers.containsKey('Authorization')) {
      options.headers['Authorization'] = 'Bearer ${tokens.accessToken}';
    }
    handler.next(options);
  }

  @override
  Future<void> onError(
      DioException err, ErrorInterceptorHandler handler) async {
    final options = err.requestOptions;
    final is401 = err.response?.statusCode == 401;
    if (!is401 ||
        options.extra[skipAuthRefresh] == true ||
        options.extra[_retried] == true) {
      handler.next(err);
      return;
    }

    final refreshed = await _refresh();
    if (!refreshed) {
      await storage.clear();
      onSessionExpired();
      handler.next(err);
      return;
    }

    final tokens = await storage.readTokens();
    options.headers['Authorization'] = 'Bearer ${tokens!.accessToken}';
    options.extra[_retried] = true;
    try {
      handler.resolve(await refreshClient.fetch<dynamic>(options));
    } on DioException catch (e) {
      handler.next(e);
    }
  }

  /// Um refresh de cada vez: quem chega durante o refresh espera o mesmo
  /// resultado.
  Future<bool> _refresh() {
    final pending = _refreshing;
    if (pending != null) return pending.future;
    final completer = Completer<bool>();
    _refreshing = completer;
    _doRefresh().then(completer.complete).whenComplete(() {
      _refreshing = null;
    });
    return completer.future;
  }

  Future<bool> _doRefresh() async {
    try {
      final current = await storage.readTokens();
      if (current == null) return false;
      final response = await refreshClient.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': current.refreshToken},
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic>) return false;
      await storage.writeTokens(AuthTokens.fromJson(data));
      return true;
    } catch (_) {
      return false;
    }
  }
}

BaseOptions _baseOptions(String baseUrl) => BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
    );

/// Constrói o Dio autenticado. Separado do provider para os testes
/// injectarem storage e callbacks sem Riverpod.
({Dio dio, Dio refreshClient}) buildApiClient({
  required String baseUrl,
  required TokenStorage storage,
  required VoidCallback onSessionExpired,
}) {
  final refreshClient = Dio(_baseOptions(baseUrl));
  final dio = Dio(_baseOptions(baseUrl))
    ..interceptors.add(AuthInterceptor(
      storage: storage,
      refreshClient: refreshClient,
      onSessionExpired: onSessionExpired,
    ));
  return (dio: dio, refreshClient: refreshClient);
}

final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  return buildApiClient(
    baseUrl: config.apiBaseUrl,
    storage: ref.watch(tokenStorageProvider),
    onSessionExpired: () => ref.read(sessionExpiredProvider.notifier).expire(),
  ).dio;
});

/// Rótulo dos tokens no backend (`device_name`), ex.: `ios`, `android`.
final deviceNameProvider =
    Provider<String>((ref) => defaultTargetPlatform.name);
