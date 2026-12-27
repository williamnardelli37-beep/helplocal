import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/layout/text_scale.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/liquid_glass.dart';
import 'features/profile/application/locale_controller.dart';
import 'l10n/generated/app_localizations.dart';

class HelpLocalApp extends ConsumerWidget {
  const HelpLocalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = ref.watch(localeProvider).value;
    const delegates = [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ];
    const locales = [Locale('pt'), Locale('en')];

    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      locale: locale,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) =>
          LiquidBackground(child: clampTextScale(context, child)),
      routerConfig: router,
      localizationsDelegates: delegates,
      supportedLocales: locales,
    );
  }
}
