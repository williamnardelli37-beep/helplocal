import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/mock/demo_overrides.dart';
import 'core/theme/app_fonts.dart';
import 'features/push/application/push_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppFonts.configure();
  // Nunca rebenta: sem config Firebase o push fica indisponível.
  await PushBootstrap.init();

  // E4 (modo demo): sem `API_BASE_URL` a app não fala com nenhuma API —
  // corre 100% local com os `Mock*Repository` sobre uma base fictícia
  // empacotada em `assets/mock/db.json`. Ver README § Modo demo.
  final apiBaseUrl = AppConfig.fromEnvironment.apiBaseUrl;
  final overrides = apiBaseUrl.isEmpty
      ? demoOverrides(await loadDemoMockDb())
      : const <Override>[];

  runApp(ProviderScope(overrides: overrides, child: const HelpLocalApp()));
}
