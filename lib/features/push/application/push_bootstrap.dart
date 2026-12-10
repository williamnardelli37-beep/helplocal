import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import '../data/firebase_push_service.dart';

/// Mensagem com a app em segundo plano ou fechada. No Android o push v1.6
/// é **só `data`**: é a app que desenha a notificação (imagem, logótipo do
/// mercado, ícone do tipo). Corre num isolate à parte — sem Riverpod.
@pragma('vm:entry-point')
Future<void> firebaseBackgroundHandler(RemoteMessage message) async {
  // Com bloco `notification` (iOS, servidor v1.5) o SO já a mostrou.
  if (message.notification != null) return;
  try {
    WidgetsFlutterBinding.ensureInitialized();
    await Firebase.initializeApp();
    final service = FirebasePushService.instance;
    await service.initLocal();
    await service.showLocal(FirebasePushService.fromRemote(message));
  } catch (e) {
    debugPrint('Push em segundo plano falhou: $e');
  }
}

/// Arranque do Firebase. **Nunca rebenta**: sem `google-services.json` /
/// `GoogleService-Info.plist` (ou numa plataforma sem suporte) o push fica
/// indisponível e a app arranca na mesma.
abstract final class PushBootstrap {
  static bool _available = false;

  /// `false` ⇒ o ecrã mostra "Indisponível neste dispositivo".
  static bool get available => _available;

  @visibleForTesting
  static void reset() => _available = false;

  static Future<void> init({Future<void> Function()? initialize}) async {
    try {
      await (initialize ?? _initFirebase)()
          .timeout(const Duration(seconds: 10));
      _available = true;
    } catch (e) {
      _available = false;
      debugPrint('Push indisponível: $e');
    }
  }

  static Future<void> _initFirebase() async {
    await Firebase.initializeApp();
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
    await FirebasePushService.instance.init();
  }
}
