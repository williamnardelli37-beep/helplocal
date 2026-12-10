import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_router.dart';
import '../../content/application/content_providers.dart';
import '../data/device_repository.dart';
import '../data/push_service.dart';

/// O dispositivo não conseguiu obter um token FCM.
class PushTokenUnavailable implements Exception {
  const PushTokenUnavailable();
}

/// Push **neste dispositivo**: permissão do SO, token FCM e o registo no
/// backend. A permissão nunca é pedida no arranque — só quando o
/// utilizador liga o toggle ([enable]).
///
/// `push.enabled` / `push.token` / `push.userId` ficam em
/// `SharedPreferences` (não são segredo) para não repetir o `POST` a cada
/// arranque.
class PushController extends Notifier<PushState> {
  static const enabledKey = 'push.enabled';
  static const tokenKey = 'push.token';
  static const userKey = 'push.userId';
  static const _unregisterTimeout = Duration(seconds: 3);

  PushService get _service => ref.read(pushServiceProvider);
  DeviceRepository get _devices => ref.read(deviceRepositoryProvider);

  /// Utilizador da sessão actual, entregue pelo `AuthController`.
  int? _userId;
  bool _initialHandled = false;

  static String get _platform =>
      defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android';

  @override
  PushState build() {
    final service = ref.watch(pushServiceProvider);
    final subs = <StreamSubscription<void>>[
      // Um erro num stream do plugin nunca pode chegar à zona da app.
      service.onTokenRefresh.listen(_onTokenRefresh, onError: (_) {}),
      service.onMessage.listen(_onForegroundMessage, onError: (_) {}),
      service.onMessageOpenedApp
          .listen((_) => _openNotifications(), onError: (_) {}),
    ];
    ref.onDispose(() {
      for (final s in subs) {
        unawaited(s.cancel());
      }
    });
    return const PushState();
  }

  /// Toggle ligado: pede a permissão (só se nunca foi pedida) e regista o
  /// token. Erros de rede no registo sobem para o ecrã avisar.
  Future<void> enable() async {
    var permission = await _service.permissionStatus();
    if (permission == PushPermission.notDetermined) {
      permission = await _service.requestPermission();
    }
    if (permission != PushPermission.granted) {
      state = state.copyWith(permission: permission, enabled: false);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, true);
    state = state.copyWith(permission: permission, enabled: true);
    try {
      await _register(force: true);
    } catch (_) {
      // Sem registo no servidor não há push: o toggle volta atrás e o
      // próximo arranque tenta de novo (a escolha fica guardada).
      state = state.copyWith(enabled: false);
      rethrow;
    }
  }

