import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/network/paged.dart';
import '../domain/content.dart';

export '../domain/content.dart';

/// Banners, notificações e preferências. A lista é a fonte de verdade; o
/// push (`lib/features/push/`) é só o aviso e refresca-a.
abstract class ContentRepository {
  Future<List<Banner>> banners();
  Future<Paged<AppNotification>> notifications({String? cursor});
  Future<void> dismiss(int id);
  Future<void> dismissAll();
  Future<NotificationPrefs> prefs();
  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs);
}

class ApiContentRepository implements ContentRepository {
  ApiContentRepository(this._dio);

  final Dio _dio;

  @override
  Future<List<Banner>> banners() async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/banners');
      return parseList(r.data!, Banner.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<Paged<AppNotification>> notifications({String? cursor}) async {
    try {
      final r = await _dio.get<Map<String, dynamic>>('/notifications',
          queryParameters: {'cursor': ?cursor});
      return parsePage(r.data!, AppNotification.fromJson);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> dismiss(int id) async {
    try {
      await _dio.delete<void>('/notifications/$id');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<void> dismissAll() async {
    try {
      await _dio.delete<void>('/notifications');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<NotificationPrefs> prefs() async {
    try {
      final r = await _dio
          .get<Map<String, dynamic>>('/me/notification-preferences');
      return NotificationPrefs.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  @override
  Future<NotificationPrefs> savePrefs(NotificationPrefs prefs) async {
    try {
      final r = await _dio.put<Map<String, dynamic>>(
          '/me/notification-preferences',
          data: prefs.toJson());
      return NotificationPrefs.fromJson(r.data!['data'] as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }
}

final contentRepositoryProvider = Provider<ContentRepository>(
    (ref) => ApiContentRepository(ref.watch(dioProvider)));
