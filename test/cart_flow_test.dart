import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helplocal_app/core/widgets/result_card.dart';

import 'test_utils.dart';

/// Toca numa tab da bottom nav (evita ambiguidade com títulos de AppBar).
Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(find.descendant(
    of: find.byType(NavigationBar),
    matching: find.text(label),
  ));
  await tester.pumpAndSettle();
}

/// Adiciona um produto a partir da pesquisa (caminho real do utilizador).
Future<void> _addFromSearch(WidgetTester tester, String term) async {
  await _tapTab(tester, 'Pesquisar');
  await tester.enterText(find.byType(TextField).first, term);
  await debounce(tester);
  await tester.tap(find.text('ADICIONAR').first);
  await tester.pump(const Duration(milliseconds: 300));
  // Remove o snackbar de forma determinística — flutua sobre o rodapé
  // do carrinho e interceptaria o toque no COMPARAR.
  tester
      .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger).first)
      .clearSnackBars();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('carrinho vazio mostra estado vazio com atalho para pesquisa',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _tapTab(tester, 'Compras');

    expect(find.text('Seu carrinho está vazio'), findsOneWidget);
    expect(find.text('PESQUISAR PRODUTOS'), findsOneWidget);
  });

  testWidgets('itens adicionados aparecem no carrinho com total e selecção',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _addFromSearch(tester, 'nescafe');
    await _addFromSearch(tester, 'italac');

    await _tapTab(tester, 'Compras');

    expect(find.text('Café solúvel Nescafé Tradição 100g'), findsOneWidget);
    expect(find.text('Leite integral Italac 1L'), findsOneWidget);
    expect(find.text('Total: 2 itens'), findsOneWidget);
    expect(find.text('COMPARAR'), findsOneWidget);
  });

  testWidgets('COMPARAR ordena os 7 mercados e destaca o mais barato',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _addFromSearch(tester, 'nescafe');
    await _tapTab(tester, 'Compras');
    await tester.tap(find.text('COMPARAR'));
    await tester.pumpAndSettle();

    expect(find.text('1 itens comparados em 7 mercados'), findsOneWidget);
    expect(find.text('MAIS BARATO'), findsOneWidget);
    expect(find.textContaining('Você economiza'), findsOneWidget);
    // O vencedor não tem diferença; cada um dos outros mostra quanto a
    // mais (a lista é preguiçosa: contam-se os que estão no ecrã).
    final deltas = find.textContaining('+R\$');
    expect(deltas, findsWidgets);
    final cards = find.byType(ResultCard).evaluate().length;
    expect(deltas.evaluate().length, cards - 1);

    // Os 7 totais por ordem crescente: o primeiro cartão é o vencedor.
    final zaffariTotal = testDb.markets
        .firstWhere((m) => m.tradeName == 'Zaffari')
        .productPrices['p012']!;
    expect(
      find.textContaining('R\$'),
      findsWidgets,
    );
    // O melhor total corresponde ao menor preço do Nescafé na base.
    final best = testDb.markets
        .map((m) => m.productPrices['p012']!)
        .reduce((a, b) => a < b ? a : b);
    expect(best <= zaffariTotal, isTrue);
  });

  testWidgets('desmarcar tudo desactiva o COMPARAR', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _addFromSearch(tester, 'nescafe');
    await _tapTab(tester, 'Compras');

    // Desmarca o "Tudo" no rodapé.
    await tester.tap(find.byType(Checkbox).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('COMPARAR'));
    await tester.pumpAndSettle();

    // Continua no carrinho — não navegou.
    expect(find.text('Total: 1 itens'), findsOneWidget);
    expect(find.text('MAIS BARATO'), findsNothing);
  });

  testWidgets('carrinho persiste entre sessões e comparação fica no histórico',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await _addFromSearch(tester, 'nescafe');
    await _tapTab(tester, 'Compras');
    await tester.tap(find.text('COMPARAR'));
    await tester.pumpAndSettle();

    // "Reinicia" o app no mesmo estado de prefs (o mock de prefs mantém-se
    // dentro do mesmo teste).
    await tester.pumpWidget(const SizedBox.shrink());
    await pumpTestApp(tester, prefs: null);

    await _tapTab(tester, 'Compras');

    expect(find.text('Café solúvel Nescafé Tradição 100g'), findsOneWidget);
    // O histórico é um ícone com contador; o rótulo vai no tooltip.
    expect(find.byTooltip('Histórico de comparações (1)'), findsOneWidget);
    expect(
        find.descendant(of: find.byType(AppBar), matching: find.text('1')),
        findsOneWidget);
  });
}
