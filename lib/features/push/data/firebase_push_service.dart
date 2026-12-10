import 'dart:async';
import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'push_service.dart';
import 'rich_notification.dart';

/// FCM + notificações locais. Só é usado depois de o `PushBootstrap`
/// inicializar o Firebase com sucesso.
class FirebasePushService implements PushService {
  FirebasePushService._();

  static final instance = FirebasePushService._();

  /// Canais Android — os ids são contrato com o backend (`data.channel`).
  static const defaultChannelId = 'helplocal_default';
  static const silentChannelId = 'helplocal_silent';
  static const _defaultChannel = AndroidNotificationChannel(
    defaultChannelId,
    'Notificações',
    description: 'Ofertas, recompensas e novidades do HelpLocal.',
    importance: Importance.high,
  );
  static const _silentChannel = AndroidNotificationChannel(
    silentChannelId,
    'Notificações silenciosas',
    description: 'As mesmas notificações, sem som.',
    importance: Importance.defaultImportance,
    playSound: false,
    enableVibration: false,
  );

  /// O Android não distingue "nunca perguntado" de "recusado".
  static const _askedKey = 'push.permissionAsked';

  final _local = FlutterLocalNotificationsPlugin();
  /// Toques em notificações do SO (FCM) e nas locais, num só stream.
  final _opened = StreamController<PushMessage>.broadcast();
  bool _launchConsumed = false;

  FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  bool get _isIos => defaultTargetPlatform == TargetPlatform.iOS;

  /// Arranque completo (isolate principal): notificações locais + FCM.
  Future<void> init() async {
    await initLocal();
    FirebaseMessaging.onMessageOpenedApp
        .map(_fromRemote)
        .listen(_opened.add, onError: (_) {});
    // iOS mostra a notificação em primeiro plano pelo próprio SO.
    await _fcm.setForegroundNotificationPresentationOptions(
        alert: true, badge: true, sound: true);
  }

  bool _localReady = false;

  /// Só o plugin local e os canais — é o que o isolate de segundo plano
  /// precisa para desenhar a notificação.
  Future<void> initLocal() async {
    if (_localReady) return;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notification'),
        // Nunca pedir permissão no arranque (só no toggle).
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) {
        final message = _decode(r.payload);
        if (message != null) _opened.add(message);
      },
    );
    final android = _local.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(_defaultChannel);
    await android?.createNotificationChannel(_silentChannel);
    // Só agora: se o `initialize` falhar, a próxima chamada tenta outra vez.
    _localReady = true;
  }

  static PushMessage fromRemote(RemoteMessage m) => _fromRemote(m);

  static PushMessage _fromRemote(RemoteMessage m) => PushMessage(
        title: m.notification?.title ?? m.data['title'] as String?,
        body: m.notification?.body ?? m.data['body'] as String?,
        data: {for (final e in m.data.entries) e.key: '${e.value}'},
      );

  static PushMessage? _decode(String? payload) {
    if (payload == null || payload.isEmpty) return null;
    try {
      return PushMessage.fromJson(jsonDecode(payload) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PushPermission> permissionStatus() async {
    try {
      if (_isIos) {
        // Sem APNs (simulador, ou app sem a capability) não há push.
        if (await _fcm.getAPNSToken() == null) {
          return PushPermission.unsupported;
        }
        final settings = await _fcm.getNotificationSettings();
        return switch (settings.authorizationStatus) {
          AuthorizationStatus.authorized ||
          AuthorizationStatus.provisional =>
            PushPermission.granted,
          AuthorizationStatus.denied ||
          AuthorizationStatus.deniedPermanently =>
            PushPermission.permanentlyDenied,
          AuthorizationStatus.notDetermined => PushPermission.notDetermined,
        };
      }
      final status = await Permission.notification.status;
      if (status.isGranted) return PushPermission.granted;
      if (status.isPermanentlyDenied) return PushPermission.permanentlyDenied;
      final asked =
          (await SharedPreferences.getInstance()).getBool(_askedKey) ?? false;
      return asked ? PushPermission.denied : PushPermission.notDetermined;
    } catch (_) {
      return PushPermission.unsupported;
    }
  }

  @override
  Future<PushPermission> requestPermission() async {
    try {
      // Em Android 13+ mostra o pedido de POST_NOTIFICATIONS.
      await _fcm.requestPermission(alert: true, badge: true, sound: true);
      await (await SharedPreferences.getInstance()).setBool(_askedKey, true);
    } catch (_) {}
    return permissionStatus();
  }

  @override
  Future<bool> openSettings() => openAppSettings();

  @override
  Future<String?> getToken() async {
    try {
      return await _fcm.getToken();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> deleteToken() => _fcm.deleteToken();

  @override
  Stream<String> get onTokenRefresh => _fcm.onTokenRefresh;

  @override
  Stream<PushMessage> get onMessage =>
      FirebaseMessaging.onMessage.map(_fromRemote);

  @override
  Stream<PushMessage> get onMessageOpenedApp => _opened.stream;

  @override
  Future<PushMessage?> getInitialMessage() async {
    try {
      final remote = await _fcm.getInitialMessage();
      if (remote != null) return _fromRemote(remote);
      // Ao contrário do FCM, o plugin local devolve "aberta por
      // notificação" em todas as chamadas do processo: consumir uma vez.
      if (_launchConsumed) return null;
      _launchConsumed = true;
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp ?? false) {
        return _decode(launch!.notificationResponse?.payload);
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<void> showLocal(PushMessage message) async {
    if (_isIos) return; // o SO já a mostrou
    final channel = message.silent ? _silentChannel : _defaultChannel;
    final id = message.notificationId ??
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 31);
    Future<void> show(AndroidNotificationDetails android) => _local.show(
          id: id,
          title: message.title,
          body: message.body,
          notificationDetails: NotificationDetails(android: android),
          payload: jsonEncode(message.toJson()),
        );
    try {
      await show(await const RichNotification()
          .androidDetails(message, channel: channel));
    } catch (_) {
      // O sistema recusou a notificação com as imagens (bitmap grande de
      // mais, por exemplo): sai a simples — nunca nenhuma.
      await show(RichNotification.simpleDetails(message, channel: channel));
    }
  }
}
