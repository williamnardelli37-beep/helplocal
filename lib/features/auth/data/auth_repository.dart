import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../domain/auth_session.dart';
import '../domain/auth_tokens.dart';
import '../domain/user.dart';
import 'api_auth_repository.dart';

export '../domain/auth_session.dart';
export '../domain/auth_tokens.dart';
export '../domain/user.dart';

/// Dados do cadastro **já canónicos** (`docs/auth-contract.md`): cpf e
/// phone só dígitos, birthDate `yyyy-MM-dd`, state UF. A normalização
/// acontece no ecrã com os helpers de `core/utils/format.dart`.
class RegisterData {
  const RegisterData({
    required this.name,
    required this.email,
    required this.phone,
    required this.cpf,
    required this.birthDate,
    required this.state,
    required this.city,
    required this.gender,
    required this.password,
  });

  final String name;
  final String email;
  final String phone;
  final String cpf;
  final String birthDate;
  final String state;
  final String city;
  final Gender? gender;
  final String password;

  Map<String, dynamic> toJson({String? deviceName}) => {
        'name': name,
        'email': email,
        'phone': phone,
        'cpf': cpf,
        'birth_date': birthDate,
        'state': state,
        'city': city,
        'gender': gender?.apiValue,
        'password': password,
        'password_confirmation': password,
        'device_name': ?deviceName,
      };
}

/// Dados editáveis do perfil (`PATCH /auth/me`), já canónicos. `email`,
/// `cpf`, `role` e `status` não são editáveis (contrato Fase 1).
class ProfileUpdate {
  const ProfileUpdate({
    required this.name,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.street,
    required this.number,
    required this.district,
    required this.city,
    required this.state,
    required this.cep,
    required this.lat,
    required this.lng,
  });

  final String name;
  final String phone;
  final String birthDate;
  final Gender? gender;
  final String? street;
  final String? number;
  final String? district;
  final String city;
  final String state;
  final String? cep;
  final double? lat;
  final double? lng;

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'birth_date': birthDate,
        'gender': gender?.apiValue,
        'address': {
          'street': street,
          'number': number,
          'district': district,
          'city': city,
          'state': state,
          'cep': cep,
          'lat': lat,
          'lng': lng,
        },
      };
}

/// Resposta de `forgot`: o desafio a que o OTP responde.
class PasswordChallenge {
  const PasswordChallenge({required this.challengeId, required this.channel});

  final String challengeId;
  final String channel;
}

/// Contrato do repositório de autenticação (`docs/auth-contract.md`).
abstract class AuthRepository {
  Future<AuthSession> login(
      {required String identifier, required String password});
  Future<AuthSession> register(RegisterData data);
  Future<AuthTokens> refresh(String refreshToken);

  /// Best-effort: ignora falhas de rede.
  Future<void> logout();
  Future<User> me();
  Future<void> resendVerificationEmail();
  Future<PasswordChallenge> forgotPassword({required String identifier});

  /// Devolve o `reset_token`.
  Future<String> verifyOtp({required String challengeId, required String code});
  Future<void> resetPassword(
      {required String resetToken, required String password});

  /// `PATCH /auth/me` — devolve o utilizador actualizado. `422` por campo
  /// sobe como [ApiException].
  Future<User> updateProfile(ProfileUpdate data);

  /// `PUT /auth/password` — mantém a sessão actual; revoga as outras.
  /// Senha actual errada → [WrongPasswordException].
  Future<void> changePassword(
      {required String currentPassword, required String password});
}

/// A senha actual não confere (`PUT /auth/password`).
class WrongPasswordException implements Exception {}

/// Identificador/senha não correspondem a nenhum utilizador.
class InvalidCredentialsException implements Exception {}

/// Os testes injectam `MockAuthRepository` por override.
final authRepositoryProvider = Provider<AuthRepository>((ref) =>
    ApiAuthRepository(ref.watch(dioProvider),
        deviceName: ref.watch(deviceNameProvider)));
