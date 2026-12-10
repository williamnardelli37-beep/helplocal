import 'device_repository.dart';

/// Servidor simulado em memória — só em `flutter test`. Guarda a ordem
/// das chamadas para os testes verificarem o que foi pedido.
class MockDeviceRepository implements DeviceRepository {
  /// token → plataforma.
  final Map<String, String> devices = {};
  final List<String> calls = [];

  @override
  Future<void> register({
    required String token,
    required String platform,
    String? appVersion,
  }) async {
    calls.add('register:$token:$platform');
    devices[token] = platform;
  }

  @override
  Future<void> unregister(String token) async {
    calls.add('unregister:$token');
    devices.remove(token);
  }
}
