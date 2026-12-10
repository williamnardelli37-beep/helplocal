import 'auth_tokens.dart';
import 'user.dart';

/// Sessão autenticada: tokens + utilizador (cache do último `/auth/me`).
class AuthSession {
  const AuthSession({required this.tokens, required this.user});

  /// Constrói a partir do payload de tokens (`data` de register/login).
  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
        tokens: AuthTokens.fromJson(json),
        user: User.fromJson(json['user'] as Map<String, dynamic>),
      );

  final AuthTokens tokens;
  final User user;

  String get firstName => user.firstName;

  AuthSession copyWith({AuthTokens? tokens, User? user}) =>
      AuthSession(tokens: tokens ?? this.tokens, user: user ?? this.user);
}
