import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Versão mostrada no perfil e enviada no registo do dispositivo (push).
const appVersion = '2.0.0';

/// Configuração de build lida de `--dart-define`.
///
/// `API_BASE_URL` é **obrigatório** (E4): sem ele a app mostra o ecrã de
/// configuração em falta. Os testes injectam repositórios mock por
/// `ProviderScope.overrides`. Ver README § "Backend".
class AppConfig {
  const AppConfig({required this.apiBaseUrl});

  /// Ex.: `http://localhost/api/v2` (simulador iOS) ou
  /// `http://10.0.2.2/api/v2` (emulador Android).
  final String apiBaseUrl;

  static const fromEnvironment = AppConfig(
    apiBaseUrl: String.fromEnvironment('API_BASE_URL'),
  );
}

final appConfigProvider = Provider<AppConfig>((ref) => AppConfig.fromEnvironment);
