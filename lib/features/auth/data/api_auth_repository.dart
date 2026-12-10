import 'package:dio/dio.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import 'auth_repository.dart';

/// Implementação Dio do contrato (`docs/auth-contract.md`).
class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio, {this.deviceName});

  final Dio _dio;
  final String? deviceName;

  /// Rotas de auth: um 401 é resposta legítima, não sessão expirada.
  static final _authRoute =
      Options(extra: const {AuthInterceptor.skipAuthRefresh: true});

  Map<String, dynamic> _data(Response<Map<String, dynamic>> r) =>
      r.data!['data'] as Map<String, dynamic>;

  @override
  Future<AuthSession> login(
      {required String identifier, required String password}) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'login': identifier,
          'password': password,
          if (deviceName != null) 'device_name': deviceName,
        },
        options: _authRoute,
      );
      return AuthSession.fromJson(_data(r));
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw InvalidCredentialsException();
      throw mapDioException(e);
    }
  }

  @override
  Future<AuthSession> register(RegisterData data) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/register',
        data: data.toJson(deviceName: deviceName),
        options: _authRoute,
      );
      return AuthSession.fromJson(_data(r));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<AuthTokens> refresh(String refreshToken) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: {'refresh_token': refreshToken},
        options: _authRoute,
      );
      return AuthTokens.fromJson(_data(r));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post<void>('/auth/logout', options: _authRoute);
    } on DioException {
      // Best-effort: o storage local é limpo de qualquer forma.
    }
  }

  @override
  Future<User> me() async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/auth/me');
      return User.fromJson(_data(r));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> resendVerificationEmail() async {
    try {
      await _dio.post<void>('/auth/email/resend');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<PasswordChallenge> forgotPassword(
      {required String identifier}) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/password/forgot',
        data: {'identifier': identifier},
        options: _authRoute,
      );
      final d = _data(r);
      return PasswordChallenge(
        challengeId: d['challenge_id'] as String,
        channel: d['channel'] as String? ?? 'email',
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<String> verifyOtp(
      {required String challengeId, required String code}) async {
    try {
      final r = await _dio.post<Map<String, dynamic>>(
        '/auth/password/verify-otp',
        data: {'challenge_id': challengeId, 'code': code},
        options: _authRoute,
      );
      return _data(r)['reset_token'] as String;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> resetPassword(
      {required String resetToken, required String password}) async {
    try {
      await _dio.post<void>(
        '/auth/password/reset',
        data: {
          'reset_token': resetToken,
          'password': password,
          'password_confirmation': password,
        },
        options: _authRoute,
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<User> updateProfile(ProfileUpdate data) async {
    try {
      final r = await _dio.patch<Map<String, dynamic>>(
        '/auth/me',
        data: data.toJson(),
      );
      return User.fromJson(_data(r));
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> changePassword(
      {required String currentPassword, required String password}) async {
    try {
      await _dio.put<void>('/auth/password', data: {
        'current_password': currentPassword,
        'password': password,
        'password_confirmation': password,
      });
    } on DioException catch (e) {
      // 422 no campo current_password = senha actual errada.
      if (e.response?.statusCode == 422) {
        final err = ApiException.fromResponse(422, e.response?.data);
        if (err.fieldErrors.containsKey('current_password')) {
          throw WrongPasswordException();
        }
      }
      throw mapDioException(e);
    }
  }
}
