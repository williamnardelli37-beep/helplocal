import 'dart:async';
import 'dart:io';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:helplocal_app/core/theme/app_typography.dart';

/// Configuração comum a todos os testes.
///
/// - As fontes vêm dos assets (como na app) e são carregadas antes do
///   primeiro teste, para todos medirem o texto da mesma maneira.
/// - Goldens: cada ambiente compara só o seu conjunto. No CI as
///   "CI goldens" (texto em blocos, iguais em qualquer sistema); localmente
///   as legíveis da plataforma. Regenerar as do CI com
///   `CI=true flutter test <ficheiro> --update-goldens`.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  // Tocar em cada estilo dispara o carregamento do peso respectivo.
  <Object>[
    AppTypography.display,
    AppTypography.headline,
    AppTypography.title,
    AppTypography.price,
    AppTypography.priceSmall,
    AppTypography.body,
    AppTypography.bodyStrong,
    AppTypography.caption,
    AppTypography.label,
    AppTypography.button,
  ];
  await GoogleFonts.pendingFonts();

  final isCi = Platform.environment.containsKey('CI') ||
      Platform.environment.containsKey('GITHUB_ACTIONS');
  // As CI goldens são geradas em macOS e comparadas em Linux: o
  // antialiasing de ícones e formas difere ~0,5 %. Uma mudança de layout
  // mexe em muito mais do que isso.
  final current = goldenFileComparator;
  if (isCi && current is LocalFileComparator) {
    goldenFileComparator = _TolerantComparator(
        current.basedir.resolve('flutter_test_config.dart'),
        tolerance: 0.01);
  }
  return AlchemistConfig.runWithConfig(
    config: AlchemistConfig(
      platformGoldensConfig: PlatformGoldensConfig(enabled: !isCi),
      ciGoldensConfig: CiGoldensConfig(enabled: isCi),
    ),
    run: () async => testMain(),
  );
}

/// Aceita diferenças até [tolerance] (fracção de píxeis diferentes).
class _TolerantComparator extends LocalFileComparator {
  _TolerantComparator(super.testFile, {required this.tolerance});

  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
        imageBytes, await getGoldenBytes(golden));
    if (result.passed || result.diffPercent <= tolerance) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}
