import 'package:flutter/material.dart' hide Banner;
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/features/content/domain/content.dart';
import 'package:helplocal_app/features/home/widgets/banner_carousel.dart';

Future<void> _pump(WidgetTester tester, Banner banner) => tester.pumpWidget(
      MaterialApp(home: Scaffold(body: BannerCarousel(banners: [banner]))),
    );

void main() {
  testWidgets('sem imagem: mostra o título desenhado em código',
      (tester) async {
    await _pump(tester,
        const Banner(id: 1, title: 'Economize na cesta básica', tag: 'ofertas'));
    await tester.pump();

    // O carrossel tem scroll infinito: com um só banner, o mesmo cartão é
    // desenhado nas páginas vizinhas — daí `findsWidgets`.
    expect(find.text('Economize na cesta básica'), findsWidgets);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('com imagem: usa Image.network sem texto por cima; '
      'se falhar a carregar, cai no título', (tester) async {
    await _pump(
      tester,
      const Banner(
        id: 2,
        title: 'Semana do combustível',
        tag: 'combustivel',
        imageUrl: 'http://test.local/storage/banners/b2.png',
      ),
    );

    // A arte leva o título só como rótulo de acessibilidade.
    final image = tester.widget<Image>(find.byType(Image).first);
    expect(image.semanticLabel, 'Semana do combustível');

    // Nos widget tests a rede devolve 400: entra o errorBuilder.
    await tester.pumpAndSettle();
    expect(find.text('Semana do combustível'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
