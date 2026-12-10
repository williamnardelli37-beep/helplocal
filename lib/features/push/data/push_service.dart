import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/push_bootstrap.dart';
import '../domain/push_state.dart';
import 'firebase_push_service.dart';

export '../domain/push_state.dart';

/// Fronteira com o SO/Firebase — tudo o que o [PushController] precisa,
/// sem tocar em plugins (os testes usam o `FakePushService`).
abstract class PushService {
  Future<PushPermission> permissionStatus();

  /// Mostra o pedido do SO (uma vez) e devolve o estado resultante.
  Future<PushPermission> requestPermission();

  Future<bool> openSettings();

  /// Token FCM; `null` se o dispositivo não o conseguir obter.
  Future<String?> getToken();
  Future<void> deleteToken();

  Stream<String> get onTokenRefresh;

  /// Mensagem recebida com a app em primeiro plano.
  Stream<PushMessage> get onMessage;

  /// Toque numa notificação (do SO ou local) com a app viva.
  Stream<PushMessage> get onMessageOpenedApp;

  /// Notificação que abriu a app a partir de terminada.
  Future<PushMessage?> getInitialMessage();

  /// Desenha a notificação (Android): em primeiro plano sempre e, no push
  /// v1.6 só `data`, também em segundo plano. No iOS o SO já a mostra.
  Future<void> showLocal(PushMessage message);
}

/// Sem Firebase (config em falta, plataforma sem suporte): tudo inerte.
class UnsupportedPushService implements PushService {
  const UnsupportedPushService();

  @override
  Future<PushPermission> permissionStatus() async => PushPermission.unsupported;
  @override
  Future<PushPermission> requestPermission() async =>
      PushPermission.unsupported;
  @override
  Future<bool> openSettings() async => false;
  @override
  Future<String?> getToken() async => null;
  @override
  Future<void> deleteToken() async {}
  @override
  Stream<String> get onTokenRefresh => const Stream.empty();
  @override
  Stream<PushMessage> get onMessage => const Stream.empty();
  @override
  Stream<PushMessage> get onMessageOpenedApp => const Stream.empty();
  @override
  Future<PushMessage?> getInitialMessage() async => null;
  @override
  Future<void> showLocal(PushMessage message) async {}
}

final pushServiceProvider = Provider<PushService>((ref) =>
    PushBootstrap.available
        ? FirebasePushService.instance
        : const UnsupportedPushService());