  /// Toggle desligado: tira o token do servidor e invalida-o no FCM.
  Future<void> disable() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(enabledKey, false);
    final token = prefs.getString(tokenKey) ?? state.registeredToken;
    state = state.copyWith(enabled: false, registeredToken: () => null);
    await _forget(prefs);
    if (token != null) await _unregisterQuietly(token);
    try {
      await _service.deleteToken();
    } catch (_) {}
  }

  /// Sessão válida (arranque, login, registo). **Sem prompt**: só regista
  /// se a permissão já existir e o utilizador não tiver desligado o push.
  Future<void> syncOnStart(int userId) async {
    _userId = userId;
    try {
      final prefs = await SharedPreferences.getInstance();
      final permission = await _service.permissionStatus();
      final wanted = prefs.getBool(enabledKey) != false;
      final active = wanted && permission == PushPermission.granted;
      state = state.copyWith(permission: permission, enabled: active);
      // Primeiro o toque que abriu a app: não pode depender do registo
      // (sem rede, o POST falha e o utilizador ficava na home).
      await _consumeInitialMessage();
      if (active) await _register(force: false);
    } catch (_) {
      // Best-effort: o push nunca impede o arranque.
    }
  }

  /// A notificação que abriu a app só se trata **uma vez por processo** —
  /// o `syncOnStart` corre também no login e no resume.
  Future<void> _consumeInitialMessage() async {
    if (_initialHandled) return;
    _initialHandled = true;
    try {
      if (await _service.getInitialMessage() != null) _openNotifications();
    } catch (_) {}
  }

  /// De volta do segundo plano: a permissão pode ter mudado nas definições.
  Future<void> onResume() async {
    try {
      final permission = await _service.permissionStatus();
      if (permission == state.permission) return;
      if (permission == PushPermission.granted) {
        state = state.copyWith(permission: permission);
        final userId = _userId;
        if (userId != null) await syncOnStart(userId);
        return;
      }
      // Revogada: o token deixa de servir.
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString(tokenKey);
      state = PushState(permission: permission);
      await _forget(prefs);
      if (token != null) await _unregisterQuietly(token);
    } catch (_) {}
  }

  /// Relê a permissão ao abrir o ecrã de definições.
  Future<void> refreshPermission() async {
    final permission = await _service.permissionStatus();
    if (permission != state.permission) {
      state = state.copyWith(
        permission: permission,
        enabled: state.enabled && permission == PushPermission.granted,
      );
    }
  }

  Future<bool> openSettings() => _service.openSettings();

  /// Antes do `POST /auth/logout` (o `DELETE` precisa do bearer).
  Future<void> onLogout() async {
    _userId = null;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(tokenKey);
    await _forget(prefs);
    state = state.copyWith(registeredToken: () => null);
    if (token != null) await _unregisterQuietly(token);
  }

  /// Sessão expirada: já não há bearer — só se esquece o token local.
  Future<void> onSessionExpired() async {
    _userId = null;
    await _forget(await SharedPreferences.getInstance());
    state = state.copyWith(registeredToken: () => null);
  }

  /// `DELETE` best-effort e curto: offline, o logout e o toggle não ficam
  /// à espera do timeout da rede.
  Future<void> _unregisterQuietly(String token) async {
    try {
      await _devices.unregister(token).timeout(_unregisterTimeout);
    } catch (_) {}
  }

  Future<void> _forget(SharedPreferences prefs) async {
    await prefs.remove(tokenKey);
    await prefs.remove(userKey);
  }

  Future<void> _register({required bool force, String? token}) async {
    final userId = _userId;
    if (userId == null) return;
    token ??= await _service.getToken();
    if (token == null) {
      // Sem Play Services/APNs não há token: ao ligar o toggle é falha
      // (o ecrã repõe-no e avisa); no arranque fica para a próxima.
      if (force) throw const PushTokenUnavailable();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final same = prefs.getString(tokenKey) == token &&
        prefs.getInt(userKey) == userId;
    if (force || !same) {
      await _devices.register(
          token: token, platform: _platform, appVersion: appVersion);
      await prefs.setString(tokenKey, token);
      await prefs.setInt(userKey, userId);
    }
    state = state.copyWith(registeredToken: () => token);
  }

  Future<void> _onTokenRefresh(String token) async {
    if (!state.isActive) return;
    try {
      final old = (await SharedPreferences.getInstance()).getString(tokenKey);
      await _register(force: false, token: token);
      if (old != null && old != token) await _unregisterQuietly(old);
    } catch (_) {}
  }

  /// Em primeiro plano o SO não mostra a notificação: mostramo-la nós e
  /// refrescamos a lista e o badge.
  void _onForegroundMessage(PushMessage message) {
    ref.invalidate(notificationsProvider);
    unawaited(_service.showLocal(message).catchError((_) {}));
  }

  /// O toque abre sempre a lista (deep links por tipo ficam para depois).
  void _openNotifications() {
    ref.invalidate(notificationsProvider);
    ref.read(routerProvider).go(AppRoutes.notifications);
  }
}

final pushControllerProvider =
    NotifierProvider<PushController, PushState>(PushController.new);
