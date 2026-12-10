import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

/// Tokens de dispositivo no servidor (`docs/consumer-contract.md` v1.5).
/// A API nunca devolve tokens: ambas as rotas respondem `204`.
abstract class DeviceRepository {
  /// `POST /me/devices` — upsert por token.
  Future<void> register({
    required String token,
    required String platform,
    String? appVersion,
  });

  /// `DELETE /me/devices` — idempotente.
  Future<void> unregister(String token);
}

class ApiDeviceRepository implements DeviceRepository {
  ApiDeviceRepository(this._dio);

  final Dio _dio;

  @override
  Future<void> register({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    try {
      await _dio.post<void>('/me/devices', data: {
        'token': token,
        'platform': platform,
        'app_version': ?appVersion,
      });
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> unregister(String token) async {
    try {
      await _dio.delete<void>('/me/devices', data: {'token': token});
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final deviceRepositoryProvider = Provider<DeviceRepository>(
    (ref) => ApiDeviceRepository(ref.watch(dioProvider)));
