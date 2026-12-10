import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

/// Matriz de ecrãs dos testes de layout (`PLANO_DS_ADAPTATIVO.md` § 8).
/// Tamanhos lógicos (dp/pt) — a app decide só pela largura, nunca pelo
/// modelo; os nomes servem para ler os relatórios.
class TestDevice {
  const TestDevice(this.name, this.width, this.height, {this.dpr = 3});

  final String name;
  final double width;
  final double height;
  final double dpr;

  Size get size => Size(width, height);

  /// Aplica o ecrã ao `tester` e repõe-no no fim do teste.
  void apply(WidgetTester tester) {
    tester.view.physicalSize = size * dpr;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
  }

  @override
  String toString() => '$name (${width.toInt()}×${height.toInt()})';
}

abstract final class TestDevices {
  /// Telefone de referência das capturas (iPhone 16/17).
  static const phone = TestDevice('phone', 390, 844);
  static const iphone18Pro = TestDevice('iphone18Pro', 402, 874);
  static const iphone18ProMax = TestDevice('iphone18ProMax', 440, 956);

  /// iPhone Duo (dobrável da Apple, 23-10-2026). Pontos estimados a partir
  /// das resoluções anunciadas (2034×1398 a 460 ppi, 2670×1878 a 430 ppi)
  /// a @3x — confirmar com o simulador quando o Xcode o trouxer.
  static const iphoneDuoOuter = TestDevice('iphoneDuoOuter', 466, 678);
  static const iphoneDuoInner = TestDevice('iphoneDuoInner', 626, 890);
  static const iphoneDuoInnerLandscape = TestDevice(
    'iphoneDuoInnerLandscape',
    890,
    626,
  );

  /// Galaxy Z Fold5 (SM-F946B, o aparelho do PO), a 2,625 dp.
  static const galaxyZFold5Cover = TestDevice(
    'galaxyZFold5Cover',
    344,
    882,
    dpr: 2.625,
  );
  static const galaxyZFold5Inner = TestDevice(
    'galaxyZFold5Inner',
    690,
    829,
    dpr: 2.625,
  );

  /// Pior caso de ecrã externo de dobrável.
  static const foldCover = TestDevice('foldCover', 320, 880, dpr: 2.625);
  static const foldOpen = TestDevice('foldOpen', 840, 900, dpr: 2.625);
  static const flipOpen = TestDevice('flipOpen', 390, 920, dpr: 2.625);
  static const phoneLandscape = TestDevice('phoneLandscape', 844, 390);
  static const ipad11Portrait = TestDevice('ipad11Portrait', 834, 1194, dpr: 2);
  static const ipad11Landscape = TestDevice(
    'ipad11Landscape',
    1194,
    834,
    dpr: 2,
  );
  static const ipadSplitThird = TestDevice('ipadSplitThird', 320, 1194, dpr: 2);

  static const all = [
    phone,
    iphone18Pro,
    iphone18ProMax,
    iphoneDuoOuter,
    iphoneDuoInner,
    iphoneDuoInnerLandscape,
    galaxyZFold5Cover,
    galaxyZFold5Inner,
    foldCover,
    foldOpen,
    flipOpen,
    phoneLandscape,
    ipad11Portrait,
    ipad11Landscape,
    ipadSplitThird,
  ];
}
