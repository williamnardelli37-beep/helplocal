import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../push/application/push_controller.dart';
import '../data/auth_repository.dart';

/// Estado global de autenticação (Riverpod 3 `AsyncNotifier`).
///
/// `null` = sem sessão; [AuthSession] = autenticado. O arranque devolve
/// **imediatamente** a sessão em cache (tokens + user) e revalida com
/// `/auth/me` em segundo plano. Nunca termina em `AsyncError` no arranque:
/// o redirect do router trata `value == null` como deslogado.
class AuthController extends AsyncNotifier<AuthSession?> {
  @override
  Future<AuthSession?> build() async {
    // Refresh falhado no interceptor ⇒ sessão morta.
    ref.listen(sessionExpiredProvider, (prev, next) {
      if (prev != null && next != prev) _onSessionExpired();
    });
    final storage = ref.read(tokenStorageProvider);
    final tokens = await storage.readTokens();
    final user = await storage.readUser();
    if (tokens == null || user == null) return null;
    final cached = AuthSession(tokens: tokens, user: user);
    unawaited(_revalidate());
    _syncPush(user.id);
    return cached;
  }

  /// `/auth/me` em segundo plano: 200 actualiza o utilizador; 401 (após
  /// refresh falhado) limpa; erro de rede mantém a cache.
  Future<void> _revalidate() async {
    try {
      final user = await ref.read(authRepositoryProvider).me();
      final current = state.value;
      if (current == null) return;
      // Sem alterações: não emitir (evita rebuilds e reinícios de
      // providers que dependem da sessão, como a origem do mapa).
      if (jsonEncode(user.toJson()) == jsonEncode(current.user.toJson())) {
        return;
      }
      await ref.read(tokenStorageProvider).writeUser(user);
      state = AsyncData(current.copyWith(user: user));
    } on ApiException catch (e) {
      if (e.isUnauthorized) await _clear();
    } catch (_) {
      // Sem rede: fica com a cache.
    }
  }

  /// Sessão válida ⇒ o push regista o dispositivo (sem pedir permissão).
  void _syncPush(int userId) =>
      unawaited(ref.read(pushControllerProvider.notifier).syncOnStart(userId));

  Future<void> _persist(AuthSession session) async {
    final storage = ref.read(tokenStorageProvider);
    await storage.writeTokens(session.tokens);
    await storage.writeUser(session.user);
  }

  Future<void> _clear() async {
    await ref.read(tokenStorageProvider).clear();
    state = const AsyncData(null);
  }

  void _onSessionExpired() {
    // O interceptor já limpou o storage. Sem bearer não há `DELETE
    // /me/devices`: o push só esquece o token local.
    unawaited(ref.read(pushControllerProvider.notifier).onSessionExpired());
    state = const AsyncData(null);
  }

  Future<void> login(
      {required String identifier, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final session = await ref
          .read(authRepositoryProvider)
          .login(identifier: identifier, password: password);
      await _persist(session);
      _syncPush(session.user.id);
      return session;
    });
  }

  Future<void> register(RegisterData data) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final session = await ref.read(authRepositoryProvider).register(data);
      await _persist(session);
      _syncPush(session.user.id);
      return session;
    });
  }

  /// Revoga no backend (best-effort) e limpa localmente.
  Future<void> logout() async {
    // Primeiro o dispositivo: o `DELETE /me/devices` precisa do bearer.
    await ref.read(pushControllerProvider.notifier).onLogout();
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {}
    await _clear();
  }

  /// `PATCH /auth/me` — persiste e actualiza `session.user`. `422` por
  /// campo sobe como `ApiException` para o ecrã tratar.
  Future<void> updateProfile(ProfileUpdate data) async {
    final updated = await ref.read(authRepositoryProvider).updateProfile(data);
    final current = state.value;
    if (current == null) return;
    await ref.read(tokenStorageProvider).writeUser(updated);
    state = AsyncData(current.copyWith(user: updated));
  }

  /// `PUT /auth/password` — a sessão actual mantém-se. Senha actual errada
  /// sobe como `WrongPasswordException`.
  Future<void> changePassword(
          {required String currentPassword, required String password}) =>
      ref.read(authRepositoryProvider).changePassword(
          currentPassword: currentPassword, password: password);

  /// Recarrega o utilizador (ex.: depois de confirmar o email).
  Future<void> refreshUser() => _revalidate();
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, AuthSession?>(AuthController.new);
