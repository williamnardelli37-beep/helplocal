import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/utils/price_rank.dart';
import 'package:helplocal_app/core/layout/window_class.dart';
import 'package:helplocal_app/core/theme/app_theme.dart';
import 'package:helplocal_app/core/widgets/app_button.dart';
import 'package:helplocal_app/core/widgets/price_tag.dart';
import 'package:helplocal_app/core/widgets/product_tile.dart';
import 'package:helplocal_app/core/widgets/quantity_stepper.dart';
import 'package:helplocal_app/core/widgets/result_card.dart';

/// Componentes do DS nas larguras de conteúdo críticas (M1 do plano
/// adaptativo): 280 = ecrã de 320 dp (Fold fechado, Split View 1/3) menos
/// as margens; 350 = telefone de 390. Texto a 1,0× e a 1,3× (A7).
///
/// Regenerar: `flutter test test/ds_narrow_goldens_test.dart --update-goldens`
const _widths = [280.0, 350.0];

Widget _app(Widget child) => MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Material(child: child),
    );

List<GoldenTestScenario> _scenarios(String name, Widget Function() build) => [
      for (final w in _widths)
        for (final scale in const [1.0, 1.3])
          GoldenTestScenario(
            name: '$name ${w.toInt()} @${scale}x',
            constraints: BoxConstraints(maxWidth: w),
            // O componente decide o que mostrar pela largura do cartão.
            child: CardWidth(
              width: w,
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: scale,
                maxScaleFactor: scale,
                child: SizedBox(width: w, child: build()),
              ),
            ),
          ),
    ];

void main() {
  group('DS em larguras estreitas', () {
    goldenTest(
      'AppButton',
      fileName: 'ds_app_button',
      builder: () => GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(maxWidth: 400),
        children: _scenarios(
          'variantes',
          () => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(label: 'CONFIRMAR LOCALIZAÇÃO', onPressed: () {}),
              const SizedBox(height: 8),
              AppButton(
                  label: 'ADICIONAR',
                  icon: Icons.add_shopping_cart_rounded,
                  variant: AppButtonVariant.brand,
                  onPressed: () {}),
            ],
          ),
        ),
      ),
      pumpWidget: (tester, widget) => tester.pumpWidget(_app(widget)),
    );

    goldenTest(
      'ResultCard',
      fileName: 'ds_result_card',
      builder: () => GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(maxWidth: 400),
        children: _scenarios(
          'vencedor e outro',
          () => const Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ResultCard(
                name: 'Stock Center Comércio de Alimentos',
                distance: '± 3,0 km',
                price: 'R\$ 42,87',
                rank: PriceRank.best,
              ),
              SizedBox(height: 8),
              ResultCard(
                name: 'Companhia Zaffari',
                distance: '± 1,0 km',
                price: 'R\$ 43,29',
                priceDelta: '+R\$ 0,42',
              ),
              SizedBox(height: 8),
              ResultCard(
                name: 'Supermercados Andreazza',
                distance: '± 3,0 km',
                price: 'R\$ 48,10',
                priceDelta: '+R\$ 5,23',
              ),
            ],
          ),
        ),
      ),
      pumpWidget: (tester, widget) => tester.pumpWidget(_app(widget)),
    );

    goldenTest(
      'ProductTile',
      fileName: 'ds_product_tile',
      builder: () => GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(maxWidth: 400),
        children: _scenarios(
          'com caption',
          () => ProductTile(
            name: 'Arroz tipo 1 Tio João 5 kg',
            caption: 'desde R\$ 19,90',
            quantity: 2,
            onQuantityChanged: (_) {},
            onAdd: () {},
          ),
        ),
      ),
      pumpWidget: (tester, widget) => tester.pumpWidget(_app(widget)),
    );

    goldenTest(
      'CartItemTile',
      fileName: 'ds_cart_item_tile',
      builder: () => GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(maxWidth: 400),
        children: _scenarios(
          'seleccionado',
          () => SlidableAutoCloseBehavior(
            child: CartItemTile(
              name: 'Café solúvel Nescafé Tradição 100 g',
              quantity: 3,
              selected: true,
              onSelectedChanged: (_) {},
              onQuantityChanged: (_) {},
              onDelete: () {},
            ),
          ),
        ),
      ),
      pumpWidget: (tester, widget) => tester.pumpWidget(_app(widget)),
    );

    goldenTest(
      'PriceTag e QuantityStepper',
      fileName: 'ds_price_stepper',
      builder: () => GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(maxWidth: 400),
        children: _scenarios(
          'linha de preço',
          () => Row(
            children: [
              QuantityStepper(value: 12, onChanged: (_) {}),
              const Spacer(),
              const PriceTag(value: 'R\$ 1.249,90', rank: PriceRank.best),
            ],
          ),
        ),
      ),
      pumpWidget: (tester, widget) => tester.pumpWidget(_app(widget)),
    );
  });
}
