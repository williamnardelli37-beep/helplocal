import 'dart:async';

import 'push_service.dart';

/// Duplo para `flutter test`: permissão e mensagens controláveis, sem
/// plugins. Os streams são síncronos (os widget tests correm sob relógio
/// falso).
class FakePushService implements PushService {
  FakePushService({
    this.permission = PushPermission.notDetermined,
    this.afterRequest = PushPermission.granted,
    this.token = 'fake-fcm-token-0000000000000001',
    this.initialMessage,
    this.consumeInitial = true,
  });

  PushPermission permission;

  /// O que o utilizador "responde" ao pedido do SO.
  PushPermission afterRequest;
  String? token;
  PushMessage? initialMessage;

  /// `false` imita o plugin de notificações locais, que devolve a mesma
  /// mensagem inicial em todas as chamadas do processo.
  bool consumeInitial;

  int requestCount = 0;
  int deleteTokenCount = 0;
  int openSettingsCount = 0;
  final List<PushMessage> shown = [];

  final _refresh = StreamController<String>.broadcast(sync: true);
  final _messages = StreamController<PushMessage>.broadcast(sync: true);
  final _opened = StreamController<PushMessage>.broadcast(sync: true);

  void emitTokenRefresh(String value) {
    token = value;
    _refresh.add(value);
  }

  void emitMessage(PushMessage message) => _messages.add(message);
  void emitOpened(PushMessage message) => _opened.add(message);

  @override
  Future<PushPermission> permissionStatus() async => permission;

  @override
  Future<PushPermission> requestPermission() async {
    requestCount++;
    return permission = afterRequest;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCount++;
    return true;
  }

  @override
  Future<String?> getToken() async => token;

  @override
  Future<void> deleteToken() async => deleteTokenCount++;

  @override
  Stream<String> get onTokenRefresh => _refresh.stream;
  @override
  Stream<PushMessage> get onMessage => _messages.stream;
  @override
  Stream<PushMessage> get onMessageOpenedApp => _opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async {
    final m = initialMessage;
    if (consumeInitial) initialMessage = null;
    return m;
  }

  @override
  Future<void> showLocal(PushMessage message) async => shown.add(message);
}
