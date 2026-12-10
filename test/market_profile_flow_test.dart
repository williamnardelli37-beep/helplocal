import 'package:helplocal_app/features/markets/presentation/market_profile_screen.dart';
import 'package:helplocal_app/core/widgets/market_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets('tocar num mercado próximo abre o perfil completo',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // O Sam's Club é o mais próximo do Alisson — primeiro cartão da home.
    await tester.tap(find.text("Sam's Club"));
    await tester.pumpAndSettle();

    // O cabeçalho mostra o nome fantasia, não a razão social.
    expect(find.byType(MarketProfileScreen), findsOneWidget);
    expect(
      find.descendant(
          of: find.byType(MarketSummaryCard), matching: find.text("Sam's Club")),
      findsOneWidget,
    );
    expect(find.text('Sams Club Walmart Brasil LTDA'), findsNothing);
    expect(find.textContaining('Seg–Sáb'), findsOneWidget);
    expect(find.textContaining('Preços atualizados'), findsOneWidget);
    expect(find.text('Ligar'), findsOneWidget);
    expect(find.text('Como chegar'), findsOneWidget);

    // A secção de preços fica abaixo do fold — scroll até ela.
    await tester.scrollUntilVisible(
      find.text('PREÇOS NESTE MERCADO'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('PREÇOS NESTE MERCADO'), findsOneWidget);
    // A lista é preguiçosa: os primeiros preços ficam logo abaixo.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(find.textContaining('Arroz'), findsWidgets);
  });

  testWidgets('lista de preços: pesquisar, ordenar e adicionar ao carrinho',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text("Sam's Club"));
    await tester.pumpAndSettle();

    // Pesquisa dentro do mercado.
    await tester.scrollUntilVisible(
      find.widgetWithText(TextField, 'Pesquisar neste mercado'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.enterText(
        find.widgetWithText(TextField, 'Pesquisar neste mercado').first,
        'feijao');
    await debounce(tester);
    expect(find.text('Feijão preto tipo 1 Camil 1kg'), findsOneWidget);
    expect(find.text('Óleo de soja Soya 900ml'), findsNothing);

    // Ordenar por menor preço: o primeiro passa a ser o feijão mais
    // barato do Sam's Club na base.
    await tester.tap(find.text('Nome (A–Z)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Menor preço'));
    await tester.pumpAndSettle();

    final sams = testDb.markets.firstWhere((m) => m.id == 'm006');
    final beans = testDb.products
        .where((p) => p.name.toLowerCase().contains('feijão'))
        .toList()
      ..sort((a, b) =>
          sams.productPrices[a.id]!.compareTo(sams.productPrices[b.id]!));
    final cheapest = beans.first.name;
    final second = beans[1].name;
    expect(
      tester.getTopLeft(find.text(cheapest)).dy <
          tester.getTopLeft(find.text(second)).dy,
      isTrue,
    );

    // Adicionar ao carrinho a partir do perfil.
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('adicionado ao carrinho'), findsOneWidget);
  });

  testWidgets('filtro "mais baratos aqui" mostra só os itens vencedores',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // O Zaffari (factor mais baixo) tem vários itens vencedores.
    await tester.scrollUntilVisible(
      find.text('Zaffari'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Zaffari'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Mais baratos aqui'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Mais baratos aqui'));
    await tester.pumpAndSettle();

    // Todos os visíveis devem ser os melhores da região — cada item
    // listado tem de ter o preço mínimo entre os 7 mercados.
    final zaffari = testDb.markets.firstWhere((m) => m.id == 'm001');
    final winners = zaffari.productPrices.entries.where((e) {
      final min = testDb.markets
          .map((m) => m.productPrices[e.key]!)
          .reduce((a, b) => a < b ? a : b);
      return (e.value - min).abs() < 0.005;
    }).length;
    expect(winners, greaterThan(0));
    // O primeiro produto (A–Z) fora dos vencedores não deve aparecer.
    final losers = zaffari.productPrices.entries.where((e) {
      final min = testDb.markets
          .map((m) => m.productPrices[e.key]!)
          .reduce((a, b) => a < b ? a : b);
      return (e.value - min).abs() >= 0.005;
    });
    if (losers.isNotEmpty) {
      final loserName =
          testDb.productById(losers.first.key)!.name;
      expect(find.text(loserName), findsNothing);
    }
  });

  testWidgets('avaliar o mercado persiste a avaliação do utilizador',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text("Sam's Club"));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Avaliar'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Avaliar'));
    await tester.pumpAndSettle();

    // Escolhe 4 estrelas (as estrelas do sheet são IconButtons).
    await tester.tap(find.byIcon(Icons.star_outline_rounded).at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ENVIAR AVALIAÇÃO'));
    await tester.pumpAndSettle();

    expect(find.text('Obrigado pela sua avaliação!'), findsOneWidget);
    expect(find.text('Sua avaliação: 4 de 5'), findsOneWidget);
  });

  testWidgets('perfil acessível a partir da comparação', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    // Monta um carrinho e compara.
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Pesquisar')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'nescafe');
    await debounce(tester);
    await tester.tap(find.text('ADICIONAR').first);
    await tester.pump(const Duration(milliseconds: 300));
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
        .clearSnackBars();
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(NavigationBar), matching: find.text('Compras')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('COMPARAR'));
    await tester.pumpAndSettle();

    // Toca no cartão vencedor (primeiro da lista).
    await tester.tap(find.text('MAIS BARATO'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('PREÇOS NESTE MERCADO'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('PREÇOS NESTE MERCADO'), findsOneWidget);
  });
}
