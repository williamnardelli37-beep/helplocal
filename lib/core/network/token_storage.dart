import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/domain/auth_tokens.dart';
import '../../features/auth/domain/user.dart';

/// Persistência da sessão: tokens em armazenamento seguro, utilizador em
/// cache JSON (não sensível, serve para arrancar sem rede).
abstract class TokenStorage {
  Future<AuthTokens?> readTokens();
  Future<void> writeTokens(AuthTokens tokens);
  Future<User?> readUser();
  Future<void> writeUser(User user);
  Future<void> clear();
}

class SecureTokenStorage implements TokenStorage {
  SecureTokenStorage({FlutterSecureStorage? secure})
      : _secure = secure ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secure;

  static const tokensKey = 'auth.tokens';
  static const userKey = 'session.user';

  /// Chaves da sessão antiga (`{token, name, cpf}`) — limpas na migração.
  static const _legacyKeys = ['session.token', 'session.name', 'session.cpf'];

  @override
  Future<AuthTokens?> readTokens() async {
    final raw = await _secure.read(key: tokensKey);
    if (raw == null) return null;
    try {
      return AuthTokens.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await _secure.delete(key: tokensKey);
      return null;
    }
  }

  @override
  Future<void> writeTokens(AuthTokens tokens) =>
      _secure.write(key: tokensKey, value: jsonEncode(tokens.toJson()));

  @override
  Future<User?> readUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(userKey);
    if (raw == null) return null;
    try {
      return User.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      await prefs.remove(userKey);
      return null;
    }
  }

  @override
  Future<void> writeUser(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(userKey, jsonEncode(user.toJson()));
    for (final k in _legacyKeys) {
      await prefs.remove(k);
    }
  }

  @override
  Future<void> clear() async {
    await _secure.delete(key: tokensKey);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(userKey);
    for (final k in _legacyKeys) {
      await prefs.remove(k);
    }
  }
}

final tokenStorageProvider =
    Provider<TokenStorage>((ref) => SecureTokenStorage());
