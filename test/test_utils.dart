import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/app.dart';
import 'package:helplocal_app/core/config/app_config.dart';
import 'package:helplocal_app/core/mock/mock_db.dart';
import 'package:helplocal_app/core/network/token_storage.dart';
import 'package:helplocal_app/features/auth/data/auth_repository.dart';
import 'package:helplocal_app/features/auth/data/mock_auth_repository.dart';
import 'package:helplocal_app/features/cart/data/cart_repository.dart';
import 'package:helplocal_app/features/cart/data/mock_cart_repository.dart';
import 'package:helplocal_app/features/catalog/data/catalog_repository.dart';
import 'package:helplocal_app/features/catalog/data/mock_catalog_repository.dart';
import 'package:helplocal_app/features/compare/data/compare_repository.dart';
import 'package:helplocal_app/features/compare/data/mock_compare_repository.dart';
import 'package:helplocal_app/features/content/data/content_repository.dart';
import 'package:helplocal_app/features/content/data/mock_content_repository.dart';
import 'package:helplocal_app/features/fuel/data/fuel_repository.dart';
import 'package:helplocal_app/features/fuel/data/mock_fuel_repository.dart';
import 'package:helplocal_app/features/markets/data/markets_repository.dart';
import 'package:helplocal_app/features/markets/data/mock_markets_repository.dart';
import 'package:helplocal_app/features/push/data/device_repository.dart';
import 'package:helplocal_app/features/push/data/fake_push_service.dart';
import 'package:helplocal_app/features/push/data/mock_device_repository.dart';
import 'package:helplocal_app/features/push/data/push_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Base fictícia lida do ficheiro (síncrono) — os widget tests correm sob
/// relógio falso, por isso nada de `rootBundle`.
final MockDb testDb =
    MockDb.parse(File('test/fixtures/db.json').readAsStringSync());

/// Utilizador de teste (Alisson, `u001` do db.json) no formato do contrato.
final User testUser = MockAuthRepository.toUser(testDb.users.first);

/// Tokens de teste válidos por muito tempo.
final AuthTokens testTokens = AuthTokens(
  accessToken: 'mock-access-${testUser.id}',
  accessExpiresAt: DateTime(2099),
  refreshToken: 'mock-refresh-${testUser.id}-0',
  refreshExpiresAt: DateTime(2099),
);

/// `prefs` que representam uma sessão persistida (utilizador em cache).
/// Os tokens vão para o mock do `flutter_secure_storage` em [pumpTestApp].
final Map<String, Object> testSessionPrefs = {
  SecureTokenStorage.userKey: jsonEncode(testUser.toJson()),
};

/// Semeia o armazenamento seguro com os tokens de teste (ou vazio).
void seedTestTokens({bool loggedIn = true}) {
  FlutterSecureStorage.setMockInitialValues(loggedIn
      ? {SecureTokenStorage.tokensKey: jsonEncode(testTokens.toJson())}
      : {});
}

/// Repositórios a substituir num teste específico (os restantes ficam
/// com os `Mock*` por omissão).
class TestRepositories {
  const TestRepositories({
    this.auth,
    this.catalog,
    this.markets,
    this.compare,
    this.cart,
    this.fuel,
    this.content,
    this.devices,
    this.push,
  });

  final AuthRepository Function(Ref)? auth;
  final CatalogRepository Function(Ref)? catalog;
  final MarketsRepository Function(Ref)? markets;
  final CompareRepository Function(Ref)? compare;
  final CartRepository Function(Ref)? cart;
  final FuelRepository Function(Ref)? fuel;
  final ContentRepository Function(Ref)? content;
  final DeviceRepository Function(Ref)? devices;

  /// SO/Firebase simulado; por omissão a permissão nunca foi pedida.
  final PushService Function(Ref)? push;
}

/// Overrides que substituem **todos** os repositórios pelos mocks sobre o
/// `db.json` — os widget tests nunca tocam na rede.
List<Override> testOverrides({
  TestRepositories repos = const TestRepositories(),
}) =>
    [
      appConfigProvider.overrideWithValue(
          const AppConfig(apiBaseUrl: 'http://test.local/api/v2')),
      mockDbProvider.overrideWithValue(testDb),
      authRepositoryProvider
          .overrideWith(repos.auth ?? (ref) => MockAuthRepository(ref)),
      catalogRepositoryProvider
          .overrideWith(repos.catalog ?? (ref) => MockCatalogRepository(ref)),
      marketsRepositoryProvider
          .overrideWith(repos.markets ?? (ref) => MockMarketsRepository(ref)),
      compareRepositoryProvider
          .overrideWith(repos.compare ?? (ref) => MockCompareRepository(ref)),
      cartRepositoryProvider
          .overrideWith(repos.cart ?? (ref) => MockCartRepository(ref)),
      fuelRepositoryProvider
          .overrideWith(repos.fuel ?? (ref) => MockFuelRepository(ref)),
      contentRepositoryProvider
          .overrideWith(repos.content ?? (ref) => MockContentRepository(ref)),
      deviceRepositoryProvider
          .overrideWith(repos.devices ?? (ref) => MockDeviceRepository()),
      pushServiceProvider
          .overrideWith(repos.push ?? (ref) => FakePushService()),
    ];

/// App pronta para testes: locale pt fixo, prefs mock e repositórios mock.
///
/// Passar `prefs: null` mantém o armazenamento anterior — útil para
/// simular um reinício do app dentro do mesmo teste. Com `prefs` que
/// contenham `session.user`, os tokens são semeados também.
Future<void> pumpTestApp(
  WidgetTester tester, {
  Map<String, Object>? prefs = const {},
  List<Override> overrides = const [],
  TestRepositories repos = const TestRepositories(),
}) async {
  tester.binding.platformDispatcher.localesTestValue = [const Locale('pt')];
  addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
  usePhoneByDefault(tester);
  if (prefs != null) {
    SharedPreferences.setMockInitialValues(prefs);
    seedTestTokens(loggedIn: prefs.containsKey(SecureTokenStorage.userKey));
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [...testOverrides(repos: repos), ...overrides],
      child: const HelpLocalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

/// O ecrã por omissão do `flutter test` (800×600) é `medium` e mostra a
/// rail em vez da barra em baixo. Os testes de fluxo simulam um telefone
/// (390×844); os testes de layout escolhem o aparelho antes
/// (`TestDevice.apply`) e não são alterados.
void usePhoneByDefault(WidgetTester tester) {
  final logical = tester.view.physicalSize / tester.view.devicePixelRatio;
  if (logical != const Size(800, 600)) return;
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// A pesquisa tem debounce de 300 ms: espera por ele e assenta.
Future<void> debounce(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pumpAndSettle();
}
