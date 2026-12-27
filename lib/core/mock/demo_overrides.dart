import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/data/mock_auth_repository.dart';
import '../../features/cart/data/cart_repository.dart';
import '../../features/cart/data/mock_cart_repository.dart';
import '../../features/catalog/data/catalog_repository.dart';
import '../../features/catalog/data/mock_catalog_repository.dart';
import '../../features/compare/data/compare_repository.dart';
import '../../features/compare/data/mock_compare_repository.dart';
import '../../features/content/data/content_repository.dart';
import '../../features/content/data/mock_content_repository.dart';
import '../../features/fuel/data/fuel_repository.dart';
import '../../features/fuel/data/mock_fuel_repository.dart';
import '../../features/markets/data/markets_repository.dart';
import '../../features/markets/data/mock_markets_repository.dart';
import '../../features/push/data/device_repository.dart';
import '../../features/push/data/fake_push_service.dart';
import '../../features/push/data/mock_device_repository.dart';
import '../../features/push/data/push_service.dart';
import 'mock_db.dart';

/// Caminho do asset com a base fictícia usada pelo **modo demo** (sem
/// `API_BASE_URL`). É o mesmo conteúdo de `test/fixtures/db.json`,
/// empacotado em `assets/mock/db.json` (ver `pubspec.yaml`).
const demoMockDbAssetPath = 'assets/mock/db.json';

/// Carrega a base fictícia do bundle da app em runtime (fora dos testes,
/// que leem `test/fixtures/db.json` directamente do disco).
Future<MockDb> loadDemoMockDb() async =>
    MockDb.parse(await rootBundle.loadString(demoMockDbAssetPath));

/// Overrides do **modo demo**: sem backend configurado, a app corre
/// inteiramente local, com os mesmos `Mock*Repository` usados em
/// `flutter test`, sobre a base fictícia de [loadDemoMockDb].
///
/// Login de teste: `alisson@helplocal.com.br` (ou telefone
/// `54999110001`), senha `123456`, OTP `123456`. Ver README § Modo demo.
List<Override> demoOverrides(MockDb db) => [
      mockDbProvider.overrideWithValue(db),
      authRepositoryProvider.overrideWith((ref) => MockAuthRepository(ref)),
      catalogRepositoryProvider
          .overrideWith((ref) => MockCatalogRepository(ref)),
      marketsRepositoryProvider
          .overrideWith((ref) => MockMarketsRepository(ref)),
      compareRepositoryProvider
          .overrideWith((ref) => MockCompareRepository(ref)),
      cartRepositoryProvider.overrideWith((ref) => MockCartRepository(ref)),
      fuelRepositoryProvider.overrideWith((ref) {
        // Com FUEL_API_URL, os combustíveis vêm do banco local (server/).
        const url = String.fromEnvironment('FUEL_API_URL');
        return url.isEmpty
            ? MockFuelRepository(ref)
            : ApiFuelRepository(Dio(BaseOptions(baseUrl: url)));
      }),
      contentRepositoryProvider
          .overrideWith((ref) => MockContentRepository(ref)),
      deviceRepositoryProvider.overrideWith((ref) => MockDeviceRepository()),
      pushServiceProvider.overrideWith((ref) => FakePushService()),
    ];
