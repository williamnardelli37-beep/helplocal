import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/layout/content_width.dart';
import 'package:helplocal_app/core/layout/posture.dart';
import 'package:helplocal_app/core/layout/text_scale.dart';
import 'package:helplocal_app/core/layout/two_pane.dart';
import 'package:helplocal_app/core/layout/window_class.dart';
import 'package:helplocal_app/core/theme/app_layout.dart';
import 'package:helplocal_app/core/widgets/field_pair.dart';

import 'devices.dart';

/// Monta [child] com o tamanho e as dobras indicados.
Future<BuildContext> _pump(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(390, 844),
  List<DisplayFeature> features = const [],
}) async {
  // A janela do teste tem de ter o mesmo tamanho que o MediaQuery.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  late BuildContext captured;
  await tester.pumpWidget(
    MediaQuery(
      data: MediaQueryData(size: size, displayFeatures: features),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            captured = context;
            return child;
          },
        ),
      ),
    ),
  );
  return captured;
}

const _start = Key('start');
const _end = Key('end');
const _panes = TwoPane(
  start: SizedBox.expand(key: _start),
  end: SizedBox.expand(key: _end),
);

DisplayFeature _fold(Rect bounds, {bool halfOpened = false}) => DisplayFeature(
  bounds: bounds,
  type: DisplayFeatureType.fold,
  state: halfOpened
      ? DisplayFeatureState.postureHalfOpened
      : DisplayFeatureState.postureFlat,
);

