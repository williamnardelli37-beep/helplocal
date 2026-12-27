import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/cloud_notes.dart';
import '../../compare/application/compare_history_controller.dart';
import '../../search/application/search_history_controller.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/token_storage.dart';
import '../../push/application/push_controller.dart';
import '../data/auth_repository.dart';
import '../data/google_auth.dart';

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
      // Sessão Google não existe no repositório local.
      final tokens = await ref.read(tokenStorageProvider).readTokens();
      if (tokens?.accessToken.startsWith('google-') ?? false) {
        // Conta do Firebase: só a confirmação do e-mail pode ter mudado.
        if (!await GoogleAuth.emailVerified()) return;
        final current = state.value;
        if (current == null || current.user.emailVerified) return;
        final user = current.user.copyWith(emailVerifiedAt: DateTime.now());
        await ref.read(tokenStorageProvider).writeUser(user);
        state = AsyncData(current.copyWith(user: user));
        return;
      }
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

  /// Com Firebase configurado (e sem backend próprio), as contas são dele.
  bool get _firebaseAccounts =>
      GoogleAuth.ready && AppConfig.fromEnvironment.apiBaseUrl.isEmpty;

  Future<void> login(
      {required String identifier, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final AuthSession session;
      if (_firebaseAccounts) {
        try {
          session = _firebaseSession(
              await GoogleAuth.withEmail(identifier.trim(), password));
        } catch (_) {
          throw InvalidCredentialsException();
        }
      } else {
        session = await ref
            .read(authRepositoryProvider)
            .login(identifier: identifier, password: password);
      }
      await _persist(session);
      _syncPush(session.user.id);
      return session;
    });
  }

  AuthSession _firebaseSession(
      ({String uid, String name, String email, bool verified}) account) {
    final id = account.uid.codeUnits
        .fold<int>(0, (h, c) => (h * 31 + c) & 0x7fffffff);
    final expires = DateTime.now().add(const Duration(days: 30));
    return AuthSession(
      tokens: AuthTokens(
        accessToken: 'google-$id',
        accessExpiresAt: expires,
        refreshToken: 'google-$id',
        refreshExpiresAt: expires,
      ),
      user: User(
        id: id,
        name: account.name,
        email: account.email,
        emailVerifiedAt: account.verified ? DateTime.now() : null,
        phone: '',
        cpf: '',
        address: const Address(),
      ),
    );
  }

  Future<void> loginWithGoogle() async {
    final session = _firebaseSession(await GoogleAuth.signIn());
    await _persist(session);
    state = AsyncData(session);
    _syncPush(session.user.id);
  }

  Future<void> register(RegisterData data) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final AuthSession session;
      if (_firebaseAccounts) {
        try {
          session = _firebaseSession(await GoogleAuth.withEmail(
              data.email.trim(), data.password,
              newName: data.name));
        } catch (_) {
          throw const ApiException(
              statusCode: 422,
              message: 'Não foi possível criar a conta. O e-mail já pode estar em uso.');
        }
      } else {
        session = await ref.read(authRepositoryProvider).register(data);
      }
      await _persist(session);
      _syncPush(session.user.id);
      return session;
    });
  }

  /// Apaga notas e conta no Firebase e sai do app.
  Future<void> deleteAccount({String? password}) async {
    final id = state.value?.user.id;
    await GoogleAuth.deleteAccount(
        password: password, beforeDelete: CloudNotes.delete);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notes.$id');
    await prefs.remove('notes.$id.pending');
    await logout();
  }

  /// Revoga no backend (best-effort) e limpa localmente.
  Future<void> logout() async {
    final id = state.value?.user.id;
    // Primeiro o dispositivo: o `DELETE /me/devices` precisa do bearer.
    await ref.read(pushControllerProvider.notifier).onLogout();
    try {
      await ref.read(authRepositoryProvider).logout();
    } catch (_) {}
    try {
      await GoogleAuth.signOut();
    } catch (_) {}
    await _clear();
    await _wipeLocal(id);
  }

  /// Não deixa o histórico (nem notas já salvas na nuvem) para quem usar o
  /// aparelho depois. Nota ainda não enviada fica, para não se perder.
  Future<void> _wipeLocal(int? id) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('search.history');
    await prefs.remove('compare.history');
    if (prefs.getBool('notes.$id.pending') == false) {
      await prefs.remove('notes.$id');
      await prefs.remove('notes.$id.pending');
    }
    ref.invalidate(searchHistoryProvider);
    ref.invalidate(compareHistoryProvider);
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
