import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/mock/demo_overrides.dart';
import 'core/theme/app_fonts.dart';
import 'features/auth/data/google_auth.dart';
import 'features/push/application/push_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorWidget.builder = (details) => Material(
        color: const Color(0xFFFFF3F3),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: SelectableText(
              'Erro ao desenhar esta tela do HelpLocal:\n${details.exception}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF9B1C1C), fontSize: 14),
            ),
          ),
        ),
      );
  AppFonts.configure();

  await GoogleAuth.init();

  // Firebase Messaging Web exige opções Firebase e configuração de service
  // worker. Este projeto não inclui firebase_options.dart; tentar inicializá-lo
  // no navegador só gera erros desnecessários. Push continua ativo no mobile.
  if (!kIsWeb) {
    // Falha no push não pode impedir o app de abrir.
    try {
      await PushBootstrap.init();
    } catch (error) {
      debugPrint('Push indisponível: $error');
    }
  }

  try {
    // Sem API_BASE_URL, iniciar em modo demonstração com a base local.
    final apiBaseUrl = AppConfig.fromEnvironment.apiBaseUrl;
    final overrides = apiBaseUrl.isEmpty
        ? demoOverrides(await loadDemoMockDb())
        : const <Override>[];
    runApp(ProviderScope(overrides: overrides, child: const HelpLocalApp()));
  } catch (error, stack) {
    debugPrint('Falha ao iniciar HelpLocal: $error\n$stack');
    runApp(_StartupFailureApp(error: error));
  }
}

/// Em vez de deixar uma página branca quando um asset/configuração falha
/// antes do MaterialApp, mostrar uma mensagem que permita diagnosticar.
class _StartupFailureApp extends StatelessWidget {
  const _StartupFailureApp({required this.error});
  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFFF7F9FC),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.error_outline, size: 42, color: Colors.red),
                    const SizedBox(height: 16),
                    const Text('Não foi possível iniciar o HelpLocal',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    const Text('Ocorreu um erro durante a preparação do aplicativo:'),
                    const SizedBox(height: 10),
                    SelectableText(error.toString()),
                    const SizedBox(height: 18),
                    const Text('Confira o Terminal para ver os detalhes técnicos.'),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
