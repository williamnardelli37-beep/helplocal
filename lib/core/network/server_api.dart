import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/data/google_auth.dart';

/// Chamadas à função do Firebase que exigem login (IA no Gemini).
abstract final class ServerApi {
  static const url = String.fromEnvironment('HELPLOCAL_API_URL');

  static bool get available =>
      url.isNotEmpty &&
      GoogleAuth.ready &&
      FirebaseAuth.instance.currentUser != null;

  static final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 30),
  ));

  static Future<Map<String, dynamic>> send(String method, String path,
      [Object? data]) async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    final response = await _dio.request<Map<String, dynamic>>(
      '$url$path',
      data: data,
      options: Options(
          method: method, headers: {'Authorization': 'Bearer $token'}),
    );
    return response.data ?? const {};
  }
}
