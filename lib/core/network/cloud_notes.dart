import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../features/auth/data/google_auth.dart';

/// Notas no Firestore, direto do app (API REST). As regras em
/// `firestore.rules` deixam cada usuário ler e gravar só as próprias.
abstract final class CloudNotes {
  static const _project = String.fromEnvironment('FIREBASE_PROJECT_ID');

  static final _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 8),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static bool get available =>
      GoogleAuth.ready && FirebaseAuth.instance.currentUser != null;

  /// Na abertura, espera o Firebase restaurar a sessão.
  static Future<bool> signedIn() async =>
      GoogleAuth.ready &&
      await FirebaseAuth.instance.authStateChanges().first != null;

  static String get _url =>
      'https://firestore.googleapis.com/v1/projects/$_project/databases/'
      '(default)/documents/users/${FirebaseAuth.instance.currentUser!.uid}'
      '/data/notes';

  static Future<Options> _auth() async {
    final token = await FirebaseAuth.instance.currentUser!.getIdToken();
    final appCheck = GoogleAuth.appCheckKey.isEmpty
        ? null
        : await FirebaseAppCheck.instance.getToken();
    return Options(headers: {
      'Authorization': 'Bearer $token',
      'X-Firebase-AppCheck': ?appCheck,
    });
  }

  /// JSON das notas salvas, ou null se a conta ainda não tem nenhuma.
  static Future<String?> read() async {
    try {
      final response =
          await _dio.get<Map<String, dynamic>>(_url, options: await _auth());
      return response.data?['fields']?['json']?['stringValue'] as String?;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  static Future<void> delete() async {
    await _dio.delete<void>(_url, options: await _auth());
  }

  static Future<void> write(String json) async {
    await _dio.patch<void>(_url,
        data: {
          'fields': {
            'json': {'stringValue': json}
          }
        },
        options: await _auth());
  }
}
