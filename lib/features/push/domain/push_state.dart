/// Permissão de notificações do sistema operativo.
enum PushPermission {
  /// Ainda não se perguntou ao utilizador.
  notDetermined,
  granted,

  /// Recusada; não se volta a perguntar — só pelas definições.
  denied,
  permanentlyDenied,

  /// Sem Firebase/APNs neste dispositivo: o push não existe aqui.
  unsupported,
}

/// Estado do push **neste dispositivo** (as categorias vivem no servidor).
class PushState {
  const PushState({
    this.permission = PushPermission.notDetermined,
    this.enabled = false,
    this.registeredToken,
  });

  final PushPermission permission;

  /// Escolha do utilizador no toggle "Notificações neste dispositivo".
  final bool enabled;

  /// Token FCM já entregue ao backend (`POST /me/devices`).
  final String? registeredToken;

  bool get isActive => enabled && permission == PushPermission.granted;

  /// A recusa só se desfaz nas definições do telemóvel.
  bool get needsSettings =>
      permission == PushPermission.denied ||
      permission == PushPermission.permanentlyDenied;

  PushState copyWith({
    PushPermission? permission,
    bool? enabled,
    String? Function()? registeredToken,
  }) =>
      PushState(
        permission: permission ?? this.permission,
        enabled: enabled ?? this.enabled,
        registeredToken:
            registeredToken != null ? registeredToken() : this.registeredToken,
      );
}

/// Mensagem FCM já normalizada. O contrato (v1.5) traz
/// `data {notification_id, type, channel: default|silent}`.
class PushMessage {
  const PushMessage({this.title, this.body, this.data = const {}});

  final String? title;
  final String? body;
  final Map<String, String> data;

  int? get notificationId => int.tryParse(data['notification_id'] ?? '');
  bool get silent => data['channel'] == 'silent';

  Map<String, dynamic> toJson() => {'title': title, 'body': body, 'data': data};

  factory PushMessage.fromJson(Map<String, dynamic> json) => PushMessage(
        title: json['title'] as String?,
        body: json['body'] as String?,
        data: {
          for (final e in (json['data'] as Map? ?? const {}).entries)
            '${e.key}': '${e.value}',
        },
      );
}
