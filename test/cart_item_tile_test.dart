import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/layout/window_class.dart';
import 'package:helplocal_app/core/theme/app_theme.dart';
import 'package:helplocal_app/core/widgets/product_tile.dart';

void main() {
  testWidgets('lista estreita adapta o item sem overflow e mantém ações',
      (tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var quantity = 2;
    var selected = false;
    var deleted = false;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: CardWidth(
            width: 280,
            child: SizedBox(
              width: 280,
              child: CartItemTile(
                productId: 10,
                name: 'Arroz integral tipo 1 pacote de cinco quilos',
                subtitle: 'Mercado local • R\$ 24,90',
                quantity: quantity,
                selected: selected,
                onSelectedChanged: (v) => selected = v,
                onQuantityChanged: (v) => quantity = v,
                onDelete: () => deleted = true,
              ),
            ),
          ),
        ),
      ),
    ));

    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.add_rounded));
    expect(quantity, 3);
    await tester.tap(find.byType(Checkbox));
    expect(selected, isTrue);
    await tester.tap(find.byTooltip('Remover definitivamente da lista'));
    expect(deleted, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('produto externo informa que fica somente na lista',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: CartItemTile(
          productId: -10,
          name: 'Produto de catálogo externo',
          quantity: 1,
          selected: false,
          localOnly: true,
          onSelectedChanged: (_) {},
          onQuantityChanged: (_) {},
          onDelete: () {},
        ),
      ),
    ));
    expect(find.text('Salvo somente nesta lista'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox)).onChanged, isNull);
    expect(tester.takeException(), isNull);
  });
}