void main() {
  group('classes de largura', () {
    test('limites do Material 3 e flag narrow', () {
      expect(widthClassFor(320), WidthClass.compact);
      expect(widthClassFor(599), WidthClass.compact);
      expect(widthClassFor(600), WidthClass.medium);
      expect(widthClassFor(839), WidthClass.medium);
      expect(widthClassFor(840), WidthClass.expanded);
    });

    test('a matriz de aparelhos cai nas classes esperadas', () {
      final classes = {
        for (final d in TestDevices.all) d.name: widthClassFor(d.width),
      };
      expect(classes['iphone18ProMax'], WidthClass.compact);
      expect(classes['iphoneDuoOuter'], WidthClass.compact);
      expect(classes['iphoneDuoInner'], WidthClass.medium);
      expect(classes['iphoneDuoInnerLandscape'], WidthClass.expanded);
      expect(classes['galaxyZFold5Inner'], WidthClass.medium);
      expect(classes['ipad11Landscape'], WidthClass.expanded);
    });

    testWidgets('isNarrow só abaixo de 340', (tester) async {
      var ctx = await _pump(
        tester,
        const SizedBox(),
        size: const Size(320, 880),
      );
      expect(ctx.isNarrow, isTrue);
      ctx = await _pump(tester, const SizedBox(), size: const Size(344, 882));
      expect(ctx.isNarrow, isFalse);
    });
  });

  group('postura', () {
    testWidgets('sem dobras é plana e sem separador', (tester) async {
      final ctx = await _pump(tester, const SizedBox());
      expect(postureOf(ctx).kind, PostureKind.flat);
      expect(postureOf(ctx).separator, isNull);
    });

    testWidgets('Fold meio aberto: dobra vertical', (tester) async {
      final ctx = await _pump(
        tester,
        const SizedBox(),
        size: const Size(840, 900),
        features: [
          _fold(const Rect.fromLTWH(420, 0, 0, 900), halfOpened: true),
        ],
      );
      expect(postureOf(ctx).kind, PostureKind.halfOpenedVertical);
      expect(postureOf(ctx).isVerticalSeparator, isTrue);
    });

    testWidgets('Flip meio aberto: dobra horizontal (Flex mode)', (
      tester,
    ) async {
      final ctx = await _pump(
        tester,
        const SizedBox(),
        size: const Size(390, 920),
        features: [
          _fold(const Rect.fromLTWH(0, 460, 390, 0), halfOpened: true),
        ],
      );
      expect(postureOf(ctx).kind, PostureKind.halfOpenedHorizontal);
    });

    testWidgets('recortes de câmara são ignorados', (tester) async {
      final ctx = await _pump(
        tester,
        const SizedBox(),
        features: const [
          DisplayFeature(
            bounds: Rect.fromLTWH(180, 0, 30, 30),
            type: DisplayFeatureType.cutout,
            state: DisplayFeatureState.unknown,
          ),
        ],
      );
      expect(postureOf(ctx).separator, isNull);
    });
  });

  group('TwoPane', () {
    testWidgets('sem dobra divide pela fracção do detalhe', (tester) async {
      await _pump(tester, _panes, size: const Size(1000, 800));
      final start = tester.getSize(find.byKey(_start)).width;
      expect(
        start,
        moreOrLessEquals(1000 * (1 - AppLayout.detailPaneFraction)),
      );
      expect(
        tester.getSize(find.byKey(_end)).width,
        moreOrLessEquals(1000 - start),
      );
    });

    testWidgets('divide exactamente na dobra e deixa a dobradiça vazia', (
      tester,
    ) async {
      await _pump(
        tester,
        _panes,
        size: const Size(900, 800),
        features: [
          const DisplayFeature(
            bounds: Rect.fromLTWH(440, 0, 20, 800),
            type: DisplayFeatureType.hinge,
            state: DisplayFeatureState.postureFlat,
          ),
        ],
      );
      expect(tester.getRect(find.byKey(_start)).right, 440);
      expect(tester.getRect(find.byKey(_end)).left, 460);
    });

    testWidgets('estreito demais para dois painéis mostra só um', (
      tester,
    ) async {
      await _pump(tester, _panes, size: const Size(600, 800));
      expect(find.byKey(_start), findsOneWidget);
      expect(find.byKey(_end), findsNothing);
    });

    testWidgets('vertical (Flex mode) divide em cima e em baixo na dobra', (
      tester,
    ) async {
      await _pump(
        tester,
        const TwoPane.vertical(
          top: SizedBox.expand(key: _start),
          bottom: SizedBox.expand(key: _end),
        ),
        size: const Size(390, 920),
        features: [
          _fold(const Rect.fromLTWH(0, 460, 390, 0), halfOpened: true),
        ],
      );
      expect(tester.getRect(find.byKey(_start)).bottom, 460);
      expect(tester.getRect(find.byKey(_end)).top, 460);
    });
  });

  group('largura do conteúdo', () {
    testWidgets('margem da classe e conteúdo centrado em ecrãs largos', (
      tester,
    ) async {
      var ctx = await _pump(
        tester,
        const SizedBox(),
        size: const Size(390, 844),
      );
      expect(contentPadding(ctx).left, 20);
      ctx = await _pump(tester, const SizedBox(), size: const Size(700, 900));
      expect(contentPadding(ctx).left, 24);
      ctx = await _pump(tester, const SizedBox(), size: const Size(1194, 834));
      expect(contentPadding(ctx).left, (1194 - AppLayout.maxContentWidth) / 2);
    });

    testWidgets('FieldPair empilha abaixo de 300 e divide acima', (
      tester,
    ) async {
      const pair = FieldPair(
        first: SizedBox(key: _start, height: 10),
        second: SizedBox(key: _end, height: 10),
      );
      await _pump(
        tester,
        const Align(child: SizedBox(width: 280, child: pair)),
      );
      expect(
        tester.getRect(find.byKey(_end)).top,
        greaterThan(tester.getRect(find.byKey(_start)).bottom),
      );
      await _pump(
        tester,
        const Align(child: SizedBox(width: 340, child: pair)),
      );
      expect(
        tester.getRect(find.byKey(_end)).top,
        tester.getRect(find.byKey(_start)).top,
      );
    });
  });

  testWidgets('texto do sistema limitado a 0,85×–1,3× (A7)', (tester) async {
    double? applied;
    Future<void> pumpWith(double factor) => tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(factor)),
        child: Builder(
          builder: (context) => clampTextScale(
            context,
            Builder(
              builder: (inner) {
                applied = MediaQuery.textScalerOf(inner).scale(10) / 10;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );
    await pumpWith(2.0);
    expect(applied, AppLayout.maxTextScale);
    await pumpWith(0.5);
    expect(applied, AppLayout.minTextScale);
    await pumpWith(1.1);
    expect(applied, moreOrLessEquals(1.1));
  });
}
