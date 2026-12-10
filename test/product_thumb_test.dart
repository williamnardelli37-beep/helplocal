import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/widgets/product_tile.dart';

Future<void> _pump(WidgetTester tester, Widget child) =>
    tester.pumpWidget(MaterialApp(home: Scaffold(body: Center(child: child))));

void main() {
  testWidgets('sem image_url mostra o ícone de fallback', (tester) async {
    await _pump(tester, const ProductThumb());
    expect(find.byIcon(Icons.shopping_basket_outlined), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('com image_url descodifica à largura da miniatura (proporção '
      'preservada) e, se falhar, cai no ícone', (tester) async {
    await _pump(
      tester,
      const ProductThumb(
        imageUrl: 'http://test.local/storage/products/p001.png',
        size: 40,
        semanticLabel: 'Arroz Tio João 5kg',
      ),
    );
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.semanticLabel, 'Arroz Tio João 5kg');
    final provider = image.image as ResizeImage;
    expect(provider.width, isNotNull);
    // Só a largura é fixada: a altura acompanha a proporção original.
    expect(provider.height, isNull);

    // Nos widget tests a rede devolve 400: entra o errorBuilder.
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.shopping_basket_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
