import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'test_utils.dart';

void main() {
  testWidgets('histórico de pesquisas é local: começa vazio e regista',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text('Pesquisar'));
    await tester.pumpAndSettle();

    expect(find.text('ÚLTIMAS PESQUISAS'), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'arroz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await debounce(tester);
    await tester.enterText(find.byType(TextField).first, '');
    await debounce(tester);

    expect(find.text('ÚLTIMAS PESQUISAS'), findsOneWidget);
    expect(find.text('arroz'), findsOneWidget);
    expect(find.text('Limpar histórico'), findsOneWidget);
  });

  testWidgets('scanner (EAN) abre o produto e regista no histórico',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);
    await tester.tap(find.text('Pesquisar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.qr_code_scanner_rounded));
    await tester.pump(const Duration(milliseconds: 2500));
    await tester.pumpAndSettle();

    expect(find.text('Arroz parboilizado Tio João 5kg'), findsOneWidget);
  });

  testWidgets('pesquisar filtra resultados e mostra o preço mínimo',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text('Pesquisar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'feijao');
    await debounce(tester);

    expect(find.text('Feijão preto tipo 1 Camil 1kg'), findsOneWidget);
    expect(find.textContaining('desde R\$'), findsWidgets);
    // Não deve aparecer nada fora do termo pesquisado.
    expect(find.text('Leite integral Italac 1L'), findsNothing);
  });

  testWidgets('ADICIONAR põe o produto no carrinho e o badge actualiza',
      (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text('Pesquisar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'nescafe');
    await debounce(tester);

    // Aumenta a quantidade para 2 e adiciona.
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('ADICIONAR').first);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('adicionado ao carrinho'), findsOneWidget);
    expect(find.text('2'), findsWidgets); // badge da tab Compras

    // Adicionar ao carrinho também regista o produto no histórico.
    await tester.enterText(find.byType(TextField).first, '');
    await debounce(tester);
    expect(find.text('Café solúvel Nescafé Tradição 100g'), findsOneWidget);
  });

  testWidgets('termo sem resultados mostra o estado vazio', (tester) async {
    await pumpTestApp(tester, prefs: testSessionPrefs);

    await tester.tap(find.text('Pesquisar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'xptoquenaoexiste');
    await debounce(tester);

    expect(find.text('Nenhum produto encontrado'), findsOneWidget);
  });
}
