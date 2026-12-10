import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/router/app_router.dart';
import 'package:helplocal_app/features/auth/presentation/otp_screen.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';

import 'devices.dart';
import 'test_utils.dart';

/// Nenhum ecrã pode transbordar em nenhum aparelho da matriz, com o texto
/// do sistema no máximo aceite pela app (1,3×, decisão A7).
///
/// Os erros de layout são recolhidos por ecrã e reportados juntos, para
/// o relatório dizer onde está cada um.
const _textScale = 1.3;

const _authed = [
  AppRoutes.home,
  AppRoutes.places,
  '/locais/mercado/1', // perfil no painel da lista em ecrãs largos
  AppRoutes.search,
  _searchResults,
  AppRoutes.cart,
  AppRoutes.compare,
  AppRoutes.fuel,
  '/mercado/1',
  AppRoutes.notifications,
  AppRoutes.notificationSettings,
  AppRoutes.profile,
  AppRoutes.myData,
  AppRoutes.changePassword,
  AppRoutes.pickLocation,
  AppRoutes.designSystem,
];

const _guest = [
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.forgotPassword,
  AppRoutes.otp,
  AppRoutes.resetPassword,
];

/// Pseudo-rota: a pesquisa com resultados.
const _searchResults = '/pesquisar?q=arroz';

/// Assenta mesmo com animações infinitas (ponto pulsante do mapa).
Future<void> _settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 3),
    );
  } on FlutterError {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

/// Primeira linha útil de um erro de layout + o widget de `lib/` que o
/// causou.
String _describe(FlutterErrorDetails d) {
  final text = d.toString();
  final first = d.exceptionAsString().split('\n').first;
  final source = RegExp(r'(lib/[\w/]+\.dart:\d+)').firstMatch(text)?.group(1);
  return source == null ? first : '$first [$source]';
}

/// Erros de layout desde o arranque da app, por ecrã.
class _LayoutErrors {
  final errors = <String>[];
  var current = 'arranque';
  FlutterExceptionHandler? _previous;

  void start() {
    _previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final message = details.exceptionAsString();
      if (message.contains('overflowed') ||
          message.contains('RenderBox was not laid out') ||
          message.contains('BoxConstraints forces an infinite')) {
        errors.add('$current: ${_describe(details)}');
      } else {
        _previous?.call(details);
      }
    };
  }

  void stop() => FlutterError.onError = _previous;
}

Future<void> _visit(
  WidgetTester tester,
  _LayoutErrors log,
  List<String> routes,
) async {
  final router = ProviderScope.containerOf(
    tester.element(find.byType(HelpLocalApp)),
  ).read(routerProvider);
  for (final route in routes) {
    log.current = route;
    if (route == _searchResults) {
      router.go(AppRoutes.search);
      await _settle(tester);
      await tester.enterText(find.byType(TextField).first, 'arroz');
      await debounce(tester);
    } else if (route == AppRoutes.otp) {
      router.go(
        route,
        extra: const OtpArgs(
          challengeId: 'c1',
          identifier: 'alisson@helplocal.com.br',
        ),
      );
    } else if (route == AppRoutes.resetPassword) {
      router.go(route, extra: 'reset-token');
    } else {
      router.go(route);
    }
    await _settle(tester);
  }
}

void main() {
  for (final device in TestDevices.all) {
    group('$device', () {
      setUp(() {
        TestWidgetsFlutterBinding.ensureInitialized()
                .platformDispatcher
                .textScaleFactorTestValue =
            _textScale;
      });
      tearDown(
        () => TestWidgetsFlutterBinding.instance.platformDispatcher
            .clearTextScaleFactorTestValue(),
      );

      testWidgets('com sessão: nenhum ecrã transborda', (tester) async {
        device.apply(tester);
        final log = _LayoutErrors()..start();
        try {
          await pumpTestApp(
            tester,
            prefs: {
              ...testSessionPrefs,
              // Carrinho com 3 produtos para o carrinho e a comparação.
              MockCartRepository.key: jsonEncode({'1': 2, '2': 1, '3': 1}),
            },
          );
          await _visit(tester, log, _authed);
        } finally {
          log.stop();
        }
        for (final e in log.errors) {
          debugPrint('LAYOUT|${device.name}|$e');
        }
        expect(log.errors, isEmpty, reason: log.errors.join('\n'));
      });

      testWidgets('sem sessão: nenhum ecrã transborda', (tester) async {
        device.apply(tester);
        final log = _LayoutErrors()..start();
        try {
          await pumpTestApp(tester);
          await _visit(tester, log, _guest);
        } finally {
          log.stop();
        }
        for (final e in log.errors) {
          debugPrint('LAYOUT|${device.name}|$e');
        }
        expect(log.errors, isEmpty, reason: log.errors.join('\n'));
      });
    });
  }
}
