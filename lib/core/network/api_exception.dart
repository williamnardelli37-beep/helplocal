import 'package:dio/dio.dart';

/// Erro devolvido pela API no envelope `{message, code?, errors?}`.
class ApiException implements Exception {
  const ApiException({
    required this.statusCode,
    required this.message,
    this.code,
    this.fieldErrors = const {},
  });

  /// Constrói a partir do corpo da resposta (tolerante a corpos vazios ou
  /// não-JSON — ex.: 502 do proxy).
  factory ApiException.fromResponse(int statusCode, Object? body) {
    if (body is Map<String, dynamic>) {
      final errors = body['errors'];
      return ApiException(
        statusCode: statusCode,
        message: body['message'] as String? ?? 'HTTP $statusCode',
        code: body['code'] as String?,
        fieldErrors: errors is Map<String, dynamic>
            ? {
                for (final e in errors.entries)
                  e.key: [
                    if (e.value is List)
                      for (final m in e.value as List) m.toString()
                    else
                      e.value.toString(),
                  ],
              }
            : const {},
      );
    }
    return ApiException(statusCode: statusCode, message: 'HTTP $statusCode');
  }

  final int statusCode;

  /// Mensagem para o utilizador (pt_BR, vem do backend).
  final String message;

  /// Código máquina: `invalid_credentials`, `email_unverified`, …
  final String? code;

  /// Erros de validação (422) por campo.
  final Map<String, List<String>> fieldErrors;

  bool get isValidation => statusCode == 422;
  bool get isUnauthorized => statusCode == 401;

  /// Primeira mensagem de erro do campo, se existir.
  String? fieldError(String field) {
    final list = fieldErrors[field];
    return list == null || list.isEmpty ? null : list.first;
  }

  @override
  String toString() => 'ApiException($statusCode, $code, $message)';
}

/// Sem ligação, timeout ou resposta inválida — nada a mostrar além de
/// "tente novamente".
class NetworkException implements Exception {
  const NetworkException([this.cause]);

  final Object? cause;

  @override
  String toString() => 'NetworkException($cause)';
}

/// Converte um [DioException] na excepção de domínio correspondente.
Exception mapDioException(DioException e) {
  final response = e.response;
  if (response != null && response.statusCode != null) {
    return ApiException.fromResponse(response.statusCode!, response.data);
  }
  return NetworkException(e);
}
